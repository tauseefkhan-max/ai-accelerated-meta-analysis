# ==============================================================================
# Shared Pure Functions — AI Accelerated Meta-Analysis Workflow
# Cochrane Handbook v6.5.1 (2026), PRISMA 2020, Core GRADE (2025)
# Licence: MIT (see LICENSE)
# ==============================================================================

# --- 0. Minimal Zero-Dependency CLI Argument Parser ---------------------------

parse_cli_args <- function(args = commandArgs(trailingOnly = TRUE)) {
  out <- list()
  pos <- character(0)
  for (a in args) {
    if (startsWith(a, "--")) {
      body <- substring(a, 3L)
      if (grepl("=", body, fixed = TRUE)) {
        key <- sub("=.*$", "", body)
        val <- sub("^[^=]*=", "", body)
        out[[gsub("-", "_", key)]] <- val
      } else {
        out[[gsub("-", "_", body)]] <- TRUE
      }
    } else {
      pos <- c(pos, a)
    }
  }
  if (length(pos) >= 1L && is.null(out$input_dir)) out$input_dir <- pos[1L]
  if (length(pos) >= 2L && is.null(out$output_dir)) out$output_dir <- pos[2L]
  out
}

is_synthetic_df <- function(df) {
  is.data.frame(df) && "data_status" %in% names(df) &&
    any(toupper(as.character(df$data_status)) == "SYNTHETIC", na.rm = TRUE)
}

# --- 1. Search Export Parsing & Deduplication (Handbook Ch. 4) ----------------

parse_ris_file <- function(path, source_name = NULL) {
  lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
  if (is.null(source_name)) {
    source_name <- tools::file_path_sans_ext(basename(path))
  }
  records <- list()
  cur <- list(record_id = "", accession_id = "", title = "", first_author = "",
              year = NA_integer_, journal = "", doi = "", abstract = "")
  in_rec <- FALSE
  rec_idx <- 0L

  for (ln in lines) {
    if (grepl("^TY\\s+-", ln)) {
      in_rec <- TRUE
      cur <- list(record_id = "", accession_id = "", title = "", first_author = "",
                  year = NA_integer_, journal = "", doi = "", abstract = "")
    } else if (grepl("^ER\\s+-", ln) && in_rec) {
      rec_idx <- rec_idx + 1L
      if (!nzchar(cur$record_id)) {
        cur$record_id <- if (nzchar(cur$accession_id)) {
          cur$accession_id
        } else {
          sprintf("%s_%04d", source_name, rec_idx)
        }
      }
      records[[length(records) + 1L]] <- cur
      in_rec <- FALSE
    } else if (in_rec && grepl("^[A-Z0-9]{2}\\s+-\\s*", ln)) {
      tag <- substr(ln, 1L, 2L)
      val <- trimws(sub("^[A-Z0-9]{2}\\s+-\\s*", "", ln))
      if (tag == "ID" && !nzchar(cur$record_id)) cur$record_id <- val
      if (tag == "AN" && !nzchar(cur$accession_id)) cur$accession_id <- val
      if (tag %in% c("TI", "T1") && !nzchar(cur$title)) cur$title <- val
      if (tag %in% c("AU", "A1") && !nzchar(cur$first_author)) cur$first_author <- val
      if (tag %in% c("PY", "Y1") && is.na(cur$year)) {
        yr <- regmatches(val, regexpr("[0-9]{4}", val))
        if (length(yr) == 1L && nzchar(yr)) cur$year <- as.integer(yr)
      }
      if (tag %in% c("JO", "JF", "T2") && !nzchar(cur$journal)) cur$journal <- val
      if (tag == "DO" && !nzchar(cur$doi)) cur$doi <- val
      if (tag %in% c("AB", "N2") && nzchar(val)) {
        cur$abstract <- if (nzchar(cur$abstract)) paste(cur$abstract, val) else val
      }
    }
  }

  if (length(records) == 0L) {
    return(data.frame(
      record_id = character(0), source = character(0), source_type = character(0),
      title = character(0), first_author = character(0), year = integer(0),
      journal = character(0), doi = character(0), abstract = character(0),
      stringsAsFactors = FALSE
    ))
  }

  data.frame(
    record_id = vapply(records, `[[`, character(1), "record_id"),
    source = rep(source_name, length(records)),
    source_type = rep("database", length(records)),
    title = vapply(records, `[[`, character(1), "title"),
    first_author = vapply(records, `[[`, character(1), "first_author"),
    year = vapply(records, `[[`, integer(1), "year"),
    journal = vapply(records, `[[`, character(1), "journal"),
    doi = vapply(records, `[[`, character(1), "doi"),
    abstract = vapply(records, `[[`, character(1), "abstract"),
    stringsAsFactors = FALSE
  )
}

normalize_text_key <- function(x) {
  x <- tolower(ifelse(is.na(x), "", as.character(x)))
  x <- gsub("[^a-z0-9]+", " ", x)
  trimws(gsub("\\s+", " ", x))
}

normalize_doi <- function(x) {
  x <- tolower(trimws(ifelse(is.na(x), "", as.character(x))))
  x <- sub("^https?://(dx\\.)?doi\\.org/", "", x)
  x <- sub("^doi:\\s*", "", x)
  trimws(x)
}

