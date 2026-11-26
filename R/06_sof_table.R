# ==============================================================================
# R/06 (Workflow Stage 08) — Summary of Findings Table (Core GRADE 2025)
# Combines scripted meta-analysis outputs with human-completed GRADE ratings.
# Generates Table 15.6.b informative statements (one outcome per call in v1).
# Usage: Rscript R/06_sof_table.R [--input-dir=DIR] [--output-dir=DIR]
# Licence: MIT (see LICENSE)
# ==============================================================================

if (!exists("build_sof_table", mode = "function")) {
  source(file.path("R", "functions.R"))
}

run_06_sof_table <- function(input_dir = file.path("example", "input"),
                             output_dir = file.path("example", "output")) {
  grade_df <- utils::read.csv(file.path(input_dir, "grade_ratings.csv"), stringsAsFactors = FALSE)
  meta_df <- utils::read.csv(file.path(output_dir, "meta_summary.csv"), stringsAsFactors = FALSE)
  es_df <- utils::read.csv(file.path(output_dir, "effect_sizes.csv"), stringsAsFactors = FALSE)

  primary_row <- meta_df[1L, , drop = FALSE]
  if ("effect_measure" %in% names(es_df)) {
    primary_row$effect_measure <- unique(es_df$effect_measure)[1L]
  }
  # Crossover participants contribute once to total unique participants
  total_n <- sum(ifelse(tolower(es_df$design) == "crossover", es_df$n_e, es_df$n_e + es_df$n_c))

  sof_df <- build_sof_table(grade_df, primary_row, total_participants = total_n)
  utils::write.csv(sof_df, file.path(output_dir, "sof_table.csv"), row.names = FALSE)

  is_syn <- is_synthetic_df(es_df) || is_synthetic_df(grade_df)
  heading <- if (is_syn) "# Summary of Findings (SYNTHETIC Example)" else "# Summary of Findings"
  thresh_col_hdr <- if (grepl("^Null", sof_df$mid_threshold[1L])) "Prespecified Threshold" else "Prespecified MID"
  md_lines <- c(
    heading,
    "",
    sprintf("| Outcome | Participants (Studies) | Pooled Effect (95%% CI) | 95%% Prediction Interval | %s | Certainty (GRADE) | Plain-Language Statement (Handbook Table 15.6.b) |", thresh_col_hdr),
    "|---|---|---|---|---|---|---|",
    sprintf(
      "| %s | %s | %s | %s | %s | **%s** | %s |",
      sof_df$outcome, sof_df$participants_studies, sof_df$pooled_effect_95ci,
      sof_df$prediction_interval, sof_df$mid_threshold, sof_df$certainty_grade,
      sof_df$plain_language_statement
    ),
    "",
    paste0("**Footnotes:** ", sof_df$footnotes)
  )
  if (is_syn) {
    md_lines <- c(md_lines, "", "*Note: All inputs and outputs above are SYNTHETIC demonstration data.*")
  }
  writeLines(md_lines, file.path(output_dir, "sof_table.md"))

  invisible(sof_df)
}

if (sys.nframe() == 0L) {
  cli <- parse_cli_args()
  sof <- run_06_sof_table(
    input_dir = if (!is.null(cli$input_dir)) cli$input_dir else file.path("example", "input"),
    output_dir = if (!is.null(cli$output_dir)) cli$output_dir else file.path("example", "output")
  )
  message(sprintf("R/06 (Workflow Stage 08) done: SoF table written (GRADE certainty: %s).", sof$certainty_grade[1L]))
}
