test_that("Stage 01 removes exact duplicates only and flags near-duplicates without dropping", {
  tmp_in <- tempfile("in01_")
  tmp_out <- tempfile("out01_")
  make_example_data(tmp_in)

  res <- run_01_deduplicate(input_dir = tmp_in, output_dir = tmp_out)

  expect_equal(nrow(res$unique_records), 22L)
  expect_equal(nrow(res$exact_duplicates), 4L)
  expect_equal(nrow(res$possible_duplicates), 1L)
  expect_true("CEN04" %in% res$unique_records$record_id)
  expect_true(file.exists(file.path(tmp_out, "records_for_screening.csv")))

  # Never auto-merge two records with distinct DOIs even if titles match
  two_dois <- data.frame(
    record_id = c("R1", "R2"),
    source = c("db1", "db2"),
    source_type = c("database", "database"),
    title = c("Identical Trial Title", "Identical Trial Title"),
    first_author = c("Smith, A", "Smith, A"),
    year = c(2024L, 2024L),
    doi = c("10.1000/aaa", "10.1000/bbb"),
    stringsAsFactors = FALSE
  )
  d2 <- deduplicate_records(two_dois)
  expect_equal(nrow(d2$unique_records), 2L)
  expect_equal(nrow(d2$exact_duplicates), 0L)
})
