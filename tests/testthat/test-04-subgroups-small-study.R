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
})