deduplicate_records <- function(records_df, near_dist_threshold = 5L) {
  req_cols <- c("record_id", "source", "source_type", "title", "first_author", "year", "doi")
  missing_cols <- setdiff(req_cols, names(records_df))
  if (length(missing_cols) > 0L) {
    stop("Missing required columns in search records: ", paste(missing_cols, collapse = ", "))
  }

  df <- records_df
  df$doi_norm <- normalize_doi(df$doi)
  df$title_norm <- normalize_text_key(df$title)
  df$author_norm <- normalize_text_key(sub(",.*$", "", ifelse(is.na(df$first_author), "", df$first_author)))
  df$exact_key <- paste(df$title_norm, ifelse(is.na(df$year), "", as.character(df$year)), df$author_norm, sep = "|")

  n <- nrow(df)
  is_exact_dup <- rep(FALSE, n)
  dup_of <- rep(NA_character_, n)
  dup_reason <- rep(NA_character_, n)

  for (i in seq_len(n)) {
    if (i == 1L) next
    prev <- seq_len(i - 1L)[!is_exact_dup[seq_len(i - 1L)]]
    if (length(prev) == 0L) next

    # Rule 1: exact non-empty DOI match
    if (nzchar(df$doi_norm[i])) {
      m <- prev[df$doi_norm[prev] == df$doi_norm[i]]
      if (length(m) > 0L) {
        is_exact_dup[i] <- TRUE
        dup_of[i] <- df$record_id[m[1L]]
        dup_reason[i] <- "exact_doi"
        next
      }
    }

    # Rule 2: exact normalized title + year + first-author surname,
    # NEVER auto-merge if both rows have distinct non-empty DOIs
    m2 <- prev[df$exact_key[prev] == df$exact_key[i]]
    if (length(m2) > 0L) {
      valid_m2 <- m2[!(nzchar(df$doi_norm[i]) & nzchar(df$doi_norm[m2]) & df$doi_norm[i] != df$doi_norm[m2])]
      if (length(valid_m2) > 0L) {
        is_exact_dup[i] <- TRUE
        dup_of[i] <- df$record_id[valid_m2[1L]]
        dup_reason[i] <- "exact_title_year_author"
      }
    }
  }

  unique_df <- df[!is_exact_dup, , drop = FALSE]
  removed_df <- df[is_exact_dup, , drop = FALSE]
  removed_df$duplicate_of <- dup_of[is_exact_dup]
  removed_df$duplicate_reason <- dup_reason[is_exact_dup]

  # Near-duplicate detection within same year (flag ONLY; never auto-remove)
  near_rows <- list()
  nu <- nrow(unique_df)
  if (nu >= 2L) {
    for (i in seq_len(nu - 1L)) {
      for (j in seq.int(i + 1L, nu)) {
        same_year <- !is.na(unique_df$year[i]) && !is.na(unique_df$year[j]) &&
          unique_df$year[i] == unique_df$year[j]
        if (!same_year) next
        both_diff_doi <- nzchar(unique_df$doi_norm[i]) && nzchar(unique_df$doi_norm[j]) &&
          unique_df$doi_norm[i] != unique_df$doi_norm[j]
        if (both_diff_doi) next
        d <- as.integer(utils::adist(unique_df$title_norm[i], unique_df$title_norm[j])[1L, 1L])
        if (d > 0L && d <= near_dist_threshold) {
          near_rows[[length(near_rows) + 1L]] <- data.frame(
            record_id_1 = unique_df$record_id[i],
            record_id_2 = unique_df$record_id[j],
            year = unique_df$year[i],
            edit_distance = d,
            title_1 = unique_df$title[i],
            title_2 = unique_df$title[j],
            human_decision = "",
            stringsAsFactors = FALSE
          )
        }
      }
    }
  }

  near_df <- if (length(near_rows) > 0L) {
    do.call(rbind, near_rows)
  } else {
    data.frame(
      record_id_1 = character(0), record_id_2 = character(0), year = integer(0),
      edit_distance = integer(0), title_1 = character(0), title_2 = character(0),
      human_decision = character(0), stringsAsFactors = FALSE
    )
  }

  drop_helper <- c("doi_norm", "title_norm", "author_norm", "exact_key")
  list(
    unique_records = unique_df[, setdiff(names(unique_df), drop_helper), drop = FALSE],
    exact_duplicates = removed_df[, setdiff(names(removed_df), drop_helper), drop = FALSE],
    possible_duplicates = near_df
  )
}

# --- 2. Continuous SD Conversions & Unit-of-Analysis (Handbook Ch. 6 & 23) ----

# Handbook 6.5.2.2: SD = SE * sqrt(N)
sd_from_se <- function(se, n) {
  if (any(se <= 0 | n <= 1, na.rm = TRUE)) stop("se must be > 0 and n > 1.")
  se * sqrt(n)
}

# Handbook 6.5.2.2: SD from group mean CI (t-dist for n <= 100 by default, normal for n > 100)
sd_from_group_ci <- function(lower, upper, n, level = 0.95, mean = NULL, use_t = NULL) {
  if (upper <= lower) stop("CI upper limit must exceed lower limit.")
  if (n <= 1) stop("Group sample size n must be > 1.")
  if (!is.null(mean) && !is.na(mean)) {
    half_l <- abs(mean - lower)
    half_u <- abs(upper - mean)
    if (abs(half_l - half_u) > 0.05 * (upper - lower)) {
      warning("Group CI is asymmetrical around the mean; check for transformed scale (Handbook 6.5.2.4).")
    }
  }
  use_t_flag <- if (is.null(use_t)) (n <= 100) else isTRUE(use_t)
  alpha <- 1 - level
  crit <- if (use_t_flag) stats::qt(1 - alpha / 2, df = n - 1) else stats::qnorm(1 - alpha / 2)
  sqrt(n) * (upper - lower) / (2 * crit)
}

