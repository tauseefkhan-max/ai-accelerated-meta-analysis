# Stage 03 — Deduplication and Study Selection

This stage merges raw search exports, removes exact duplicates deterministically in R, and screens records using our **2 + 1 multi-model architecture** with mandatory human calibration and audit gates.

---

## 1. What Cochrane Requires

- **Deduplication (Handbook 4.6.2):** Combine records across databases and registers, removing exact duplicates while reviewing uncertain matches manually so eligible studies are never lost silently.
- **Title and abstract screening (Handbook 4.6.4):** Duplicate independent screening by two people is desirable; single screening is acceptable only with documented justification. Automatic elimination of records by ML/LLMs was **not recommended** in Handbook 4.6.6.2 (mid-2023 text).
- **Full-text screening (Handbook 4.6.4; MECIR C39):** At least **two people working independently** must assess full-text eligibility and resolve disagreements by discussion or a third person; record explicit PRISMA 2020 exclusion reasons for every excluded full text.
- **AI governance (Flemyng 2025; RAISE 3):** Any AI making or suggesting eligibility judgements requires human oversight, calibration/validation, and transparent reporting.

---

## 2. What the AI May Do (Intentional Deviation Explained)

- **Deduplication (`R/01_deduplicate.R`, deterministic — no LLM):** Removes exact DOI and complete exact normalized title+year+author matches (never merging distinct DOIs or empty titles). Flags near-duplicates (`possible_duplicates_to_check.csv`; default configurable edit-distance heuristic `near_dist_threshold = 5`) for a human to decide; never auto-drops them. Mark human-confirmed near-duplicates as `title_abstract_decision = "duplicate"` in `screening_decisions.csv`.
- **Title/abstract screening — Intentional deviation from Handbook 4.6.6.2:**
  1. **Human calibration first:** Two humans (or one senior reviewer + verification) independently screen a random **10–20% calibration subset** (minimum 50–100 records **and** a prespecified minimum eligible denominator, e.g., ≥20–30 human-confirmed positives, enriched with known seed trials if prevalence is low) to establish a gold-standard benchmark.
  2. **2 + 1 assessment:** Two distinct LLM families screen every record blindly in isolated sessions using Prompt 3A. Concordant **includes** advance to full text. Discordant records go to a third distinct LLM arbiter (Prompt 3B), with **human adjudication for any proposed exclusion or unresolved record**.
  3. **Stop criterion (Hilkenmeier 2026; RAISE 3):** Unanimous AI **exclusions** are accepted *only* if calibration achieves **≥95% recall (sensitivity)** (report numerator/denominator and exact 95% CI). If prompts are revised after failure, validate on a **held-out** subset before scaling up; otherwise screen manually.
- **Full-text screening — Intentional deviation from MECIR C39:** Two distinct LLMs evaluate retrieved PDFs with verbatim quotes; Model 3 arbitrates discrepancies. **A human reviewer verifies 100% of excluded and arbitrated PDFs** plus a 10–20% audit of unanimous includes. Per **MECIR C8 / Handbook 3.2.4.1**, never exclude an otherwise eligible trial solely because it did not report the target outcome — include it with `in_meta_analysis = FALSE` so it enters ROB-ME.

---

## 3. Prompts

### 3A. Blind Eligibility Assessment (Models 1 & 2 Independently; Title/Abstract or Full Text)

```text
Role: Independent systematic review screener applying locked eligibility criteria.
Eligibility criteria: [Paste exact PICO inclusion/exclusion criteria]
Record [record_id]: [Paste title + abstract, OR full-text PDF text]

Rules:
- Judge ONLY from the provided text. Never assume unreported study features (e.g., randomisation or comparator) from outside knowledge, and never exclude a study solely because an outcome is unreported (MECIR C8).
- When uncertain or information is absent in an abstract, set `"decision": "include"` and `"uncertainty_flag": true` (benefit of the doubt for full-text review).
- Every decision MUST cite a verbatim quote from the record (or state "NOT REPORTED IN RECORD").

Return JSON only:
{"record_id": "...", "decision": "include" | "exclude", "criterion_code": "P|I|C|D|none",
 "verbatim_quote": "...", "rationale": "<=30 words", "uncertainty_flag": true|false}
```

### 3B. Informed Third-Model Arbiter (Model 3 — Discordant Records Only)

```text
Role: Third-reviewer arbiter resolving a screening disagreement between two independent models.
Eligibility criteria: [Paste exact PICO rules]
Source record: [Paste exact title/abstract or full-text passage]
Model 1 output: [Paste JSON] | Model 2 output: [Paste JSON]

Task:
1. Verify whether each model's verbatim_quote actually appears in the source record. Reject any hallucinated quote or unsupported inference.
2. Decide "include", "exclude", or "ESCALATE_TO_HUMAN" (default to "include" or "ESCALATE_TO_HUMAN" whenever eligibility remains genuinely ambiguous).
Return JSON: {"record_id": "...", "arbiter_decision": "include"|"exclude"|"ESCALATE_TO_HUMAN",
 "quote_check": "both_verified"|"model1_unsupported"|"model2_unsupported"|"both_unsupported", "verified_quote": "...", "rationale": "<=40 words"}
```

---

## 4. Human Gate (Mandatory Before Stage 04)

1. Run `Rscript R/01_deduplicate.R --input-dir=<in> --output-dir=<out>`; inspect and resolve every row in `possible_duplicates_to_check.csv`. (`parse_ris_file()` reads `ID`, falls back to `AN` or auto-generated IDs, and preserves `AB`/`N2` abstracts.)
2. Record calibration recall/precision and inter-model disagreement rate in `templates/ai_use_and_decisions_log.md`. Confirm the stop rule passed before accepting any unanimous AI T/A exclusions.
3. Audit a random **5–10%** sample of unanimous AI title/abstract exclusions; if any eligible trial was missed, revert to human review.
4. Manually verify **100% of full-text exclusions**, **100% of `ESCALATE_TO_HUMAN` / arbitrated records**, and a **10–20% sample of unanimous full-text includes**.

---

## 5. Output Needed for Stage 04

- `records_for_screening.csv` (from `R/01_deduplicate.R`, carrying 2 + 1 audit columns and PRISMA decision columns): copy to `<input_dir>/screening_decisions.csv` (or start from `templates/screening_decisions.csv`) and complete `title_abstract_decision` (`include`/`exclude`/`duplicate`), `full_text_retrieved` (`TRUE`/`FALSE`), `full_text_decision` (`include`/`exclude`), `in_meta_analysis` (`TRUE`/`FALSE`), `exclusion_reason`, and unique `study_id` (shared across multiple reports of the same trial).
- PDFs of all included trials (and any companion protocol/registry records) ready for extraction.
