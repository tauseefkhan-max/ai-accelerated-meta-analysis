test_that("Stage 06 builds SoF table with Table 15.6.b wording and end-to-end pipeline reproduces cleanly", {
  tmp_in <- tempfile("in06_")
  tmp_out1 <- tempfile("out06_a_")
  tmp_out2 <- tempfile("out06_b_")

  run_all(input_dir = tmp_in, output_dir = tmp_out1)
  run_all(input_dir = tmp_in, output_dir = tmp_out2)

  sof1 <- utils::read.csv(file.path(tmp_out1, "sof_table.csv"), stringsAsFactors = FALSE)
  sof2 <- utils::read.csv(file.path(tmp_out2, "sof_table.csv"), stringsAsFactors = FALSE)

  expect_equal(sof1$certainty_grade, "Moderate")
  expect_match(sof1$plain_language_statement, "probably reduces")
  expect_true(file.exists(file.path(tmp_out1, "sof_table.md")))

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
})
