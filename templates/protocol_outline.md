# Systematic Review Protocol Outline (PRISMA-P 2015 + AI Governance)

> Lock and register prospectively (e.g., PROSPERO before data extraction begins). Remove all `[bracketed]` prompts before submission.

## 1. Administrative Information
- **Title:** [Intervention vs. Comparator for Outcome in Population: A Systematic Review and Meta-Analysis of Randomised Controlled Trials]
- **Authors & Roles:** [Lead author; independent human reviewers; statistician; information specialist. AI tools are never listed as authors.]
- **Registration:** [PROSPERO ID / OSF DOI; date registered]
- **Funding & Conflicts of Interest:** [Declare sources and any financial/non-financial ties to AI tools used.]

## 2. Review Question & Eligibility Criteria (PICO; Handbook Ch. 2–3)
| Element | Inclusion Criteria | Exclusion Criteria |
|---|---|---|
| **Population (P)** | [Age, condition, diagnostic criteria, setting] | [Excluded populations] |
| **Intervention (I)** | [Intervention, dose/intensity, minimum duration] | [Co-interventions not controlled] |
| **Comparator (C)** | [Placebo, usual care, active control] | [Uncontrolled / single-arm] |
| **Outcomes (O)** | Primary: [outcome, scale, units, timepoint]; Secondary: [list] | [Surrogate / unvalidated scales] |
| **Study Designs** | Parallel, multi-arm, and crossover RCTs [state washout rule; state cluster handling per 23.1] | Non-randomised studies [or specify NRSI addendum with ROBINS-I 2016] |

## 3. Information Sources & Search Strategy (Handbook Ch. 4; PRISMA-S)
- **Databases (mandatory):** CENTRAL, MEDLINE, Embase (+ [specialist databases]).
- **Trial registers (mandatory):** ClinicalTrials.gov, WHO ICTRP.
- **Limits:** No language restriction (MECIR C35). Date limits: [none, or state justification].
- **Peer review:** Primary strategy peer-reviewed using PRESS before execution (Handbook 4.4.8).

## 4. Selection, Extraction, and Risk of Bias (2 + 1 AI-Accelerated Plan)
- **Deduplication:** Deterministic exact dedup in `R/01_deduplicate.R`; near-duplicates adjudicated by a human.
- **Screening (deviation from Handbook 4.6.6.2 / MECIR C39 declared):** Human calibration on [10–20%, min 50–100 records + ≥20–30 human-confirmed positives, enriched with seed trials if needed] with stop criterion [e.g., ≥95% sensitivity with exact 95% CI; held-out validation after any prompt edit]; 2 distinct LLMs screen blindly; 3rd distinct LLM arbitrates discrepancies with human adjudication of any proposed exclusion; human audits [5–10%] of unanimous T/A exclusions and verifies **100%** of full-text exclusions and arbitrated PDFs (never excluding solely for unreported outcomes per MECIR C8).
- **Data extraction (deviation from MECIR C46 declared):** 2 distinct LLMs extract verbatim values + page locators; 3rd LLM builds discrepancy log; human verifies **100%** of numerical outcome inputs against PDFs. No LLM calculations.
- **Risk of bias (deviation from MECIR C53 declared):** RoB 2 (22 Aug 2019; cluster/crossover variants). Human calibration on [≥5] trials; 2 LLMs extract quotes/candidate signalling answers; 3rd LLM verifies quotes & flags disagreements; human assigns/approves all domain and overall judgements.

## 5. Statistical Synthesis & GRADE Plan (Handbook Ch. 6, 10, 13–15; Core GRADE 2025)
- **Effect measure:** [MD or Hedges' *g* SMD]. Change vs. final (Handbook 10.5.2): ANCOVA preferred; [for MD: combine in subgroups then pool; for SMD: do not combine].
- **Missing SDs & within-person $r$:** Compute $r$ from included trials reporting all three SDs; else prespecify $r =$ [value + rationale] with sensitivity range [e.g., low/high]; never impute if majority of trials lack SDs (6.5.2.7–6.5.2.8).
- **Primary model:** Random effects, **REML** $\tau^2$, **HKSJ** 95% CI with `adhoc.hakn.ci = "ci"`, 95% prediction interval at $k \ge 5$ (`method.predict = "HK"`, `adhoc.hakn.pi = "se"`).
- **Prespecified sensitivity analyses:** Wald CI; DL $\tau^2$; common effect if $k \in \{2, 3\}$; exclude High RoB 2 trials; exclude imputed data.
- **Prespecified subgroups (small prespecified set, e.g., 2–4; workflow suggestion):** [List variable, categories, and biological/clinical rationale]; formal test for subgroup differences (10.11.3.1).
- **Small-study effects & missing evidence:** ROB-ME at any $k$; contour-enhanced funnel plot at $k \ge 10$; Egger test for MD only (plot-only for SMD/RR; 13.3.4.4).
- **GRADE & MIDs:** Core GRADE (2025) alongside Handbook Ch. 14; prespecified MID for each outcome: [Outcome = X units, source citation]. Plain-language statements per Table 15.6.b.
