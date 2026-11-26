# Stage 08 — Certainty of Evidence (Core GRADE & Handbook Ch. 14–15)

GRADE ratings determine how findings are communicated to clinicians and patients. AI may organise evidence across the five domains; **human authors set every threshold (MID or null) and make every rating-down, rating-up, and overall certainty judgement**.

---

## 1. What Cochrane and Core GRADE Require

- **Working method (Core GRADE 2025 + Handbook Ch. 14):** Randomised trials start at **High** certainty and are assessed across five domains for rating down: (1) risk of bias, (2) inconsistency, (3) indirectness, (4) imprecision, and (5) publication / missing-evidence bias (Handbook 14.2.2; Core GRADE 1–6).
- **Target of rating & imprecision (Core GRADE 2; GRADE Guidance 34–35):** Prespecify the threshold—either a sourced **minimal important difference (MID)** (`threshold_type = "MID"`, important vs. unimportant effect) or the **null** (`threshold_type = "null"`, any true effect). Do not borrow generic or unvalidated MID lookup tables; cite a patient-centred or clinical source for every threshold. Use 95% CI overlap with the benefit/harm threshold(s) and the **Optimal Information Size (OIS)** as inputs to the human judgement for rating down **1, 2, or 3 levels** for imprecision (Handbook 14.1.6.10 explicitly warns: *"Avoid reference to the number of studies as a reason for imprecision."*).
- **Summary of Findings (SoF) & plain-language statements (Handbook 14.1, 15.6.4 Table 15.6.b; GRADE Guidelines 26):** Include up to 7 important outcomes. Use standardised certainty × effect wording (testing both benefit and harm symmetrically against the prespecified threshold): **High** (*"reduces/increases"*), **Moderate** (*"probably reduces/increases"*), **Low** (*"may reduce/increase"*), **Very low** (*"the evidence is very uncertain"*), and *"little to no important difference"* when the point estimate lies below the MID magnitude.

### Non-Randomised Studies of Interventions (NRSI — Scope Note, Handbook Ch. 24–25)
- This repository's v1 R scripts target randomised trials. If a review includes NRSI, classify studies by **design features** rather than labels (24.2.2) and assess bias with **ROBINS-I (2016)** (noting ROBINS-I V2 is a Nov 2025 draft; 25.1; never use summary quality scales like NOS, 7.1.2).
- Under Handbook 14.2.1 with ROBINS-I, NRSI may start at **High** certainty and are typically rated down **two levels** for confounding and selection bias (under traditional GRADE / Core GRADE 1, observational studies start at **Low**). Upgrading criteria (large effect `RR > 2` or `< 0.5` for `+1`, very large `RR > 5` or `< 0.2` for `+2`, dose-response gradient, plausible opposing confounding; 14.2.3) apply when no major threats to validity *other than the inherent confounding of non-randomised designs* explain the effect.

---

## 2. What the AI May Do

- **Aligned with Cochrane:** AI drafts an organised **GRADE Evidence Dossier** compiling R outputs (`meta_summary.csv`, `rob2_ratings.csv`, `subgroup_summary.csv`, `small_study_check.csv`, ROB-ME notes) alongside each domain's guiding questions, and formats candidate footnotes once humans supply the ratings.
- **Strictly prohibited:** AI never selects MIDs, never assigns final domain downgrades or certainty levels, and never invents OIS sample sizes. Humans enter final scores into `grade_ratings.csv` (formatted per `templates/grade_ratings.csv`), and `R/06_sof_table.R` generates `sof_table.csv` and `sof_table.md` with Table 15.6.b wording (one outcome per call in v1; run once per outcome folder and combine rows for multi-outcome SoF tables).

---

## 3. Prompts

### 3A. GRADE Domain Evidence Dossier (Models 1 & 2 Independently)

```text
Role: Evidence-synthesis assistant organising inputs for a human Core GRADE (2025) / Cochrane Ch. 14 assessment.
Inputs: (1) meta_summary.csv (primary + sensitivity rows); (2) rob2_ratings.csv summary; (3) subgroup_summary.csv; (4) small_study_check.csv + human ROB-ME note; (5) Protocol-specified MID and its source citation.

Rules:
1. Present objective evidence for each of the 5 domains (RoB, Inconsistency, Indirectness, Imprecision vs. the supplied MID, Publication/Missing-evidence bias) citing exact input numbers ONLY.
2. Under Imprecision, state literally whether the primary 95% HKSJ CI crosses the supplied MID (or null) and note if OIS needs checking (do NOT invoke study count k as an imprecision criterion; Handbook 14.1.6.10).
3. Do NOT assign final rating-down levels (0 / -1 / -2) or an overall certainty rating; list the decision questions for human authors.
4. Do NOT propose alternative MIDs or external literature citations.

Output: 5-domain evidence table + candidate footnote drafts with placeholders [HUMAN DECISION].
```

### 3B. Dossier Audit Arbiter (Model 3)

```text
Role: GRADE methodologist auditing two AI evidence dossiers.
Inputs: (1) Raw CSV outputs + protocol MID; (2) Dossier 1; (3) Dossier 2.
Task: Verify every cited number against the CSVs, flag any invented MID, any reference to study count k as an imprecision rule, or any unauthorized certainty assignment as "VIOLATION". Output one clean merged dossier for human rating.
```

---

## 4. Human Gate (Mandatory Before Stage 09)

1. Two human authors (ideally independently) review the merged dossier, set every domain score (`0`, `-1`, `-2`; and `-3` where warranted for extremely serious imprecision per GRADE Guidance 34), `direction_benefit`, `threshold_type` (`MID`/`null`), and explanatory footnotes in `grade_ratings.csv`, and resolve disagreements by consensus.
2. Run `Rscript R/06_sof_table.R`; verify `sof_table.md` matches your domain ratings, prespecified MID citation, total unique participant count (counting crossover participants once), and Table 15.6.b wording.
3. Log GRADE judgement rationale and any disagreements in `templates/ai_use_and_decisions_log.md`.

---

## 5. Output Needed for Stage 09

- Human-signed `grade_ratings.csv`, generated `sof_table.csv` and `sof_table.md`, and complete domain footnotes ready for manuscript reporting.
