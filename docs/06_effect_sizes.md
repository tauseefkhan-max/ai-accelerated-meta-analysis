# Stage 06 — Effect Sizes, Conversions, and Dependence Checks

All statistical conversions happen in deterministic R (`R/02_effect_sizes.R`), never inside an LLM chat. Every converted value records its formula and source locator without overwriting raw extracted statistics.

---

## 1. What Cochrane Requires

- **Continuous effect measures (Handbook 10.5.1; 6.5.1.1–6.5.1.3):** Use Mean Difference (MD) when all trials share one scale, or Standardized Mean Difference (Hedges' *g* SMD) across scales. Ratio of means is out of v1 scope.
- **Change vs. final values (Handbook 10.5.2; 6.5.2.1):** Prefer **ANCOVA** adjusted estimates when reported (generic inverse variance). For **MD**, change-from-baseline and post-intervention values may be combined (display in subgroups for clarity, then pool). For **SMD**, **do not combine** change and post-intervention scores in standard meta-analysis.
- **Algebraic SD conversions (Handbook 6.5.2.2–6.5.2.3):** Convert group SE ($\mathrm{SD} = \mathrm{SE}\sqrt{N}$), group CI ($t_{N-1}$ for $N \le 100$ when in doubt, normal for $N > 100$; check symmetry per 6.5.2.4), or two-group MD + exact $P$ / $t$ / CI ($\mathrm{df} = N_E + N_C - 2$). Medians/IQR require large $N$ and near-normality (6.5.2.5); avoid range/4 (6.5.2.6).
- **Missing SDs & correlation $r$ (Handbook 6.5.2.7–6.5.2.8):** Compute within-person $r$ from trials reporting baseline, final, and change SDs; otherwise prespecify and justify $r$ in the protocol with sensitivity analyses (no hardcoded default shipped). Do not impute SDs if a majority of studies lack them.
- **Unit-of-analysis safeguards (Handbook 6.2; Ch. 23):** Combine relevant multi-arm intervention groups sequentially (6.5.2.10, 23.3.4) so shared controls are never double-counted. Analyse crossover trials with paired SE (23.2.5–23.2.7); coding crossover data as parallel is a unit-of-analysis error. Flag cluster trials for design-effect adjustment (23.1.4–23.1.6; no cluster script in v1).

---

## 2. What the AI May Do

- **Aligned with Cochrane (zero LLM calculation):** AI never computes SDs, SEs, combined-arm variance, or paired crossover SEs. `R/02_effect_sizes.R` executes every formula (including direct `ancova`/`generic_iv` `md_reported` + `se_md` for MD, per-arm conversion before multi-arm combination, and exact `lgamma` Hedges' *g*) and runs a configurable exploratory **implied-SD QA screen** (`implied_sd_flags.csv`; default heuristic `low_ratio = 0.5`, `high_ratio = 2.5`—not a Cochrane rule—stratified by `value_type` for MD, skipped for cross-scale SMD, and isolating paired-only crossovers) without ever mutating data.
- **2 + 1 pre-pooling audit (optional):** Two independent LLMs audit `extraction_trials.csv` alongside `effect_sizes.csv` and `implied_sd_flags.csv` to spot unflagged design errors (e.g., crossover coded as parallel, wrong sign, baseline vs. completer $N$ mismatch, mixed change/final in SMD); Model 3 reconciles flags for human verification.

---

## 3. Prompts

### 3A. Pre-Pooling Input & Conversion Audit (Models 1 & 2 Independently)

```text
Role: Statistical QA auditor checking effect-size inputs before meta-analysis (Cochrane Handbook Ch. 6 & Ch. 23).
Inputs: (1) extraction_trials.csv; (2) effect_sizes.csv and implied_sd_flags.csv from R/02_effect_sizes.R; (3) Target outcome units and sign direction.

Rules:
1. Do NOT calculate new pooled estimates or alter numbers. Inspect ONLY the supplied CSV rows.
2. Flag: (a) any trial with implied-SD flag or SD much smaller/larger than peer trials; (b) sign inconsistencies (reduction vs. increase); (c) unit mismatches; (d) duplicate study_ids or uncombined multi-arm rows; (e) crossover trials coded as parallel; (f) mixed change/final values if effect_measure == "SMD"; (g) imputed correlations lacking protocol justification.
3. Quote the exact study_id and CSV column values for every flag. If a value is not in the CSV, write "NOT IN CSV".

Output a Markdown table: | study_id | CSV Evidence | Hazard Type | Handbook Locator | Action for Human |.
```

### 3B. Reconciliation Arbiter (Model 3)

```text
Role: Statistical QA arbiter reconciling two independent pre-pooling audits.
Inputs: (1) extraction_trials.csv + effect_sizes.csv; (2) Model 1 audit; (3) Model 2 audit.
Task: Verify every cited study_id and number appears verbatim in the CSVs. Reject any fabricated figure or unsupported mathematical claim ("UNSUPPORTED_CLAIM"). Merge valid hazards into one checklist for human check against source PDFs.
```

---

## 4. Human Gate (Mandatory Before Stage 07)

1. Run `Rscript R/02_effect_sizes.R` and confirm exit 0 (verifying `check_pooling_dependence()` passed with zero duplicate `study_id`s and zero unadjusted cluster trials).
2. Inspect every row in `implied_sd_flags.csv` against the original PDF table and footnote; fix extraction mistakes in `extraction_trials.csv` (never edit `effect_sizes.csv` by hand) and rerun.
3. Confirm every `conversion_applied` and `data_imputed` entry matches the registered protocol (including any prespecified within-person $r$ and its sensitivity range).

---

## 5. Output Needed for Stage 07

- Verified `effect_sizes.csv` (one independent comparison per `study_id`, carrying all custom user subgroup columns alongside `effect`, `se`, `value_type`, `rob2_overall`, `conversion_applied`, `data_imputed`, `source_page_table`) and resolved `implied_sd_flags.csv`. (To display MD change vs. final subgroups per Handbook 10.5.2, run `R/04_subgroups_and_small_study.R --subgroup-col=value_type`.)
