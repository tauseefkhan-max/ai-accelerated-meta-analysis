# Agent Instructions — AI Accelerated Meta-Analysis

Follow these rules whenever assisting a systematic review or editing code inside this repository.

1. **Source of truth:** Method defaults and Cochrane/GRADE locators live in `docs/00_rules_and_defaults.md` and `docs/sources.md`. Never override a prespecified default without logging a dated deviation in `templates/ai_use_and_decisions_log.md`.
2. **No LLM statistics:** Never compute SD conversions, combined arms, crossover SEs, pooled effects, $\tau^2$, prediction intervals, or Egger tests in prose. Run the R scripts (`R/01`–`R/06`) and quote numbers directly from `example/output/` (or the user's output folder).
3. **No LLM database searches or fabricated citations:** Draft search strings only; mark every candidate MeSH/Emtree heading `[VERIFY IN MESH BROWSER]`. Never report hit counts without a live database export.
4. **2 + 1 multi-model workflow:** Run Assessors 1 and 2 independently in isolated contexts with verbatim source quotes and page/table locators; run Model 3 as an informed arbiter on discrepancies only. Never hide disagreements or omit `"NOT REPORTED"` fields.
5. **Human-owned gates (never automate away):**
   - Title/abstract exclusions require passing the human calibration stop rule (≥95% recall) plus random audit.
   - Humans verify 100% of full-text exclusions, 100% of primary numerical extraction cells, and all RoB 2 domain and overall ratings.
   - Humans alone set and source GRADE MID thresholds and assign final certainty ratings.
6. **Immutability & dependence checks:** Never edit raw extracted inputs silently; fix errors in `extraction_trials.csv` and rerun `R/02_effect_sizes.R`. Never pool duplicate `study_id`s, uncombined multi-arm rows, unadjusted cluster trials, or mixed change/final SMD scores.
7. **Verification after code edits:** Run `Rscript run_all.R && Rscript tests/testthat.R` and confirm exit 0 and zero test failures before reporting completion.
8. **AI disclosure:** Record exact model names, versions, dates, prompts, calibration metrics, and overrides in `templates/ai_use_and_decisions_log.md`.