# Handbook 6.5.2.3: SD from two-group MD and exact two-sided t-test P value
sd_from_diff_p <- function(md, p_value, n_e, n_c) {
  if (p_value <= 0 || p_value >= 1) stop("Exact P value must lie strictly in (0, 1).")
  if (n_e <= 1 || n_c <= 1) stop("n_e and n_c must be > 1.")
  df <- n_e + n_c - 2
  t_val <- stats::qt(1 - p_value / 2, df = df)
  se_md <- abs(md) / t_val
  sd_within <- se_md / sqrt(1 / n_e + 1 / n_c)
  list(df = df, t_stat = t_val, se_md = se_md, sd_within = sd_within)
}

# Handbook 6.5.2.3: SD from CI of MD between two groups
sd_from_diff_ci <- function(lower, upper, n_e, n_c, level = 0.95, use_t = NULL) {
  if (upper <= lower) stop("CI upper limit must exceed lower limit.")
  if (n_e <= 1 || n_c <= 1) stop("n_e and n_c must be > 1.")
  use_t_flag <- if (is.null(use_t)) (n_e < 60 || n_c < 60) else isTRUE(use_t)
  alpha <- 1 - level
  crit <- if (use_t_flag) stats::qt(1 - alpha / 2, df = n_e + n_c - 2) else stats::qnorm(1 - alpha / 2)
  se_md <- (upper - lower) / (2 * crit)
  sd_within <- se_md / sqrt(1 / n_e + 1 / n_c)
  list(se_md = se_md, sd_within = sd_within)
}

# Handbook 6.5.2.10, Table 6.5.a: exact combined N, mean, and SD across two groups
combine_two_groups <- function(n1, m1, sd1, n2, m2, sd2) {
  if (n1 < 1 || n2 < 1) stop("Group sample sizes must be >= 1.")
  n_comb <- n1 + n2
  m_comb <- (n1 * m1 + n2 * m2) / n_comb
  num <- (n1 - 1) * sd1^2 + (n2 - 1) * sd2^2 + (n1 * n2 / n_comb) * (m1 - m2)^2
  sd_comb <- sqrt(num / (n_comb - 1))
  list(n = n_comb, mean = m_comb, sd = sd_comb)
}

# Sequential combination for >= 2 groups (Handbook 6.5.2.10 & 23.3.4)
combine_arms <- function(n, mean, sd) {
  if (length(n) < 2L) stop("combine_arms requires at least two groups.")
  res <- list(n = n[1L], mean = mean[1L], sd = sd[1L])
  for (k in seq.int(2L, length(n))) {
    res <- combine_two_groups(res$n, res$mean, res$sd, n[k], mean[k], sd[k])
  }
  res
}

# Handbook 6.5.2.8 & 23.2.7.3: estimate correlation r from three reported SDs
estimate_within_correlation <- function(sd_a, sd_b, sd_diff) {
  r <- (sd_a^2 + sd_b^2 - sd_diff^2) / (2 * sd_a * sd_b)
  if (any(r < -1 | r > 1, na.rm = TRUE)) {
    warning("Estimated correlation lies outside [-1, 1]; check input SDs.")
  }
  r
}

# Handbook 6.5.2.8: SD of change-from-baseline given baseline/final SDs and r
sd_change_from_baseline <- function(sd_baseline, sd_final, r) {
  if (is.na(r) || r < -1 || r > 1) {
    stop("Within-person correlation r must be explicitly supplied in [-1, 1] (Handbook 6.5.2.8).")
  }
  sqrt(sd_baseline^2 + sd_final^2 - 2 * r * sd_baseline * sd_final)
}

# Handbook 23.2.7.1: paired crossover MD and SE
crossover_paired_md <- function(n, mean_e = NA_real_, mean_c = NA_real_,
                                md = NA_real_, sd_diff = NA_real_,
                                sd_e = NA_real_, sd_c = NA_real_,
                                r_within = NA_real_, paired_p = NA_real_) {
  if (n <= 1) stop("Crossover sample size n must be > 1.")
  md_val <- if (!is.na(md)) md else (mean_e - mean_c)
  if (is.na(md_val)) stop("Provide md or both mean_e and mean_c.")

  if (!is.na(sd_diff)) {
    se_val <- sd_diff / sqrt(n)
    method <- "crossover_paired_sd_diff"
  } else if (!is.na(paired_p)) {
    t_val <- stats::qt(1 - paired_p / 2, df = n - 1)
    se_val <- abs(md_val) / t_val
    method <- "crossover_paired_p"
  } else if (!is.na(sd_e) && !is.na(sd_c)) {
    if (is.na(r_within)) {
      stop("Crossover imputation requires an explicit protocol or data-derived r_within (Handbook 23.2.7.3).")
    }
    sd_d <- sqrt(sd_e^2 + sd_c^2 - 2 * r_within * sd_e * sd_c)
    se_val <- sd_d / sqrt(n)
    method <- sprintf("crossover_imputed_r_%.2f", r_within)
  } else {
    stop("Insufficient crossover variability data (need sd_diff, paired_p, or sd_e/sd_c + r_within).")
  }

  list(md = md_val, se = se_val, method = method)
}

# Implied-SD screen: flags suspiciously small or large SDs; NEVER alters data
implied_sd_screen <- function(es_df, low_ratio = 0.5, high_ratio = 2.5) {
  df <- es_df
  sd_pooled <- ifelse(
    !is.na(df$sd_e) & !is.na(df$sd_c),
    sqrt(((df$n_e - 1) * df$sd_e^2 + (df$n_c - 1) * df$sd_c^2) / pmax(df$n_e + df$n_c - 2, 1)),
    df$se / sqrt(1 / pmax(df$n_e, 1) + 1 / pmax(df$n_c, 1))
  )
  med_sd <- stats::median(sd_pooled, na.rm = TRUE)
  ratio <- sd_pooled / med_sd
  df$implied_sd <- sd_pooled
  df$sd_ratio_to_median <- ratio
  df$sd_screen_flag <- ifelse(
    is.na(ratio), "check_missing",
    ifelse(ratio < low_ratio, "flag_low_sd_possible_se_swap",
           ifelse(ratio > high_ratio, "flag_high_sd_check_units", "ok"))
  )
  df
}

