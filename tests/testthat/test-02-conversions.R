test_that("R/02 reproduces Cochrane Handbook 6.5.2.2 worked examples (SD from SE and group CI)", {
  # 6.5.2.2: SD = SE * sqrt(N)
  expect_equal(sd_from_se(1.2, 25), 6.0, tolerance = 1e-12)

  # 6.5.2.2 worked example: Experimental N=25, Mean=32.1, 95% CI (30.0, 34.2) -> SD = 5.09
  sd_exp <- sd_from_group_ci(lower = 30.0, upper = 34.2, n = 25, level = 0.95, mean = 32.1)
  expect_equal(round(sd_exp, 2), 5.09)
  expect_equal(sd_exp, sqrt(25) * (34.2 - 30.0) / (2 * qt(0.975, df = 24)), tolerance = 1e-12)

  # 6.5.2.2 worked example: Comparator N=22, Mean=28.3, 95% CI (26.5, 30.1) -> SD = 4.06
  sd_cmp <- sd_from_group_ci(lower = 26.5, upper = 30.1, n = 22, level = 0.95, mean = 28.3)
  expect_equal(round(sd_cmp, 2), 4.06)
})

test_that("R/02 reproduces Cochrane Handbook 6.5.2.3 worked example (SD from MD and exact P)", {
  # 6.5.2.3 worked example: N_E=25, N_C=22, MD=3.8, P=0.008 -> df=45, t=2.78, SE=1.37
  dp <- sd_from_diff_p(md = 3.8, p_value = 0.008, n_e = 25, n_c = 22)
  expect_equal(dp$df, 45)
  expect_equal(round(dp$t_stat, 2), 2.78)
  expect_equal(round(dp$se_md, 2), 1.37)
  # Handbook 6.5.2.3: md_ci95 wired cleanly into prepare_effect_sizes()
  md_ci_row <- data.frame(
    study_id = "CI01", study_label = "Test 2025", arm_id = "main", design = "parallel",
    value_type = "change", reported_type = "md_ci95", subgroup_setting = "Outpatient",
    rob2_overall = "Low", n_e = 30, mean_e = NA_real_, sd_e = NA_real_, se_e = NA_real_,
    ci_low_e = NA_real_, ci_high_e = NA_real_, n_c = 30, mean_c = NA_real_, sd_c = NA_real_,
    se_c = NA_real_, ci_low_c = NA_real_, ci_high_c = NA_real_, md_reported = -2.5,
    p_value_reported = NA_real_, md_ci_low = -4.0, md_ci_high = -1.0,
    sd_diff_crossover = NA_real_, r_within_protocol = NA_real_, data_imputed = FALSE,
    source_page_table = "Table 2", data_status = "REAL", stringsAsFactors = FALSE
  )
  es_ci <- prepare_effect_sizes(md_ci_row, effect_measure = "MD")
  expected_dci <- sd_from_diff_ci(-4.0, -1.0, 30, 30, level = 0.95)
  expect_equal(es_ci$effect, -2.5, tolerance = 1e-12)
  expect_equal(es_ci$se, expected_dci$se_md, tolerance = 1e-12)
  expect_equal(es_ci$conversion_applied, "sd_from_diff_ci_6.5.2.3")
})

test_that("R/02 reproduces Cochrane Handbook 6.5.2.10 Table 6.5.a (combining arms)", {
  set.seed(42)
  x1 <- rnorm(20, mean = 10, sd = 3)
  x2 <- rnorm(30, mean = 14, sd = 4)
  x3 <- rnorm(25, mean = 12, sd = 2.5)

  c12 <- combine_two_groups(length(x1), mean(x1), sd(x1), length(x2), mean(x2), sd(x2))
  expect_equal(c12$n, length(c(x1, x2)))
  expect_equal(c12$mean, mean(c(x1, x2)), tolerance = 1e-12)
  expect_equal(c12$sd, sd(c(x1, x2)), tolerance = 1e-12)

  c123 <- combine_arms(
    n = c(length(x1), length(x2), length(x3)),
    mean = c(mean(x1), mean(x2), mean(x3)),
    sd = c(sd(x1), sd(x2), sd(x3))
  )
  expect_equal(c123$n, length(c(x1, x2, x3)))
  expect_equal(c123$mean, mean(c(x1, x2, x3)), tolerance = 1e-12)
  expect_equal(c123$sd, sd(c(x1, x2, x3)), tolerance = 1e-12)
})

test_that("R/02 reproduces Cochrane Handbook 23.2.7 paired crossover SE and correlation round-trip", {
  # Direct paired SD_diff
  cx1 <- crossover_paired_md(n = 36, mean_e = -3.0, mean_c = -0.5, sd_diff = 3.6)
  expect_equal(cx1$md, -2.5, tolerance = 1e-12)
  expect_equal(cx1$se, 3.6 / sqrt(36), tolerance = 1e-12)

  # Estimate r from (sd_e, sd_c, sd_diff) per 23.2.7.3 and round-trip via imputed r
  r_est <- estimate_within_correlation(sd_a = 3.8, sd_b = 3.9, sd_diff = 3.6)
  cx2 <- crossover_paired_md(n = 36, mean_e = -3.0, mean_c = -0.5, sd_e = 3.8, sd_c = 3.9, r_within = r_est)
  expect_equal(cx2$se, cx1$se, tolerance = 1e-12)

  # Missing r_within must stop rather than silently default
  expect_error(
    crossover_paired_md(n = 36, mean_e = -3.0, mean_c = -0.5, sd_e = 3.8, sd_c = 3.9),
    "r_within"
  )
})

test_that("Implied-SD screen flags swapped SE without mutating values; SMD blocks mixed change/final", {
  tmp_in <- tempfile("in02_")
  tmp_out <- tempfile("out02_")
  make_example_data(tmp_in)

  es <- run_02_effect_sizes(input_dir = tmp_in, output_dir = tmp_out)
  expect_equal(nrow(es), 12L)
  expect_true(all(es$sd_screen_flag == "ok"))

  # Plant an SE-swapped-for-SD error on row 1 (SD = 0.6 instead of 3.6)
  trials <- utils::read.csv(file.path(tmp_in, "extraction_trials.csv"), stringsAsFactors = FALSE)
  trials_bad <- trials
  trials_bad$sd_e[1L] <- 0.55
  trials_bad$sd_c[1L] <- 0.55
  es_bad <- prepare_effect_sizes(trials_bad, effect_measure = "MD")
  expect_equal(es_bad$sd_screen_flag[1L], "flag_low_sd_possible_se_swap")
  # Must NEVER alter the extracted value silently
  expect_equal(es_bad$sd_e[1L], 0.55, tolerance = 1e-12)

  # Handbook 10.5.2: SMD must refuse mixed change and final values
  expect_error(
    prepare_effect_sizes(trials, effect_measure = "SMD"),
    "10\\.5\\.2"
  )

  # Cluster trial must stop with Handbook 23.1 pointer
  trials_cl <- trials
  trials_cl$design[1L] <- "cluster"
  expect_error(prepare_effect_sizes(trials_cl, effect_measure = "MD"), "23\\.1")
})
