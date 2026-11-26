# Stage 04 — Data Extraction and Source Traceability

Every number entering a meta-analysis must trace directly back to an exact table, figure, or sentence in the trial report. AI accelerates first-pass dual extraction; humans verify 100% of primary numerical inputs before any calculation runs.

---

## 1. What Cochrane Requires

- **Duplicate extraction (Handbook 5.5.2; MECIR C45–C46):** Outcome data extraction by **at least two people working independently** is mandatory (C46); duplicate extraction of study characteristics is highly desirable (C45).
- **No unverified automation (Handbook 5.5.9):** No automated extraction tool is recommended to replace human verification; errors in numerical extraction directly bias pooled effects.
- **Continuous outcome fields (Handbook 6.5.2):** Extract per-arm sample size ($N$), mean, and dispersion exactly as reported (SD, SE, 95% CI, $t$/$P$, or median/IQR), plus outcome scale and measurement type (post-intervention, change from baseline, or ANCOVA adjusted; 6.5.2.1, 10.5.2).
- **Design provenance (Handbook 6.2, Ch. 23):** Record trial design (`parallel`, `multi_arm`, `crossover`, `cluster`), arm definitions, and exact baseline/follow-up sample sizes to prevent unit-of-analysis errors and SE/SD swaps.

---

## 2. What the AI May Do (Intentional Deviation Explained)

- **Intentional deviation from MECIR C46 (dual-LLM first pass + 100% human numerical verification):**
  1. Two distinct LLM families extract all fields independently from each trial PDF (and supplement/registry record) into `templates/extraction_form.csv`, attaching a **verbatim quote and exact page/table locator** for every cell.
  2. A **third distinct LLM** compares Extractor 1 vs. Extractor 2 field-by-field against the PDF text, compiles a structured discrepancy log, and flags missing values, SE-vs-SD ambiguity, or unit mismatches (Vivekanantha 2026).
  3. **Human ownership:** A human reviewer resolves every discrepancy and **verifies 100% of primary numerical outcome cells** ($N$, mean, dispersion, design, value type) directly against the trial PDF before Stage 06.
- **Strictly prohibited:** Never ask an LLM to calculate SDs from SE/CI/P, combine arms, impute missing values, or fill blanks from memory. All arithmetic belongs exclusively in `R/02_effect_sizes.R`.

---

## 3. Prompts

### 3A. Verbatim Dual Extraction (Models 1 & 2 Independently per Trial PDF)

```text
Role: Systematic review data extractor (Cochrane Handbook 5.5, 6.5.2).
Input: [Attach full PDF / text of one included trial] + [Target outcome name, units, timepoint, and schema columns from templates/extraction_form.csv]

Strict rules:
1. Extract values EXACTLY as printed in the paper (do NOT convert SE to SD, do NOT convert units, do NOT combine arms, do NOT compute mean differences unless printed).
2. Set `reported_type` using ONLY the exact tokens accepted by `R/02_effect_sizes.R`: `"mean_sd"`, `"mean_se"`, `"mean_ci95"`, `"md_p"`, `"md_ci95"`, `"ancova"`, `"generic_iv"`, `"crossover_sddiff"` (or `"median_iqr"` / `"AMBIGUOUS_SD_OR_SE"` to flag for human handling). Never guess whether "+/-" means SD or SE — quote the table footnote verbatim.
3. For every numerical field, provide source_page_table (e.g., "Table 2, p.4") and a verbatim quote of the source row/sentence.
4. If a field is absent from the paper, write "NOT REPORTED". Never estimate or infer.
5. Flag if the trial is multi-arm, crossover, or cluster-randomised.

Output: CSV row(s) matching templates/extraction_form.csv + a verbatim evidence table.
```

### 3B. Discrepancy Reconciliation Arbiter (Model 3)

```text
Role: Extraction reconciliation arbiter.
Inputs: (1) Trial PDF text; (2) Model 1 extraction; (3) Model 2 extraction.

Task:
1. Compare Model 1 and Model 2 cell by cell.
2. For every mismatch—and for any cell marked AMBIGUOUS or lacking a verbatim quote—check the exact source sentence/table in the PDF.
3. Reject any value that does not appear verbatim in the PDF. Flag all unit-of-analysis hazards (crossover coded as parallel, shared control arm, baseline vs. completer N mismatch).

Output: | Study | Field | Model 1 | Model 2 | PDF Verbatim Quote & Page | Status (Match / Discrepancy / Unsupported_Hallucination) | Action for Human |.
```

---

## 4. Human Gate (Mandatory Before Stage 05 / Stage 06)

1. **Discrepancy resolution:** Resolve every flagged row from Model 3 directly against the original PDF (especially tables rendered as images or complex footnotes).
2. **100% numerical verification:** Visually check every $N$, mean, dispersion value, dispersion label (`SD` vs. `SE`), unit, and sign (e.g., negative = reduction) in `extraction_trials.csv` against the PDF.
3. **Zero-calculation check:** Confirm no cell was hand-converted or LLM-converted in place; raw reported statistics sit in their native columns so `R/02_effect_sizes.R` logs every conversion reproducibly.
4. **Log metrics:** Record extraction agreement rate, discrepancy count, and human corrections in `templates/ai_use_and_decisions_log.md`.

---

## 5. Output Needed for Stage 05 and Stage 06

- Human-verified `extraction_trials.csv` (matching `templates/extraction_form.csv`) with strict allowed values: `design` in `parallel | multi_arm | crossover | cluster`; `value_type` in `change | final | ancova`; `reported_type` in `mean_sd | mean_se | mean_ci95 | md_p | md_ci95 | ancova | generic_iv | crossover_sddiff` (`ancova`/`generic_iv` take `md_reported` + `se_md` directly for MD; Handbook 6.5.2.5 median/IQR conversions are prepared externally and logged); `rob2_overall` in `Low | Some concerns | High`; `data_imputed` in `TRUE | FALSE`; complete `source_page_table` and `human_verified_by` entries.
- Companion trial protocols / ClinicalTrials.gov records linked by `study_id` for Stage 05 (RoB 2 Domain 5 selective reporting).
