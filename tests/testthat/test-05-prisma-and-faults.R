test_that("Stage 05 reconciles PRISMA counts & study IDs, and stops on planted missing study or reused arm", {
  tmp_in <- tempfile("in05_")
  tmp_out <- tempfile("out05_")
  make_example_data(tmp_in)
  run_01_deduplicate(tmp_in, tmp_out)
  run_02_effect_sizes(tmp_in, tmp_out)

  cnt <- run_05_prisma_flow(tmp_in, tmp_out)
  expect_equal(cnt$count[cnt$stage == "Studies included in review"], 12L)
  expect_equal(cnt$count[cnt$stage == "Studies included in meta-analysis"], 12L)
  expect_equal(cnt$count[cnt$stage == "Duplicate records removed before screening"], 5L)
  expect_true(file.exists(file.path(tmp_out, "prisma_flow.png")))
  expect_true(file.exists(file.path(tmp_out, "prisma_flow.pdf")))

  # Multiple reports of 1 study + MECIR C8 included-not-pooled trial reconcile cleanly
  raw_df <- utils::read.csv(file.path(tmp_out, "all_records_raw.csv"), stringsAsFactors = FALSE)
  uniq_df <- utils::read.csv(file.path(tmp_out, "records_for_screening.csv"), stringsAsFactors = FALSE)
  dups_df <- utils::read.csv(file.path(tmp_out, "exact_duplicates_removed.csv"), stringsAsFactors = FALSE)
  scr_df <- utils::read.csv(file.path(tmp_in, "screening_decisions.csv"), stringsAsFactors = FALSE)
  es_df <- utils::read.csv(file.path(tmp_out, "effect_sizes.csv"), stringsAsFactors = FALSE)
  # Make REG01 a companion report of SYN01, and REG02 an eligible study included in review but not pooled
  scr2 <- scr_df
  scr2$full_text_decision[scr2$record_id == "REG01"] <- "include"
  scr2$study_id[scr2$record_id == "REG01"] <- "SYN01"
  scr2$in_meta_analysis[scr2$record_id == "REG01"] <- TRUE
  scr2$exclusion_reason[scr2$record_id == "REG01"] <- NA_character_
  scr2$full_text_decision[scr2$record_id == "REG02"] <- "include"
  scr2$study_id[scr2$record_id == "REG02"] <- "SYN13_QUAL"
  scr2$in_meta_analysis[scr2$record_id == "REG02"] <- FALSE
  scr2$exclusion_reason[scr2$record_id == "REG02"] <- NA_character_
  cnt2 <- reconcile_prisma_counts(raw_df, uniq_df, dups_df, scr2, es_df)
  expect_equal(cnt2$count[cnt2$stage == "Studies included in review"], 13L)
  expect_equal(cnt2$count[cnt2$stage == "Reports of included studies"], 14L)
  expect_equal(cnt2$count[cnt2$stage == "Studies included in meta-analysis"], 12L)

  # Planted fault 1: missing study (drop SYN12 from effect_sizes.csv) -> MUST STOP
  es_path <- file.path(tmp_out, "effect_sizes.csv")
  es_full <- utils::read.csv(es_path, stringsAsFactors = FALSE)
  es_missing <- es_full[es_full$study_id != "SYN12", , drop = FALSE]
  utils::write.csv(es_missing, es_path, row.names = FALSE)
  expect_error(run_05_prisma_flow(tmp_in, tmp_out), "SYN12")

  # Planted fault 2: reused arm / duplicate study_id in extraction -> MUST STOP
  trials <- utils::read.csv(file.path(tmp_in, "extraction_trials.csv"), stringsAsFactors = FALSE)
  trials_reused <- rbind(trials, trials[1L, , drop = FALSE])
  expect_error(prepare_effect_sizes(trials_reused, effect_measure = "MD"), "Reused arm|duplicate")

  # Planted fault 3: duplicate study_id reaching fit_meta_primary directly -> MUST STOP
  es_reused <- rbind(es_full, es_full[1L, , drop = FALSE])
  expect_error(fit_meta_primary(es_reused, sm = "MD"), "duplicate study_id")
})