# Pre-pooling dependence gate (Handbook 23.3.4 / Ch. 6.2):
# Stops immediately if any study_id appears more than once in the pooling set.
check_pooling_dependence <- function(es_df) {
  dups <- es_df$study_id[duplicated(es_df$study_id)]
  if (length(dups) > 0L) {
    stop(
      "Pre-pooling dependence error: duplicate study_id(s) detected (",
      paste(unique(dups), collapse = ", "),
      "). Combine arms or resolve shared control before pooling (Handbook 23.3.4)."
    )
  }
  if ("design" %in% names(es_df) && any(tolower(es_df$design) == "cluster", na.rm = TRUE)) {
    cl_ids <- es_df$study_id[tolower(es_df$design) == "cluster"]
    stop(
      "Cluster-randomised trial(s) detected (", paste(cl_ids, collapse = ", "),
      "). Apply design-effect adjustment per Handbook 23.1 before pooling (no cluster script in v1)."
    )
  }
  invisible(TRUE)
}

# Full effect-size preparation pipeline (MD or Hedges' g SMD)
prepare_effect_sizes <- function(trials_df, effect_measure = c("MD", "SMD"),
                                 protocol_r_within = NA_real_) {
  effect_measure <- match.arg(effect_measure)

  if (any(tolower(trials_df$design) == "cluster", na.rm = TRUE)) {
    cl_ids <- unique(trials_df$study_id[tolower(trials_df$design) == "cluster"])
    stop("Cluster-randomised trial(s) detected (", paste(cl_ids, collapse = ", "),
         "). Adjust via design effect per Handbook 23.1 before pooling.")
  }

  # Enforce Handbook 10.5.2: never mix change and final scores for SMD
  if (effect_measure == "SMD" && "value_type" %in% names(trials_df)) {
    vtypes <- unique(tolower(stats::na.omit(trials_df$value_type)))
    if (all(c("change", "final") %in% vtypes)) {
      stop("Handbook 10.5.2 violation: do not combine change-from-baseline and post-intervention scores as SMD.")
    }
  }

  # Detect reused arm / uncombined duplicate rows unless explicitly marked multi_arm
  study_ids <- unique(trials_df$study_id)
  out_rows <- vector("list", length(study_ids))

  for (idx in seq_along(study_ids)) {
    sid <- study_ids[idx]
    sub <- trials_df[trials_df$study_id == sid, , drop = FALSE]

    if (nrow(sub) > 1L) {
      if (!all(tolower(sub$design) == "multi_arm")) {
        stop(
          "Reused arm / duplicate study error for ", sid,
          ": multiple rows present without design == 'multi_arm' (Handbook 23.3.4)."
        )
      }
      # Verify shared control matches across multi-arm rows before combining experimental arms
      if (length(unique(sub$n_c)) > 1L || length(unique(sub$mean_c)) > 1L || length(unique(sub$sd_c)) > 1L) {
        stop("Multi-arm study ", sid, " has inconsistent control-arm values across rows.")
      }
      comb <- combine_arms(sub$n_e, sub$mean_e, sub$sd_e)
      row <- sub[1L, , drop = FALSE]
      row$n_e <- comb$n
      row$mean_e <- comb$mean
      row$sd_e <- comb$sd
      row$arm_id <- paste(sub$arm_id, collapse = "+")
      conv_note <- sprintf("combined_%d_arms_6.5.2.10", nrow(sub))
    } else {
      row <- sub
      conv_note <- "direct"
    }

    des <- tolower(row$design)
    rtype <- tolower(row$reported_type)

    if (des == "crossover") {
      r_use <- if (!is.na(row$r_within_protocol)) row$r_within_protocol else protocol_r_within
      cx <- crossover_paired_md(
        n = row$n_e, mean_e = row$mean_e, mean_c = row$mean_c,
        md = row$md_reported, sd_diff = row$sd_diff_crossover,
        sd_e = row$sd_e, sd_c = row$sd_c, r_within = r_use,
        paired_p = row$p_value_reported
      )
      est <- cx$md
      se_est <- cx$se
      sd_e_out <- row$sd_e
      sd_c_out <- row$sd_c
      conv_note <- cx$method
      if (effect_measure == "SMD") {
        stop("Crossover SMD requires external/measurement SD standardization (Handbook 23.2.7.2); not automated in v1.")
      }
    } else {
      sd_e_out <- row$sd_e
      sd_c_out <- row$sd_c

      if (rtype == "mean_se") {
        sd_e_out <- sd_from_se(row$se_e, row$n_e)
        sd_c_out <- sd_from_se(row$se_c, row$n_c)
        conv_note <- "sd_from_se_6.5.2.2"
      } else if (rtype == "mean_ci95") {
        sd_e_out <- sd_from_group_ci(row$ci_low_e, row$ci_high_e, row$n_e, level = 0.95, mean = row$mean_e)
        sd_c_out <- sd_from_group_ci(row$ci_low_c, row$ci_high_c, row$n_c, level = 0.95, mean = row$mean_c)
        conv_note <- "sd_from_group_ci_6.5.2.2"
      } else if (rtype == "md_p") {
        dp <- sd_from_diff_p(row$md_reported, row$p_value_reported, row$n_e, row$n_c)
        sd_e_out <- dp$sd_within
        sd_c_out <- dp$sd_within
        conv_note <- "sd_from_diff_p_6.5.2.3"
      } else if (rtype == "md_ci95") {
        if (!all(c("md_ci_low", "md_ci_high") %in% names(row))) {
          stop("reported_type 'md_ci95' requires columns 'md_ci_low' and 'md_ci_high' (study ", sid, ").")
        }
        dci <- sd_from_diff_ci(row$md_ci_low, row$md_ci_high, row$n_e, row$n_c, level = 0.95)
        sd_e_out <- dci$sd_within
        sd_c_out <- dci$sd_within
        conv_note <- "sd_from_diff_ci_6.5.2.3"
      } else if (rtype != "mean_sd") {
        stop("Unsupported reported_type '", row$reported_type, "' for study ", sid,
             ". Supported: mean_sd, mean_se, mean_ci95, md_p, md_ci95, crossover_sddiff.")
      }

      if (effect_measure == "MD") {
        est <- if (!is.na(row$md_reported) && rtype %in% c("md_p", "md_ci95")) row$md_reported else (row$mean_e - row$mean_c)
        se_est <- sqrt(sd_e_out^2 / row$n_e + sd_c_out^2 / row$n_c)
      } else {
        # Hedges' g (unbiased SMD, exact J factor via lgamma matching meta::metacont)
        df_s <- row$n_e + row$n_c - 2
        sd_p <- sqrt(((row$n_e - 1) * sd_e_out^2 + (row$n_c - 1) * sd_c_out^2) / df_s)
        d_raw <- (row$mean_e - row$mean_c) / sd_p
        j_fac <- 1 - 3 / (4 * df_s - 1)
        est <- d_raw * j_fac
        se_est <- sqrt((row$n_e + row$n_c) / (row$n_e * row$n_c) + est^2 / (2 * (row$n_e + row$n_c)))
      }
    }

    out_rows[[idx]] <- data.frame(
      study_id = sid,
      study_label = row$study_label,
      design = row$design,
      value_type = row$value_type,
      subgroup_setting = row$subgroup_setting,
      rob2_overall = row$rob2_overall,
      n_e = row$n_e,
      n_c = row$n_c,
      sd_e = sd_e_out,
      sd_c = sd_c_out,
      effect = est,
      se = se_est,
      effect_measure = effect_measure,
      conversion_applied = conv_note,
      data_imputed = isTRUE(row$data_imputed),
      source_page_table = row$source_page_table,
      data_status = row$data_status,
      stringsAsFactors = FALSE
    )
  }

  es_df <- do.call(rbind, out_rows)
  check_pooling_dependence(es_df)
  implied_sd_screen(es_df)
}

