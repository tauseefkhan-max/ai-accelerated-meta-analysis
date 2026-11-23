# ==============================================================================
# Stage 06 — Summary of Findings (SoF) Table (Core GRADE 2025 + Handbook Ch. 14-15)
# Combines scripted meta-analysis outputs with human-completed GRADE ratings.
# Generates Table 15.6.b informative statements.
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
  # Crossover participants contribute once to total unique participants
  total_n <- sum(ifelse(tolower(es_df$design) == "crossover", es_df$n_e, es_df$n_e + es_df$n_c))

  sof_df <- build_sof_table(grade_df, primary_row, total_participants = total_n)
  utils::write.csv(sof_df, file.path(output_dir, "sof_table.csv"), row.names = FALSE)

  md_lines <- c(
    "# Summary of Findings (SYNTHETIC Example)",
    "",
    "| Outcome | Participants (Studies) | Pooled Effect (95% CI) | 95% Prediction Interval | Prespecified MID | Certainty (GRADE) | Plain-Language Statement (Handbook Table 15.6.b) |",
    "|---|---|---|---|---|---|---|",
    sprintf(
      "| %s | %s | %s | %s | %s | **%s** | %s |",
      sof_df$outcome, sof_df$participants_studies, sof_df$pooled_effect_95ci,
      sof_df$prediction_interval, sof_df$mid_threshold, sof_df$certainty_grade,
      sof_df$plain_language_statement
    ),
    "",
    paste0("**Footnotes:** ", sof_df$footnotes),
    "",
    "*Note: All inputs and outputs above are SYNTHETIC demonstration data.*"
  )
  writeLines(md_lines, file.path(output_dir, "sof_table.md"))

  invisible(sof_df)
}

if (sys.nframe() == 0L) {
  sof <- run_06_sof_table()
  message(sprintf("Stage 06 done: SoF table written (GRADE certainty: %s).", sof$certainty_grade[1L]))
}
