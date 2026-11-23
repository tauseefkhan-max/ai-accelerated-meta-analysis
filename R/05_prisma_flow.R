# ==============================================================================
# Stage 05 — PRISMA 2020 Arithmetic & Study-ID Reconciliation + Flow Diagram
# Stops immediately on any count discrepancy or missing/unlisted study ID.
# Licence: MIT (see LICENSE)
# ==============================================================================

if (!exists("reconcile_prisma_counts", mode = "function")) {
  source(file.path("R", "functions.R"))
}

run_05_prisma_flow <- function(input_dir = file.path("example", "input"),
                               output_dir = file.path("example", "output")) {
  raw_df <- utils::read.csv(file.path(output_dir, "all_records_raw.csv"), stringsAsFactors = FALSE)
  uniq_df <- utils::read.csv(file.path(output_dir, "records_for_screening.csv"), stringsAsFactors = FALSE)
  dups_df <- utils::read.csv(file.path(output_dir, "exact_duplicates_removed.csv"), stringsAsFactors = FALSE)
  screen_df <- utils::read.csv(file.path(input_dir, "screening_decisions.csv"), stringsAsFactors = FALSE)
  es_df <- utils::read.csv(file.path(output_dir, "effect_sizes.csv"), stringsAsFactors = FALSE)

  counts_df <- reconcile_prisma_counts(
    raw_records_df = raw_df,
    unique_records_df = uniq_df,
    exact_dups_df = dups_df,
    screening_df = screen_df,
    pooled_es_df = es_df
  )
  utils::write.csv(counts_df, file.path(output_dir, "prisma_counts.csv"), row.names = FALSE)

  p <- make_prisma_flow_plot(counts_df)
  ggplot2::ggsave(file.path(output_dir, "prisma_flow.png"), plot = p, width = 8.5, height = 7.5, dpi = 300)
  ggplot2::ggsave(file.path(output_dir, "prisma_flow.pdf"), plot = p, width = 8.5, height = 7.5)

  invisible(counts_df)
}

if (sys.nframe() == 0L) {
  cnt <- run_05_prisma_flow()
  n_inc <- cnt$count[cnt$stage == "Studies included in review and meta-analysis"]
  message(sprintf("Stage 05 done: PRISMA counts and study IDs reconciled cleanly (%d included studies).", n_inc))
}