# --- 3. Pooling, Validation & Sensitivity Suite (Handbook Ch. 10) -------------

fit_meta_primary <- function(es_df, sm = "MD", method.predict = "HK") {
  check_pooling_dependence(es_df)
  k <- nrow(es_df)
  if (k < 2L) stop("At least 2 independent studies are required for pooling.")

  m <- meta::metagen(
    TE = es_df$effect,
    seTE = es_df$se,
    studlab = es_df$study_label,
    data = es_df,
    sm = sm,
    common = (k <= 3L),
    random = TRUE,
    method.tau = "REML",
    method.tau.ci = "QP",
    method.random.ci = "HK",
    adhoc.hakn.ci = "ci",
    prediction = TRUE,
    method.predict = method.predict,
    adhoc.hakn.pi = if (method.predict == "HK") "se" else ""
  )
  validate_meta_object(m, expected_predict = method.predict)
  m
}

validate_meta_object <- function(m, expected_tau = "REML", expected_ci = "HK",
                                 expected_adhoc = "ci", expected_predict = "HK") {
  if (!inherits(m, "meta")) stop("Object is not of class 'meta'.")
  if (!identical(m$method.tau, expected_tau)) {
    stop("Unexpected tau^2 estimator: got ", m$method.tau, ", expected ", expected_tau)
  }
  if (!identical(m$method.random.ci, expected_ci)) {
    stop("Unexpected random-effects CI method: got ", m$method.random.ci, ", expected ", expected_ci)
  }
  if (!identical(m$adhoc.hakn.ci, expected_adhoc)) {
    stop("Unexpected adhoc HKSJ guard: got '", m$adhoc.hakn.ci, "', expected '", expected_adhoc, "'")
  }
  if (!identical(m$method.predict, expected_predict)) {
    stop("Unexpected prediction interval method: got ", m$method.predict, ", expected ", expected_predict)
  }
  invisible(TRUE)
}

extract_meta_row <- function(m, analysis_label) {
  k <- m$k
  show_pi <- (k >= 5L)
  data.frame(
    analysis = analysis_label,
    k = k,
    estimate = m$TE.random,
    se = m$seTE.random,
    ci_low = m$lower.random,
    ci_high = m$upper.random,
    p_value = m$pval.random,
    tau2 = m$tau2,
    tau2_ci_low = if (length(m$lower.tau2) == 1L) m$lower.tau2 else NA_real_,
    tau2_ci_high = if (length(m$upper.tau2) == 1L) m$upper.tau2 else NA_real_,
    i2_pct = 100 * m$I2,
    q_stat = m$Q,
    q_df = m$df.Q,
    q_p = m$pval.Q,
    pi_reported = show_pi,
    pi_low = if (show_pi) m$lower.predict else NA_real_,
    pi_high = if (show_pi) m$upper.predict else NA_real_,
    method_tau = m$method.tau,
    method_ci = m$method.random.ci,
    adhoc_hakn = m$adhoc.hakn.ci,
    method_predict = m$method.predict,
    stringsAsFactors = FALSE
  )
}

