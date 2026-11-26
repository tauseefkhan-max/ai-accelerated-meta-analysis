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

  # Real-world RIS fallback: AN tag when ID missing, deterministic auto-ID when both missing, AB/N2 abstract captured
  ris_tmp <- tempfile(fileext = ".ris")
  writeLines(c(
    "TY  - JOUR",
    "AN  - PMID123456",
    "TI  - Trial With Accession Only",
    "AU  - Patel, R",
    "PY  - 2025",
    "AB  - Randomised controlled trial measuring biomarker Y.",
    "ER  - ",
    "TY  - JOUR",
    "TI  - Trial With No ID Or Accession",
    "AU  - Gomez, L",
    "PY  - 2025",
    "N2  - Secondary abstract field text.",
    "ER  - "
  ), ris_tmp)
  parsed <- parse_ris_file(ris_tmp, source_name = "ovid_medline")
  expect_equal(parsed$record_id, c("PMID123456", "ovid_medline_0002"))
  expect_match(parsed$abstract[1L], "biomarker Y")
  expect_match(parsed$abstract[2L], "Secondary abstract")

  # Screening sheet carries PRISMA R/05 handoff columns directly
  scr <- utils::read.csv(file.path(tmp_out, "records_for_screening.csv"), stringsAsFactors = FALSE)
  expect_true(all(c("record_id", "abstract", "study_id", "title_abstract_decision",
                    "full_text_retrieved", "full_text_decision", "in_meta_analysis",
                    "exclusion_reason") %in% names(scr)))

  # Deduplication edge guards: never merge blank keys, never merge distinct DOIs through a DOI-free bridge,
  # and flag d == 0 identical titles with differing author formatting
  edge_df <- data.frame(
    record_id = c("B1", "B2", "BR1", "BR2", "BR3", "AU1", "AU2"),
    source = rep("db", 7),
    source_type = rep("database", 7),
    title = c("", "", "Shared Title Trial", "Shared Title Trial", "Shared Title Trial",
              "Identical Title Different Author Format", "Identical Title Different Author Format"),
    first_author = c("", "", "Lee, K", "Lee, K", "Lee, K", "Smith, John", "Smith J"),
    year = c(NA_integer_, NA_integer_, 2024L, 2024L, 2024L, 2025L, 2025L),
    doi = c("", "", "", "10.1000/x1", "10.1000/x2", "", ""),
    stringsAsFactors = FALSE
  )
  de <- deduplicate_records(edge_df)
  expect_true(all(c("B1", "B2") %in% de$unique_records$record_id))
  expect_true(all(c("BR1", "BR3") %in% de$unique_records$record_id))
  expect_true("BR2" %in% de$exact_duplicates$record_id)
  expect_true(any(de$possible_duplicates$record_id_1 == "AU1" & de$possible_duplicates$record_id_2 == "AU2" &
                    de$possible_duplicates$edit_distance == 0L))

  # UTF-8 BOM + wrapped multiline abstract continuation
  bom_ris <- tempfile(fileext = ".ris")
  writeLines(c(
    "\ufeffTY  - JOUR",
    "AN  - AN999",
    "TI  - Wrapped Title Line One",
    "Line Two Continuation",
    "AB  - Abstract line one",
    "and continuation line two.",
    "ER  - "
  ), bom_ris)
  pb <- parse_ris_file(bom_ris, source_name = "bom_src")
  expect_equal(nrow(pb), 1L)
  expect_equal(pb$record_id, "AN999")
  expect_match(pb$title, "Line Two Continuation")
  expect_match(pb$abstract, "continuation line two")
})
