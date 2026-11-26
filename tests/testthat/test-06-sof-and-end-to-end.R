test_that("Stage 06 builds SoF table with Table 15.6.b wording and end-to-end pipeline reproduces cleanly", {
  tmp_in <- tempfile("in06_")
  tmp_out1 <- tempfile("out06_a_")
  tmp_out2 <- tempfile("out06_b_")

  run_all(input_dir = tmp_in, output_dir = tmp_out1, generate_example = TRUE)
  run_all(input_dir = tmp_in, output_dir = tmp_out2, generate_example = TRUE)

  sof1 <- utils::read.csv(file.path(tmp_out1, "sof_table.csv"), stringsAsFactors = FALSE)
  sof2 <- utils::read.csv(file.path(tmp_out2, "sof_table.csv"), stringsAsFactors = FALSE)

  expect_equal(sof1$certainty_grade, "Moderate")
  expect_match(sof1$plain_language_statement, "probably reduces")
  expect_true(file.exists(file.path(tmp_out1, "sof_table.md")))
  expect_match(readLines(file.path(tmp_out1, "sof_table.md"))[1L], "SYNTHETIC")

  # Reproducibility: CSV and Markdown outputs regenerate identically
  expect_equal(sof1, sof2)
  expect_identical(
    readLines(file.path(tmp_out1, "sof_table.md")),
    readLines(file.path(tmp_out2, "sof_table.md"))
  )

  m1 <- utils::read.csv(file.path(tmp_out1, "meta_summary.csv"), stringsAsFactors = FALSE)
  m2 <- utils::read.csv(file.path(tmp_out2, "meta_summary.csv"), stringsAsFactors = FALSE)
  expect_equal(m1$estimate, m2$estimate, tolerance = 1e-12)
  expect_equal(m1$tau2, m2$tau2, tolerance = 1e-12)

  # Non-synthetic review mode: never overwrites user inputs and omits SYNTHETIC labels
  tmp_real_in <- tempfile("real_in_")
  tmp_real_out <- tempfile("real_out_")
  make_example_data(tmp_real_in)
  for (csv_name in c("extraction_trials.csv", "grade_ratings.csv", "rob2_ratings.csv", "screening_decisions.csv")) {
    p <- file.path(tmp_real_in, csv_name)
    df <- utils::read.csv(p, stringsAsFactors = FALSE)
    df$data_status <- "REAL"
    if ("mid_source" %in% names(df)) df$mid_source <- "Clinical Guideline 2024"
    utils::write.csv(df, p, row.names = FALSE)
  }
  run_all(input_dir = tmp_real_in, output_dir = tmp_real_out, outcome_label = "Systolic BP (mmHg)")
  sof_real_md <- readLines(file.path(tmp_real_out, "sof_table.md"))
  expect_equal(sof_real_md[1L], "# Summary of Findings")
  expect_false(any(grepl("SYNTHETIC", sof_real_md)))
  # Verify inputs were NOT overwritten back to SYNTHETIC
  tr_after <- utils::read.csv(file.path(tmp_real_in, "extraction_trials.csv"), stringsAsFactors = FALSE)
  expect_true(all(tr_after$data_status == "REAL"))

  # Symmetric MID harm wording, null threshold, and GRADE domain range checks
  harm_msg <- informative_statement("High", estimate = 5.0, mid_threshold = -2.0, direction_benefit = "decrease")
  expect_match(harm_msg, "increases this outcome \\(important harm\\)")
  ben_inc <- informative_statement("Moderate", estimate = 3.0, mid_threshold = 2.0, direction_benefit = "increase")
  expect_match(ben_inc, "probably increases this outcome \\(important benefit\\)")
  null_msg <- informative_statement("High", estimate = -0.5, mid_threshold = 0, direction_benefit = "decrease", threshold_type = "null")
  expect_equal(null_msg, "The intervention reduces this outcome.")

  bad_grade <- utils::read.csv(file.path(tmp_real_in, "grade_ratings.csv"), stringsAsFactors = FALSE)
  bad_grade$imprecision <- 1L # positive number must fail instead of silently upgrading
  expect_error(build_sof_table(bad_grade, m1[1L, , drop = FALSE], 1006L), "must be an integer in")
  # -3 imprecision (GRADE Guidance 34) must be accepted
  ok_g3 <- utils::read.csv(file.path(tmp_real_in, "grade_ratings.csv"), stringsAsFactors = FALSE)
  ok_g3$imprecision <- -3L
  sof_vl <- build_sof_table(ok_g3, m1[1L, , drop = FALSE], 1006L)
  expect_equal(sof_vl$certainty_grade, "Very low")
})