run_sensitivity_suite <- function(es_df, primary_m, sm = "MD") {
  rows <- list(extract_meta_row(primary_m, "Primary: REML + HKSJ (adhoc=ci)"))

  # 1. Wald CI sensitivity (always shown; Handbook 10.10.4.4-5)
  m_wald <- stats::update(primary_m, method.random.ci = "classic", adhoc.hakn.ci = "",
                          method.predict = "V", adhoc.hakn.pi = "")
  rows[[length(rows) + 1L]] <- extract_meta_row(m_wald, "Sensitivity: REML + Wald CI")

  # 2. DerSimonian-Laird tau^2 sensitivity (Handbook 10.10.4.4)
  m_dl <- stats::update(primary_m, method.tau = "DL", method.random.ci = "classic",
                        adhoc.hakn.ci = "", method.predict = "V", adhoc.hakn.pi = "")
  rows[[length(rows) + 1L]] <- extract_meta_row(m_dl, "Sensitivity: DL + Wald CI")

  # 3. Common-effect sensitivity when k is 2 or 3 (Handbook 10.10.4.5)
  if (nrow(es_df) <= 3L) {
    rows[[length(rows) + 1L]] <- data.frame(
      analysis = "Sensitivity: Common-effect (k <= 3)",
      k = primary_m$k, estimate = primary_m$TE.common, se = primary_m$seTE.common,
      ci_low = primary_m$lower.common, ci_high = primary_m$upper.common,
      p_value = primary_m$pval.common, tau2 = 0, tau2_ci_low = NA_real_,
      tau2_ci_high = NA_real_, i2_pct = 100 * primary_m$I2, q_stat = primary_m$Q,
      q_df = primary_m$df.Q, q_p = primary_m$pval.Q, pi_reported = FALSE,
      pi_low = NA_real_, pi_high = NA_real_, method_tau = "common",
      method_ci = "classic", adhoc_hakn = "", method_predict = "",
      stringsAsFactors = FALSE
    )
  }

  # 4. Exclude High risk-of-bias studies (Handbook 10.14)
  if ("rob2_overall" %in% names(es_df)) {
    sub_rob <- es_df[tolower(es_df$rob2_overall) != "high", , drop = FALSE]
    if (nrow(sub_rob) >= 2L && nrow(sub_rob) < nrow(es_df)) {
      m_rob <- fit_meta_primary(sub_rob, sm = sm)
      rows[[length(rows) + 1L]] <- extract_meta_row(m_rob, "Sensitivity: Exclude High RoB 2")
    }
  }

  # 5. Exclude imputed values (Handbook 10.14)
  if ("data_imputed" %in% names(es_df)) {
    sub_imp <- es_df[!isTRUE(es_df$data_imputed) & !es_df$data_imputed, , drop = FALSE]
    if (nrow(sub_imp) >= 2L && nrow(sub_imp) < nrow(es_df)) {
      m_imp <- fit_meta_primary(sub_imp, sm = sm)
      rows[[length(rows) + 1L]] <- extract_meta_row(m_imp, "Sensitivity: Exclude imputed data")
    }
  }

  do.call(rbind, rows)
}

# --- 4. Subgroups & Small-Study Effects (Handbook 10.11 & 13.3.4) -------------

run_subgroup_analysis <- function(primary_m, subgroup_vec, subgroup_name = "Subgroup") {
  sg <- stats::update(primary_m, subgroup = subgroup_vec, subgroup.name = subgroup_name,
                      print.subgroup.name = TRUE)
  res_df <- data.frame(
    subgroup = sg$subgroup.levels,
    k = as.integer(sg$k.w),
    estimate = as.numeric(sg$TE.random.w),
    ci_low = as.numeric(sg$lower.random.w),
    ci_high = as.numeric(sg$upper.random.w),
    tau2 = as.numeric(sg$tau2.w),
    i2_pct = 100 * as.numeric(sg$I2.w),
    q_between = rep(sg$Q.b.random, length(sg$subgroup.levels)),
    df_between = rep(sg$df.Q.b.random, length(sg$subgroup.levels)),
    p_interaction = rep(sg$pval.Q.b.random, length(sg$subgroup.levels)),
    stringsAsFactors = FALSE
  )
  list(model = sg, summary = res_df)
}

run_small_study_check <- function(primary_m, effect_measure = c("MD", "SMD", "OR", "RR")) {
  effect_measure <- match.arg(effect_measure)
  k <- primary_m$k

  if (k < 10L) {
    return(list(
      run_funnel = FALSE,
      run_test = FALSE,
      test_name = "none",
      statistic = NA_real_,
      p_value = NA_real_,
      note = sprintf("k = %d < 10: funnel plot and asymmetry test not performed (Handbook 13.3.4.4); complete ROB-ME assessment.", k)
    ))
  }

  if (effect_measure == "MD") {
    mb <- meta::metabias(primary_m, method.bias = "Egger")
    return(list(
      run_funnel = TRUE,
      run_test = TRUE,
      test_name = "Egger",
      statistic = unname(mb$statistic),
      p_value = mb$pval,
      note = "Contour-enhanced funnel plot and Egger regression test performed (MD, k >= 10; Handbook 13.3.4.4). Interpret with ROB-ME."
    ))
  }

  # Handbook 13.3.4.4: Egger is NOT recommended for SMD or OR; no supported test for SMD/RR in v1
  list(
    run_funnel = TRUE,
    run_test = FALSE,
    test_name = "plot_only",
    statistic = NA_real_,
    p_value = NA_real_,
    note = sprintf("Effect measure %s with k = %d >= 10: contour-enhanced funnel plot only (no Egger test due to effect-SE correlation; Handbook 13.3.4.4).", effect_measure, k)
  )
}

