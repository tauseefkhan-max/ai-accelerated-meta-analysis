# ==============================================================================
# R/04 (Workflow Stage 07) — Prespecified Subgroups & Small-Study Effects
# Formal test for subgroup differences; contour-enhanced funnel plot at k >= 10;
# Egger test for MD only (plot-only for SMD/RR per Handbook 13.3.4.4).
# Usage: Rscript R/04_subgroups_and_small_study.R [--output-dir=DIR]
#        [--subgroup-col=COL] [--subgroup-label="..."] [--sm=MD|SMD]
# Licence: MIT (see LICENSE)
# ==============================================================================

if (!exists("run_subgroup_analysis", mode = "function")) {
  source(file.path("R", "functions.R"))
}

run_04_subgroups_and_small_study <- function(output_dir = file.path("example", "output"),
                                             subgroup_col = NULL,
                                             subgroup_label = NULL,
                                             effect_measure = NULL,
                                             label_left = NULL,
                                             label_right = NULL) {
  es_path <- file.path(output_dir, "effect_sizes.csv")
  m_path <- file.path(output_dir, "meta_primary.rds")
  if (!file.exists(es_path) || !file.exists(m_path)) {
    stop("Run R/02_effect_sizes.R and R/03_meta_analysis.R first.")
  }

  es_df <- utils::read.csv(es_path, stringsAsFactors = FALSE)
  m_primary <- readRDS(m_path)

  # Derive effect_measure directly from saved model & effect_sizes.csv; reject contradictions
  sm_use <- m_primary$sm
  if ("effect_measure" %in% names(es_df)) {
    u_sm <- unique(stats::na.omit(as.character(es_df$effect_measure)))
    if (length(u_sm) == 1L && !identical(u_sm[1L], sm_use)) {
      stop("meta_primary.rds sm ('", sm_use, "') disagrees with effect_sizes.csv ('", u_sm[1L], "').")
    }
  }
  if (!is.null(effect_measure) && !identical(effect_measure, sm_use)) {
    stop("Requested effect_measure ('", effect_measure, "') disagrees with fitted model ('", sm_use, "').")
  }

  is_syn <- is_synthetic_df(es_df)
  if (is.null(subgroup_col) && is_syn && ("subgroup_setting" %in% names(es_df))) {
    subgroup_col <- "subgroup_setting"
    if (is.null(subgroup_label)) subgroup_label <- "Clinical Setting"
  }
  if (!is.null(subgroup_col) && !nzchar(trimws(subgroup_col))) subgroup_col <- NULL
  if (!is.null(subgroup_col) && is.null(subgroup_label)) subgroup_label <- subgroup_col

  if (is.null(label_left)) {
    label_left <- if (is_syn) "Favours Intervention X" else "Lower in Intervention"
  }
  if (is.null(label_right)) {
    label_right <- if (is_syn) "Favours Control" else "Higher in Intervention"
  }
  syn_tag <- if (is_syn) " (SYNTHETIC)" else ""

  # 1. Prespecified subgroup analysis (opt-in on real reviews)
  sg <- NULL
  if (!is.null(subgroup_col)) {
    if (!(subgroup_col %in% names(es_df))) {
      stop("Requested subgroup_col '", subgroup_col, "' not found in effect_sizes.csv.")
    }
    sg <- run_subgroup_analysis(m_primary, es_df[[subgroup_col]], subgroup_name = subgroup_label)
    utils::write.csv(sg$summary, file.path(output_dir, "subgroup_summary.csv"), row.names = FALSE)

    # Include study CIs, overall pooled CI, AND subgroup-level pooled CIs so nothing is clipped
    all_bounds <- c(
      sg$model$lower, sg$model$upper,
      sg$model$lower.random, sg$model$upper.random,
      sg$model$lower.random.w, sg$model$upper.random.w,
      0
    )
    rng <- range(all_bounds, na.rm = TRUE)
    pad <- 0.08 * diff(rng)
    xlim_sg <- c(floor((rng[1L] - pad) * 2) / 2, ceiling((rng[2L] + pad) * 2) / 2)

    draw_sg <- function() {
      meta::forest(
        sg$model,
        xlim = xlim_sg,
        prediction = FALSE,
        print.tau2 = TRUE,
        print.I2 = TRUE,
        print.subgroup.labels = TRUE,
        leftcols = c("studlab", "effect", "ci"),
        leftlabs = c("Study", sm_use, "95% CI"),
        rightcols = c("w.random"),
        rightlabs = c("Weight"),
        label.left = label_left,
        label.right = label_right
      )
    }

    grDevices::png(file.path(output_dir, "forest_subgroup.png"), width = 11, height = 7.5, units = "in", res = 300)
    draw_sg()
    grDevices::dev.off()

    grDevices::pdf(file.path(output_dir, "forest_subgroup.pdf"), width = 11, height = 7.5)
    draw_sg()
    grDevices::dev.off()
  }

  # 2. Small-study effects check (Handbook 13.3.4.2-13.3.4.5)
  ss <- run_small_study_check(m_primary, effect_measure = sm_use)
  ss_df <- data.frame(
    k = m_primary$k,
    effect_measure = sm_use,
    funnel_plotted = ss$run_funnel,
    asymmetry_test_run = ss$run_test,
    test_name = ss$test_name,
    statistic = ss$statistic,
    p_value = ss$p_value,
    note = ss$note,
    stringsAsFactors = FALSE
  )
  utils::write.csv(ss_df, file.path(output_dir, "small_study_check.csv"), row.names = FALSE)

  if (isTRUE(ss$run_funnel)) {
    draw_funnel <- function() {
      if (sm_use == "SMD") {
        # Zwetsloot 2017: use sample-size y-axis for SMD to avoid artefactual SMD-SE correlation
        meta::funnel(
          m_primary,
          yaxis = "size",
          studlab = FALSE,
          xlab = paste0(sm_use, syn_tag)
        )
        graphics::title(paste0("Funnel Plot vs. Sample Size (SMD", syn_tag, ")"))
      } else {
        meta::funnel(
          m_primary,
          contour = c(0.90, 0.95, 0.99),
          col.contour = c("#CBD5E1", "#E2E8F0", "#F1F5F9"),
          studlab = FALSE,
          xlab = paste0(sm_use, syn_tag)
        )
        graphics::legend(
          "topright",
          legend = c("p < 0.01", "0.01 < p < 0.05", "0.05 < p < 0.10", "p > 0.10"),
          fill = c("#F1F5F9", "#E2E8F0", "#CBD5E1", "white"),
          bty = "n", cex = 0.85
        )
        graphics::title(paste0("Contour-Enhanced Funnel Plot", syn_tag))
      }
    }

    grDevices::png(file.path(output_dir, "funnel_plot.png"), width = 7.5, height = 6, units = "in", res = 300)
    draw_funnel()
    grDevices::dev.off()

    grDevices::pdf(file.path(output_dir, "funnel_plot.pdf"), width = 7.5, height = 6)
    draw_funnel()
    grDevices::dev.off()
  }

  invisible(list(subgroup = sg, small_study = ss_df))
}

if (sys.nframe() == 0L) {
  cli <- parse_cli_args()
  res <- run_04_subgroups_and_small_study(
    output_dir = if (!is.null(cli$output_dir)) cli$output_dir else file.path("example", "output"),
    subgroup_col = cli$subgroup_col,
    subgroup_label = cli$subgroup_label,
    effect_measure = cli$sm,
    label_left = cli$label_left,
    label_right = cli$label_right
  )
  sg_msg <- if (!is.null(res$subgroup)) {
    sprintf("subgroup Q-between P = %.3f", res$subgroup$summary$p_interaction[1L])
  } else {
    "no subgroup column requested"
  }
  message(sprintf(
    "R/04 (Workflow Stage 07) done: %s; small-study test = %s (P = %s).",
    sg_msg,
    res$small_study$test_name,
    ifelse(is.na(res$small_study$p_value), "NA", sprintf("%.3f", res$small_study$p_value))
  ))
}
