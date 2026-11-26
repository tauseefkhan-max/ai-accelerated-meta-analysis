test_that("Stage 04 runs subgroup test and respects Handbook 13.3.4.4 funnel/Egger rules", {
  tmp_in <- tempfile("in04_")
  tmp_out <- tempfile("out04_")
  make_example_data(tmp_in)
  run_02_effect_sizes(tmp_in, tmp_out)
  res03 <- run_03_meta_analysis(tmp_out)
  res04 <- run_04_subgroups_and_small_study(tmp_out, effect_measure = "MD")

  # Subgroup summary has 2 levels and valid interaction P value
  expect_equal(nrow(res04$subgroup$summary), 2L)
  expect_true(is.finite(res04$subgroup$summary$p_interaction[1L]))
  expect_true(file.exists(file.path(tmp_out, "forest_subgroup.png")))
  expect_true(file.exists(file.path(tmp_out, "funnel_plot.png")))

  # MD with k=12 >= 10 runs Egger
  expect_true(res04$small_study$funnel_plotted)
  expect_true(res04$small_study$asymmetry_test_run)
  expect_equal(res04$small_study$test_name, "Egger")

  # SMD and RR with k=12 >= 10 must be plot-only (NO Egger test; Handbook 13.3.4.4)
  ss_smd <- run_small_study_check(res03$model, effect_measure = "SMD")
  expect_true(ss_smd$run_funnel)
  expect_false(ss_smd$run_test)
  expect_equal(ss_smd$test_name, "plot_only")

  ss_rr <- run_small_study_check(res03$model, effect_measure = "RR")
  expect_true(ss_rr$run_funnel)
  expect_false(ss_rr$run_test)

  # k < 10 must run neither funnel plot nor asymmetry test
  es_small <- utils::read.csv(file.path(tmp_out, "effect_sizes.csv"), stringsAsFactors = FALSE)[1:6, ]
  m_small <- fit_meta_primary(es_small, sm = "MD")
  ss_small <- run_small_study_check(m_small, effect_measure = "MD")
  expect_false(ss_small$run_funnel)
  expect_false(ss_small$run_test)

  # Equal-SE MD studies skip unidentified Egger regression cleanly
  es_eq <- utils::read.csv(file.path(tmp_out, "effect_sizes.csv"), stringsAsFactors = FALSE)
  es_eq$se <- 0.5
  m_eq <- fit_meta_primary(es_eq, sm = "MD")
  ss_eq <- run_small_study_check(m_eq, effect_measure = "MD")
  expect_true(ss_eq$run_funnel)
  expect_false(ss_eq$run_test)
  expect_equal(ss_eq$test_name, "skipped_equal_se")

  # Real SMD fit propagates automatically without --sm and plots sample-size funnel without Egger
  tmp_smd_in <- tempfile("in04_smd_")
  tmp_smd_out <- tempfile("out04_smd_")
  make_example_data(tmp_smd_in)
  tr_smd <- utils::read.csv(file.path(tmp_smd_in, "extraction_trials.csv"), stringsAsFactors = FALSE)
  tr_smd <- tr_smd[tr_smd$design != "crossover", , drop = FALSE]
  tr_smd$value_type <- "change"
  tr_smd$data_status <- "REAL"
  tr_smd$my_custom_sg <- ifelse(seq_len(nrow(tr_smd)) <= 6L, "GroupA", "GroupB")
  utils::write.csv(tr_smd, file.path(tmp_smd_in, "extraction_trials.csv"), row.names = FALSE)
  run_02_effect_sizes(tmp_smd_in, tmp_smd_out, effect_measure = "SMD")
  res03_smd <- run_03_meta_analysis(tmp_smd_out) # derives SMD automatically
  expect_equal(res03_smd$model$sm, "SMD")
  # Opt-in subgrouping: omitted subgroup_col skips subgrouping cleanly on real data
  res04_nosg <- run_04_subgroups_and_small_study(tmp_smd_out)
  expect_null(res04_nosg$subgroup)
  expect_equal(res04_nosg$small_study$test_name, "plot_only")
  expect_true(file.exists(file.path(tmp_smd_out, "funnel_plot.png")))
  # Custom subgroup column preserved through R/02 into R/04
  res04_sg <- run_04_subgroups_and_small_study(tmp_smd_out, subgroup_col = "my_custom_sg")
  expect_equal(nrow(res04_sg$subgroup$summary), 2L)
})