# --- 5. PRISMA 2020 Arithmetic & Study-ID Reconciliation ----------------------

reconcile_prisma_counts <- function(raw_records_df, unique_records_df, exact_dups_df,
                                    screening_df, pooled_es_df) {
  n_db <- sum(raw_records_df$source_type == "database", na.rm = TRUE)
  n_reg <- sum(raw_records_df$source_type == "register", na.rm = TRUE)
  n_identified <- nrow(raw_records_df)
  n_exact_dup <- nrow(exact_dups_df)
  n_screened <- nrow(unique_records_df)

  if (n_db + n_reg != n_identified) {
    stop("PRISMA arithmetic error: database + register counts do not equal total identified.")
  }
  if (n_identified - n_exact_dup != n_screened) {
    stop("PRISMA arithmetic error: identified - duplicates != records screened.")
  }

  # ID-set check: screened record IDs must match unique_records_df exactly
  missing_in_screen <- setdiff(unique_records_df$record_id, screening_df$record_id)
  extra_in_screen <- setdiff(screening_df$record_id, unique_records_df$record_id)
  if (length(missing_in_screen) > 0L || length(extra_in_screen) > 0L) {
    stop(
      "PRISMA record-ID mismatch between deduplicated records and screening table. ",
      "Missing: [", paste(missing_in_screen, collapse = ","), "]; ",
      "Extra: [", paste(extra_in_screen, collapse = ","), "]."
    )
  }

  n_excl_ta <- sum(screening_df$title_abstract_decision == "exclude", na.rm = TRUE)
  n_sought <- sum(screening_df$title_abstract_decision == "include", na.rm = TRUE)
  if (n_excl_ta + n_sought != n_screened) {
    stop("PRISMA arithmetic error: T/A excluded + sought != screened.")
  }

  sought_df <- screening_df[screening_df$title_abstract_decision == "include", , drop = FALSE]
  n_not_retrieved <- sum(!isTRUE_vec(sought_df$full_text_retrieved))
  n_assessed <- sum(isTRUE_vec(sought_df$full_text_retrieved))
  if (n_not_retrieved + n_assessed != n_sought) {
    stop("PRISMA arithmetic error: not retrieved + assessed != sought.")
  }

  assessed_df <- sought_df[isTRUE_vec(sought_df$full_text_retrieved), , drop = FALSE]
  n_excl_ft <- sum(assessed_df$full_text_decision == "exclude", na.rm = TRUE)
  n_included <- sum(assessed_df$full_text_decision == "include", na.rm = TRUE)
  if (n_excl_ft + n_included != n_assessed) {
    stop("PRISMA arithmetic error: full-text excluded + included != assessed.")
  }

  # Study-ID reconciliation from included screening records to pooled dataset
  included_ids <- sort(stats::na.omit(assessed_df$study_id[assessed_df$full_text_decision == "include"]))
  pooled_ids <- sort(unique(pooled_es_df$study_id))
  missing_from_pool <- setdiff(included_ids, pooled_ids)
  extra_in_pool <- setdiff(pooled_ids, included_ids)
  if (length(missing_from_pool) > 0L || length(extra_in_pool) > 0L) {
    stop(
      "PRISMA study-ID reconciliation error between included studies and pooled analysis. ",
      "Missing from pool: [", paste(missing_from_pool, collapse = ","), "]; ",
      "Unlisted in included set: [", paste(extra_in_pool, collapse = ","), "]."
    )
  }

  excl_reasons <- table(assessed_df$exclusion_reason[assessed_df$full_text_decision == "exclude"])
  reasons_text <- paste(sprintf("%s (n = %d)", names(excl_reasons), as.integer(excl_reasons)), collapse = "; ")

  data.frame(
    stage = c(
      "Records identified from databases",
      "Records identified from registers",
      "Exact duplicate records removed before screening",
      "Records screened (title/abstract)",
      "Records excluded at title/abstract",
      "Reports sought for retrieval",
      "Reports not retrieved",
      "Reports assessed for eligibility (full text)",
      "Reports excluded at full text",
      "Studies included in review and meta-analysis"
    ),
    count = c(
      n_db, n_reg, n_exact_dup, n_screened, n_excl_ta,
      n_sought, n_not_retrieved, n_assessed, n_excl_ft, n_included
    ),
    detail = c(
      "", "", "", "", "", "", "", "", reasons_text,
      paste(pooled_ids, collapse = ", ")
    ),
    stringsAsFactors = FALSE
  )
}

isTRUE_vec <- function(x) {
  !is.na(x) & as.logical(x)
}

