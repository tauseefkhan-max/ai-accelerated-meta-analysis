# ==============================================================================
# R/01 (Workflow Stage 03) — Merge Search Exports & Deduplicate (Handbook Ch. 4)
# Removes exact duplicates only; lists near-duplicates for human review.
# Usage: Rscript R/01_deduplicate.R [--input-dir=DIR] [--output-dir=DIR]
# Licence: MIT (see LICENSE)
# ==============================================================================

if (!exists("deduplicate_records", mode = "function")) {
  source(file.path("R", "functions.R"))
}

run_01_deduplicate <- function(input_dir = file.path("example", "input"),
                               output_dir = file.path("example", "output"),
                               near_dist_threshold = 5L) {
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

  ris_files <- sort(list.files(input_dir, pattern = "\\.ris$", full.names = TRUE))
  if (length(ris_files) == 0L) stop("No .ris search export files found in: ", input_dir)

  db_list <- lapply(ris_files, parse_ris_file)
  all_records <- do.call(rbind, db_list)

  reg_path <- file.path(input_dir, "search_registers.csv")
  if (file.exists(reg_path)) {
    reg_df <- utils::read.csv(reg_path, stringsAsFactors = FALSE)
    if (!("abstract" %in% names(reg_df))) reg_df$abstract <- ""
    common_cols <- c("record_id", "source", "source_type", "title", "first_author",
                     "year", "journal", "doi", "abstract")
    all_records <- rbind(all_records[, common_cols], reg_df[, common_cols])
  }

  # Ensure record_id is globally unique across exports (prefix with source if collisions exist)
  if (any(duplicated(all_records$record_id))) {
    dup_ids <- unique(all_records$record_id[duplicated(all_records$record_id)])
    hit <- all_records$record_id %in% dup_ids
    all_records$record_id[hit] <- paste0(all_records$source[hit], "_", all_records$record_id[hit])
    if (any(duplicated(all_records$record_id))) {
      all_records$record_id <- make.unique(all_records$record_id, sep = "_")
    }
  }

  dedup <- deduplicate_records(all_records, near_dist_threshold = near_dist_threshold)

  # Prepare screening sheet with 2 + 1 audit columns AND direct PRISMA R/05 handoff columns
  screen_sheet <- dedup$unique_records
  screen_sheet$model_1_decision <- ""
  screen_sheet$model_2_decision <- ""
  screen_sheet$arbiter_decision <- ""
  screen_sheet$human_decision <- ""
  screen_sheet$study_id <- ""
  screen_sheet$title_abstract_decision <- ""
  screen_sheet$full_text_retrieved <- ""
  screen_sheet$full_text_decision <- ""
  screen_sheet$in_meta_analysis <- ""
  screen_sheet$exclusion_reason <- ""

  utils::write.csv(all_records, file.path(output_dir, "all_records_raw.csv"), row.names = FALSE)
  utils::write.csv(dedup$exact_duplicates, file.path(output_dir, "exact_duplicates_removed.csv"), row.names = FALSE)
  utils::write.csv(dedup$possible_duplicates, file.path(output_dir, "possible_duplicates_to_check.csv"), row.names = FALSE)
  utils::write.csv(screen_sheet, file.path(output_dir, "records_for_screening.csv"), row.names = FALSE)

  counts <- data.frame(
    metric = c("identified_total", "identified_databases", "identified_registers",
               "exact_duplicates_removed", "unique_for_screening", "possible_duplicates_flagged"),
    count = c(
      nrow(all_records),
      sum(all_records$source_type == "database"),
      sum(all_records$source_type == "register"),
      nrow(dedup$exact_duplicates),
      nrow(dedup$unique_records),
      nrow(dedup$possible_duplicates)
    ),
    stringsAsFactors = FALSE
  )
  utils::write.csv(counts, file.path(output_dir, "dedup_summary.csv"), row.names = FALSE)

  invisible(dedup)
}

if (sys.nframe() == 0L) {
  cli <- parse_cli_args()
  res <- run_01_deduplicate(
    input_dir = if (!is.null(cli$input_dir)) cli$input_dir else file.path("example", "input"),
    output_dir = if (!is.null(cli$output_dir)) cli$output_dir else file.path("example", "output")
  )
  message(sprintf(
    "R/01 (Workflow Stage 03) done: %d unique records, %d exact duplicates removed, %d near-duplicate pair(s) flagged.",
    nrow(res$unique_records), nrow(res$exact_duplicates), nrow(res$possible_duplicates)
  ))
}
