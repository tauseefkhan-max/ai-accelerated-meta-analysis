test_that("Stage 05 reconciles PRISMA counts & study IDs, and stops on planted missing study or reused arm", {
  tmp_in <- tempfile("in05_")
  tmp_out <- tempfile("out05_")
  make_example_data(tmp_in)
  run_01_deduplicate(tmp_in, tmp_out)
  run_02_effect_sizes(tmp_in, tmp_out)

  cnt <- run_05_prisma_flow(tmp_in, tmp_out)
  expect_equal(cnt$count[cnt$stage == "Studies included in review and meta-analysis"], 12L)
  expect_true(file.exists(file.path(tmp_out, "prisma_flow.png")))
  expect_true(file.exists(file.path(tmp_out, "prisma_flow.pdf")))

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