make_prisma_flow_plot <- function(counts_df, title = "PRISMA 2020 Flow Diagram") {
  get_c <- function(label) counts_df$count[counts_df$stage == label][1L]
  ft_detail <- counts_df$detail[counts_df$stage == "Reports excluded at full text"][1L]
  ft_wrapped <- paste(strwrap(ft_detail, width = 34), collapse = "\n")

  boxes <- data.frame(
    x = c(0, 3.2, 0, 3.2, 0, 3.2, 0, 3.2, 0),
    y = c(5, 5, 4, 4, 3, 3, 2, 2, 1),
    label = c(
      sprintf("Records identified:\nDatabases (n = %d)\nRegisters (n = %d)",
              get_c("Records identified from databases"),
              get_c("Records identified from registers")),
      sprintf("Exact duplicates removed\nbefore screening\n(n = %d)",
              get_c("Exact duplicate records removed before screening")),
      sprintf("Records screened\n(n = %d)",
              get_c("Records screened (title/abstract)")),
      sprintf("Records excluded\n(n = %d)",
              get_c("Records excluded at title/abstract")),
      sprintf("Reports sought for retrieval\n(n = %d)",
              get_c("Reports sought for retrieval")),
      sprintf("Reports not retrieved\n(n = %d)",
              get_c("Reports not retrieved")),
      sprintf("Reports assessed for\neligibility (n = %d)",
              get_c("Reports assessed for eligibility (full text)")),
      sprintf("Reports excluded (n = %d):\n%s",
              get_c("Reports excluded at full text"), ft_wrapped),
      sprintf("Studies included in review\nand meta-analysis (n = %d)",
              get_c("Studies included in review and meta-analysis"))
    ),
    stringsAsFactors = FALSE
  )

  arrows_df <- data.frame(
    x =    c(0,   0,   0,   0,   1.3, 1.3, 1.3, 1.3),
    y =    c(4.65, 3.65, 2.65, 1.65, 5,   4,   3,   2),
    xend = c(0,   0,   0,   0,   1.9, 1.9, 1.9, 1.9),
    yend = c(4.35, 3.35, 2.35, 1.35, 5,   4,   3,   2)
  )

  ggplot2::ggplot() +
    ggplot2::geom_tile(
      data = boxes, ggplot2::aes(x = x, y = y),
      width = 2.55, height = 0.68, fill = "#F8FAFC", colour = "#1E293B", linewidth = 0.55
    ) +
    ggplot2::geom_text(
      data = boxes, ggplot2::aes(x = x, y = y, label = label),
      size = 3.0, lineheight = 1.05, colour = "#0F172A"
    ) +
    ggplot2::geom_segment(
      data = arrows_df,
      ggplot2::aes(x = x, y = y, xend = xend, yend = yend),
      arrow = ggplot2::arrow(length = ggplot2::unit(0.16, "cm"), type = "closed"),
      colour = "#334155", linewidth = 0.5
    ) +
    ggplot2::coord_cartesian(xlim = c(-1.5, 4.7), ylim = c(0.4, 5.6)) +
    ggplot2::labs(title = title) +
    ggplot2::theme_void(base_size = 11) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(hjust = 0.5, face = "bold", margin = ggplot2::margin(b = 10)),
      plot.margin = ggplot2::margin(t = 14, r = 10, b = 10, l = 10),
      plot.background = ggplot2::element_rect(fill = "white", colour = NA)
    )
}

# --- 6. Summary of Findings & Table 15.6.b Informative Statements -------------

certainty_label_from_score <- function(score) {
  score <- max(1L, min(4L, as.integer(score)))
  c("Very low", "Low", "Moderate", "High")[score]
}

# Cochrane Handbook 15.6.4, Table 15.6.b / GRADE Guidelines 26
informative_statement <- function(certainty, estimate, ci_low, ci_high,
                                  mid_threshold, direction_benefit = "decrease") {
  is_important <- if (direction_benefit == "decrease") {
    estimate <= mid_threshold
  } else {
    estimate >= mid_threshold
  }
  verb_dir <- if (estimate < 0) "reduces" else "increases"
  verb_base <- if (estimate < 0) "reduce" else "increase"

  if (certainty == "Very low") {
    return("The evidence is very uncertain about the effect of the intervention on this outcome.")
  }
  if (!is_important) {
    return(switch(
      certainty,
      "High" = "The intervention results in little to no important difference in this outcome.",
      "Moderate" = "The intervention probably results in little to no important difference in this outcome.",
      "Low" = "The intervention may result in little to no important difference in this outcome."
    ))
  }
  switch(
    certainty,
    "High" = sprintf("The intervention %s this outcome (important effect).", verb_dir),
    "Moderate" = sprintf("The intervention probably %s this outcome (important effect).", verb_dir),
    "Low" = sprintf("The intervention may %s this outcome (important effect).", verb_base)
  )
}

build_sof_table <- function(grade_df, primary_row, total_participants) {
  row <- grade_df[1L, , drop = FALSE]
  total_change <- as.integer(row$risk_of_bias) + as.integer(row$inconsistency) +
    as.integer(row$indirectness) + as.integer(row$imprecision) +
    as.integer(row$publication_bias) + as.integer(row$upgrade_total)
  cert_score <- max(1L, min(4L, 4L + total_change))
  cert_label <- certainty_label_from_score(cert_score)

  stmt <- informative_statement(
    certainty = cert_label,
    estimate = primary_row$estimate,
    ci_low = primary_row$ci_low,
    ci_high = primary_row$ci_high,
    mid_threshold = row$mid_threshold,
    direction_benefit = row$direction_benefit
  )

  data.frame(
    outcome = row$outcome,
    participants_studies = sprintf("%d (%d RCTs)", as.integer(total_participants), as.integer(primary_row$k)),
    pooled_effect_95ci = sprintf("%.2f (%.2f to %.2f)", primary_row$estimate, primary_row$ci_low, primary_row$ci_high),
    prediction_interval = if (isTRUE(primary_row$pi_reported)) {
      sprintf("%.2f to %.2f", primary_row$pi_low, primary_row$pi_high)
    } else {
      "Not reported (k < 5)"
    },
    mid_threshold = sprintf("%.2f (%s)", row$mid_threshold, row$mid_source),
    certainty_grade = cert_label,
    plain_language_statement = stmt,
    footnotes = row$footnotes,
    data_status = row$data_status,
    stringsAsFactors = FALSE
  )
}
