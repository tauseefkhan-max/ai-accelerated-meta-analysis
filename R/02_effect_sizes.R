# ==============================================================================
# Stage 02 — Effect Sizes, Conversions, and Implied-SD Screen
# Implements Cochrane Handbook Ch. 6 (6.5.2.x) and Ch. 23 (23.1-23.3).
# Flags suspicious SDs without ever modifying extracted values silently.
# Licence: MIT (see LICENSE)
# ==============================================================================

if (!exists("prepare_effect_sizes", mode = "function")) {
  source(file.path("R", "functions.R"))
}

run_02_effect_sizes <- function(input_dir = file.path("example", "input"),
                                output_dir = file.path("example", "output"),
                                effect_measure = "MD",
                                protocol_r_within = NA_real_) {
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

  trials_path <- file.path(input_dir, "extraction_trials.csv")
  if (!file.exists(trials_path)) stop("Extraction file not found: ", trials_path)
  trials_df <- utils::read.csv(trials_path, stringsAsFactors = FALSE)

  es_df <- prepare_effect_sizes(
    trials_df,
    effect_measure = effect_measure,
    protocol_r_within = protocol_r_within
  )

  utils::write.csv(es_df, file.path(output_dir, "effect_sizes.csv"), row.names = FALSE)

  flagged <- es_df[es_df$sd_screen_flag != "ok", , drop = FALSE]
  utils::write.csv(flagged, file.path(output_dir, "implied_sd_flags.csv"), row.names = FALSE)

  invisible(es_df)
}

if (sys.nframe() == 0L) {
  es <- run_02_effect_sizes()
  n_flag <- sum(es$sd_screen_flag != "ok")
  message(sprintf("Stage 02 done: %d independent trials prepared; %d SD screen flag(s).", nrow(es), n_flag))
}
