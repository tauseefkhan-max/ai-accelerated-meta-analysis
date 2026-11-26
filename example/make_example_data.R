# ==============================================================================
# SYNTHETIC Example Data Generator
# Generates a complete, deterministic synthetic systematic review dataset
# (12 randomised controlled trials, clearly marked SYNTHETIC) for testing and
# demonstrating R/01 through R/06. Not real clinical data.
# Licence: MIT (see LICENSE)
# ==============================================================================

make_example_data <- function(input_dir = file.path("example", "input")) {
  dir.create(input_dir, recursive = TRUE, showWarnings = FALSE)
  set.seed(20261121L)

  # --- 1. Synthetic search exports (24 database + 2 register = 26 records) ---
  # 4 exact duplicates across databases -> 22 unique records after exact dedup.
  # 2 near-duplicate pairs (minor title punctuation/typo, missing DOI) flagged
  # for human review without auto-removal.
  medline_records <- list(
    list(id = "MED01", ti = "SYNTHETIC Trial 01 of Intervention X on Continuous Biomarker Y", au = "Adams, A", py = "2020", jo = "Journal of Synthetic Trials", do = "10.9999/syn.0001"),
    list(id = "MED02", ti = "SYNTHETIC Trial 02 of Intervention X in Outpatient Adults", au = "Baker, B", py = "2020", jo = "Journal of Synthetic Trials", do = "10.9999/syn.0002"),
    list(id = "MED03", ti = "SYNTHETIC Trial 03 of Intervention X in Inpatient Adults", au = "Clark, C", py = "2021", jo = "Journal of Synthetic Trials", do = "10.9999/syn.0003"),
    list(id = "MED04", ti = "SYNTHETIC Trial 04 Randomised Evaluation of Intervention X", au = "Davis, D", py = "2021", jo = "Synthetic Clinical Medicine", do = "10.9999/syn.0004"),
    list(id = "MED05", ti = "SYNTHETIC Trial 05 Double-Blind Study of Intervention X", au = "Evans, E", py = "2021", jo = "Synthetic Clinical Medicine", do = "10.9999/syn.0005"),
    list(id = "MED06", ti = "SYNTHETIC Trial 06 Controlled Assessment of Intervention X", au = "Foster, F", py = "2022", jo = "Journal of Synthetic Trials", do = "10.9999/syn.0006"),
    list(id = "MED07", ti = "SYNTHETIC Trial 07 Inpatient Randomised Study of Intervention X", au = "Grant, G", py = "2022", jo = "Synthetic Clinical Medicine", do = "10.9999/syn.0007"),
    list(id = "MED08", ti = "SYNTHETIC Trial 08 Standard-Error Reporting of Intervention X", au = "Hayes, H", py = "2022", jo = "Journal of Synthetic Trials", do = "10.9999/syn.0008"),
    list(id = "MED09", ti = "SYNTHETIC Trial 09 Confidence-Interval Study of Intervention X", au = "Irwin, I", py = "2023", jo = "Synthetic Clinical Medicine", do = "10.9999/syn.0009"),
    list(id = "MED10", ti = "SYNTHETIC Trial 10 P-Value Reported Trial of Intervention X", au = "Jones, J", py = "2023", jo = "Journal of Synthetic Trials", do = "10.9999/syn.0010"),
    list(id = "MED11", ti = "SYNTHETIC Trial 11 Three-Arm Dose Study of Intervention X", au = "Klein, K", py = "2024", jo = "Synthetic Clinical Medicine", do = "10.9999/syn.0011"),
    list(id = "MED12", ti = "SYNTHETIC Trial 12 Crossover Trial of Intervention X", au = "Lewis, L", py = "2024", jo = "Journal of Synthetic Trials", do = "10.9999/syn.0012"),
    list(id = "MED13", ti = "SYNTHETIC Animal Model Study of Intervention X", au = "Moore, M", py = "2020", jo = "Synthetic Preclinical Journal", do = "10.9999/syn.0013"),
    list(id = "MED14", ti = "SYNTHETIC Narrative Review of Biomarker Y Interventions", au = "Nolan, N", py = "2021", jo = "Synthetic Reviews", do = "10.9999/syn.0014")
  )

  embase_records <- list(
    # Exact DOI duplicates of MED01 and MED02
    list(id = "EMB01", ti = "SYNTHETIC Trial 01 of Intervention X on Continuous Biomarker Y", au = "Adams, A", py = "2020", jo = "Journal of Synthetic Trials", do = "10.9999/syn.0001"),
    list(id = "EMB02", ti = "SYNTHETIC Trial 02 of Intervention X in Outpatient Adults", au = "Baker, B", py = "2020", jo = "Journal of Synthetic Trials", do = "10.9999/syn.0002"),
    # Unique records
    list(id = "EMB03", ti = "SYNTHETIC Observational Cohort of Intervention X", au = "Owen, O", py = "2022", jo = "Synthetic Epidemiology", do = "10.9999/syn.0015"),
    list(id = "EMB04", ti = "SYNTHETIC Pilot Single-Arm Study of Intervention X", au = "Patel, P", py = "2023", jo = "Synthetic Clinical Medicine", do = "10.9999/syn.0016"),
    list(id = "EMB05", ti = "SYNTHETIC Paediatric Protocol for Intervention X", au = "Quinn, Q", py = "2023", jo = "Synthetic Protocols", do = "10.9999/syn.0017"),
    list(id = "EMB06", ti = "SYNTHETIC Conference Abstract Unretrievable Full Text", au = "Reed, R", py = "2024", jo = "Synthetic Abstracts", do = "10.9999/syn.0018")
  )

  central_records <- list(
    # Exact title+year+author duplicate (no DOI) of MED03 and exact DOI duplicate of MED04
    list(id = "CEN01", ti = "SYNTHETIC Trial 03 of Intervention X in Inpatient Adults", au = "Clark, C", py = "2021", jo = "Journal of Synthetic Trials", do = ""),
    list(id = "CEN02", ti = "SYNTHETIC Trial 04 Randomised Evaluation of Intervention X", au = "Davis, D", py = "2021", jo = "Synthetic Clinical Medicine", do = "10.9999/syn.0004"),
    # Unique excluded full-text candidates
    list(id = "CEN03", ti = "SYNTHETIC Trial of Intervention X vs Active Drug Comparator", au = "Shaw, S", py = "2022", jo = "Journal of Synthetic Trials", do = "10.9999/syn.0019"),
    # Near-duplicate of MED05 (no DOI, slight spelling variation -> flagged for human check, not auto-dropped)
    list(id = "CEN04", ti = "SYNTHETIC Trial 05 Double Blind Study of Interventon X", au = "Evans, E", py = "2021", jo = "Synthetic Clinical Medicine", do = "")
  )

  write_ris <- function(records, path) {
    lines <- character(0)
    for (rec in records) {
      lines <- c(
        lines,
        "TY  - JOUR",
        paste0("ID  - ", rec$id),
        paste0("TI  - ", rec$ti),
        paste0("AU  - ", rec$au),
        paste0("PY  - ", rec$py),
        paste0("JO  - ", rec$jo),
        if (nzchar(rec$do)) paste0("DO  - ", rec$do) else NULL,
        "N1  - SYNTHETIC RECORD FOR WORKFLOW TESTING",
        "ER  - ",
        ""
      )
    }
    writeLines(lines, path)
  }

  write_ris(medline_records, file.path(input_dir, "01_search_medline.ris"))
  write_ris(embase_records, file.path(input_dir, "02_search_embase.ris"))
  write_ris(central_records, file.path(input_dir, "03_search_central.ris"))

  # 2 register records (ClinicalTrials.gov & WHO ICTRP)
  register_df <- data.frame(
    record_id = c("REG01", "REG02"),
    source = c("ClinicalTrials.gov", "WHO_ICTRP"),
    source_type = c("register", "register"),
    title = c(
      "SYNTHETIC Registered Non-Randomised Open-Label Study of Intervention X",
      "SYNTHETIC Registered Trial of Intervention X With Uncontrolled Co-Intervention"
    ),
    first_author = c("Tate, T", "Upton, U"),
    year = c(2023L, 2024L),
    journal = c("ClinicalTrials.gov", "WHO ICTRP"),
    doi = c("", ""),
    note = c("SYNTHETIC RECORD", "SYNTHETIC RECORD"),
    stringsAsFactors = FALSE
  )
  utils::write.csv(register_df, file.path(input_dir, "search_registers.csv"), row.names = FALSE)

  # --- 2. Screening decisions tracing all 22 unique records ---
  # 6 excluded at title/abstract; 16 sought; 1 not retrieved; 15 full-text assessed;
  # 3 excluded at full text -> 12 included trials (SYN01..SYN12).
  screening_df <- data.frame(
    record_id = c(
      paste0("MED", sprintf("%02d", 1:14)),
      "EMB03", "EMB04", "EMB05", "EMB06",
      "CEN03", "CEN04",
      "REG01", "REG02"
    ),
    study_id = c(
      paste0("SYN", sprintf("%02d", 1:12)),
      rep(NA_character_, 10)
    ),
    title_abstract_decision = c(
      rep("include", 12),
      "exclude", "exclude",         # MED13 animal, MED14 review
      "exclude", "exclude", "exclude", # EMB03 cohort, EMB04 single-arm, EMB05 paediatric protocol
      "include",                    # EMB06 sought but not retrieved
      "include",                    # CEN03 excluded at full text (wrong comparator)
      "duplicate",                  # CEN04 human-confirmed near-duplicate of MED05
      "include", "include"          # REG01, REG02 excluded at full text
    ),
    full_text_retrieved = c(
      rep(TRUE, 12),
      rep(NA, 5),
      FALSE,                        # EMB06 not retrieved
      TRUE,
      NA,
      TRUE, TRUE
    ),
    full_text_decision = c(
      rep("include", 12),
      rep(NA_character_, 5),
      NA_character_,
      "exclude",
      NA_character_,
      "exclude", "exclude"
    ),
    in_meta_analysis = c(
      rep(TRUE, 12),
      rep(NA, 10)
    ),
    exclusion_reason = c(
      rep(NA_character_, 12),
      "Preclinical animal study", "Narrative review",
      "Observational cohort", "Single-arm study", "Paediatric protocol only",
      "Full text unavailable (conference abstract)",
      "Wrong comparator",
      "Confirmed near-duplicate of MED05",
      "Not randomised",
      "Wrong intervention (co-intervention not controlled)"
    ),
    data_status = "SYNTHETIC",
    stringsAsFactors = FALSE
  )
  utils::write.csv(screening_df, file.path(input_dir, "screening_decisions.csv"), row.names = FALSE)

  # --- 3. Extracted trial data (12 included trials; SYN11 has 2 experimental arms) ---
  # Demonstrates: parallel post-intervention & change scores, SE -> SD, 95% CI -> SD,
  # MD + P -> SD, multi-arm combination (6.5.2.10), crossover paired analysis (23.2.7).
  trials_df <- data.frame(
    study_id = c(
      "SYN01", "SYN02", "SYN03", "SYN04", "SYN05", "SYN06",
      "SYN07", "SYN08", "SYN09", "SYN10",
      "SYN11", "SYN11",
      "SYN12"
    ),
    study_label = c(
      "Adams 2020", "Baker 2020", "Clark 2021", "Davis 2021", "Evans 2021", "Foster 2022",
      "Grant 2022", "Hayes 2022", "Irwin 2023", "Jones 2023",
      "Klein 2024", "Klein 2024",
      "Lewis 2024"
    ),
    arm_id = c(
      "main", "main", "main", "main", "main", "main",
      "main", "main", "main", "main",
      "low_dose", "high_dose",
      "paired"
    ),
    design = c(
      rep("parallel", 10),
      "multi_arm", "multi_arm",
      "crossover"
    ),
    value_type = c(
      "change", "change", "final", "final", "change", "change",
      "final", "change", "final", "change",
      "change", "change",
      "change"
    ),
    reported_type = c(
      rep("mean_sd", 7),
      "mean_se",
      "mean_ci95",
      "md_p",
      "mean_sd", "mean_sd",
      "crossover_sddiff"
    ),
    subgroup_setting = c(
      "Outpatient", "Outpatient", "Inpatient", "Inpatient", "Outpatient", "Outpatient",
      "Inpatient", "Outpatient", "Inpatient", "Inpatient",
      "Outpatient", "Outpatient",
      "Inpatient"
    ),
    rob2_overall = c(
      "Low", "Low", "Some concerns", "High", "Low", "Some concerns",
      "Low", "Low", "High", "Some concerns",
      "Low", "Low",
      "Low"
    ),
    n_e = c(45, 60, 40, 35, 55, 50, 48, 42, 30, 38, 30, 30, 36),
    mean_e = c(-4.1, -2.5, 13.8, 16.9, -4.6, -1.6, 12.6, -3.3, 15.8, NA, -2.2, -3.6, -3.4),
    sd_e = c(3.6, 3.4, 4.2, 4.5, 3.5, 3.8, 3.9, NA, NA, NA, 3.5, 3.7, 3.8),
    se_e = c(rep(NA, 7), 0.54, rep(NA, 5)),
    ci_low_e = c(rep(NA, 8), 14.3, rep(NA, 4)),
    ci_high_e = c(rep(NA, 8), 17.3, rep(NA, 4)),
    n_c = c(44, 58, 39, 36, 54, 49, 47, 41, 30, 37, 32, 32, 36),
    mean_c = c(-0.7, -0.6, 16.5, 17.1, -0.8, -0.5, 16.8, -0.6, 16.4, NA, -0.5, -0.5, -0.4),
    sd_c = c(3.7, 3.5, 4.1, 4.4, 3.6, 3.7, 4.0, NA, NA, NA, 3.6, 3.6, 3.9),
    se_c = c(rep(NA, 7), 0.56, rep(NA, 5)),
    ci_low_c = c(rep(NA, 8), 14.9, rep(NA, 4)),
    ci_high_c = c(rep(NA, 8), 17.9, rep(NA, 4)),
    md_reported = c(rep(NA, 9), -2.4, NA, NA, -3.0),
    p_value_reported = c(rep(NA, 9), 0.008, NA, NA, NA),
    sd_diff_crossover = rep(NA_real_, 13),
    r_within_protocol = c(rep(NA_real_, 12), 0.56),
    data_imputed = c(rep(FALSE, 12), TRUE),
    source_page_table = paste0("SYNTHETIC Table 2, p.", c(4, 5, 3, 6, 4, 5, 3, 4, 5, 4, 6, 6, 5)),
    data_status = "SYNTHETIC",
    stringsAsFactors = FALSE
  )
  utils::write.csv(trials_df, file.path(input_dir, "extraction_trials.csv"), row.names = FALSE)

  # --- 4. RoB 2 domain ratings (standard format for robvis) ---
  rob2_df <- data.frame(
    Study = c(
      "Adams 2020", "Baker 2020", "Clark 2021", "Davis 2021", "Evans 2021", "Foster 2022",
      "Grant 2022", "Hayes 2022", "Irwin 2023", "Jones 2023", "Klein 2024", "Lewis 2024"
    ),
    D1 = c("Low", "Low", "Some concerns", "High", "Low", "Low", "Low", "Low", "Some concerns", "Some concerns", "Low", "Low"),
    D2 = c("Low", "Low", "Low", "Some concerns", "Low", "Some concerns", "Low", "Low", "High", "Low", "Low", "Low"),
    D3 = c("Low", "Low", "Low", "Low", "Low", "Low", "Low", "Low", "Some concerns", "Low", "Low", "Low"),
    D4 = c("Low", "Low", "Low", "Some concerns", "Low", "Low", "Low", "Low", "Low", "Low", "Low", "Low"),
    D5 = c("Low", "Low", "Some concerns", "Low", "Low", "Low", "Low", "Low", "Low", "Some concerns", "Low", "Low"),
    Overall = c("Low", "Low", "Some concerns", "High", "Low", "Some concerns", "Low", "Low", "High", "Some concerns", "Low", "Low"),
    data_status = "SYNTHETIC",
    stringsAsFactors = FALSE
  )
  utils::write.csv(rob2_df, file.path(input_dir, "rob2_ratings.csv"), row.names = FALSE)

  # --- 5. Human-completed GRADE ratings input (Core GRADE 2025 + Handbook Ch. 14-15) ---
  grade_df <- data.frame(
    outcome = "Continuous Biomarker Y (units; lower is better)",
    effect_measure = "MD",
    direction_benefit = "decrease",
    threshold_type = "MID",
    mid_threshold = -2.0,
    mid_source = "SYNTHETIC protocol threshold (illustrative only)",
    risk_of_bias = 0L,
    inconsistency = 0L,
    indirectness = 0L,
    imprecision = -1L,
    publication_bias = 0L,
    upgrade_total = 0L,
    footnotes = "a. Rated down one level for imprecision: 95% CI crosses the prespecified MID of -2.0 units (Core GRADE 2). Sensitivity analysis excluding high-RoB trials was consistent with primary estimate.",
    data_status = "SYNTHETIC",
    stringsAsFactors = FALSE
  )
  utils::write.csv(grade_df, file.path(input_dir, "grade_ratings.csv"), row.names = FALSE)

  invisible(input_dir)
}

if (sys.nframe() == 0L) {
  out <- make_example_data()
  message("SYNTHETIC example inputs generated in: ", out)
}
