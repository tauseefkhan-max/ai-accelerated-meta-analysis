# AI Accelerated Meta-Analysis

A self-contained, reproducible workflow for conducting a **Cochrane-aligned systematic review and pairwise meta-analysis of randomised controlled trials (continuous outcomes)** with structured **large language model (LLM) acceleration** and explicit human-in-the-loop safeguards.

## Who This Is For

Researchers and evidence-synthesis teams who run **R** and use general-purpose LLMs (chat or API/agent workflows) and want:
- **One rigorous, source-cited statistical path** grounded in the Cochrane Handbook (v6.5.1, 2026), MECIR (Aug 2023), PRISMA 2020, RoB 2, and Core GRADE (2025) — see [`docs/00_rules_and_defaults.md`](docs/00_rules_and_defaults.md) and [`docs/sources.md`](docs/sources.md).
- **A transparent "2 + 1" multi-model acceleration standard:** two independent LLMs from distinct model families assess each record/study blindly, and a third distinct model acts as an informed arbiter on discrepancies — backed by mandatory human calibration, stop rules, verbatim source-quote anchoring, and human sign-off.
- **Explicit disclosure of every deviation from Cochrane's current baseline:** where this workflow accelerates beyond current Cochrane/MECIR human-duplicate requirements (screening, first-pass extraction, RoB 2 quote drafting), [`docs/00_rules_and_defaults.md`](docs/00_rules_and_defaults.md) names the deviation, cites the 2025–2026 empirical evidence, and defines required mitigations.

## Quick Start (Reproducible Synthetic Example)

Requires **R ≥ 4.3** (tested on R 4.6.1 with `renv` 1.3.1). Clone the repository, restore the locked packages, run the full pipeline, and run the verification suite:

```bash
git clone <repository-url>
cd ai-accelerated-meta-analysis
Rscript -e 'renv::restore(prompt = FALSE)'
Rscript run_all.R
Rscript tests/testthat.R
```

`run_all.R` runs the complete **SYNTHETIC** example (12 fictional RCTs of Intervention X vs. Control on Continuous Biomarker Y, 1,006 unique participants; not real clinical data) and writes reproducible CSV, Markdown, PNG, and PDF outputs to `example/output/`:
- **PRISMA 2020 reconciliation:** 26 records identified (24 databases, 2 registers) → 5 duplicates removed (4 exact automated + 1 human-confirmed near-duplicate) → 21 screened → 5 excluded at title/abstract → 16 sought (1 not retrieved) → 15 assessed at full text → 3 excluded → **12 included RCTs** (`SYN01`–`SYN12`; 12 reports, 12 pooled).
- **Primary meta-analysis (REML + Hartung-Knapp with `adhoc.hakn.ci = "ci"`):** MD **−2.47** (95% CI **−3.21 to −1.72**), $\tau^2 =$ **0.641** (Q-profile 95% CI **0.022 to 3.583**), $I^2 =$ **51.4%**, $Q =$ **22.64** (df = 11, $P =$ **0.020**), 95% prediction interval **−4.38 to −0.56**.
- **Sensitivity suite:** REML + Wald CI **−2.47 (−3.11 to −1.83)**; DL + Wald CI **−2.47 (−3.11 to −1.83)**; excluding High RoB 2 ($k = 10$) **−2.76 (−3.41 to −2.10)**; excluding imputed data ($k = 11$, crossover correlation imputed) **−2.40 (−3.23 to −1.57)**.
- **Subgroup & small-study checks:** Outpatient ($k = 6$, MD **−2.55**) vs. Inpatient ($k = 6$, MD **−2.31**), test for subgroup differences $P =$ **0.745**; contour-enhanced funnel plot and Egger's test for MD ($k = 12$, $P =$ **0.165**).
- **Summary of Findings (`example/output/sof_table.md`):** **Moderate** certainty (rated down 1 for imprecision against the illustrative prespecified MID of **−2.00** units; Handbook Table 15.6.b statement).

### Running on Your Own Review (Real Data)

Place your `.ris` exports and filled CSVs (from `templates/`) in a separate folder (e.g., `my_review/input/`) — never inside `example/input/`, which default `Rscript run_all.R` regenerates — and pass explicit paths and axis labels matching your outcome's direction of benefit (subgroups are opt-in via `--subgroup-col`):

```bash
Rscript run_all.R --input-dir=my_review/input --output-dir=my_review/output \
  --outcome="Outcome Name (units)" --sm=MD \
  --label-left="Favours Intervention" --label-right="Favours Control" \
  --subgroup-col=prespecified_subgroup --subgroup-label="Subgroup Label"
```

Every modular script (`R/01_deduplicate.R`–`R/06_sof_table.R`) accepts the same flags, defaults to neutral `"Lower in Intervention"` / `"Higher in Intervention"` axis labels when omitted on real reviews, and automatically omits `(SYNTHETIC)` banners when `data_status != "SYNTHETIC"`.

## Workflow Stages

| Stage | Guide | Script / Template | Human Gate |
|---|---|---|---|
| **00** Rules & defaults | [`docs/00_rules_and_defaults.md`](docs/00_rules_and_defaults.md) | [`docs/sources.md`](docs/sources.md) | Lock protocol defaults & AI-deviation policy |
| **01** Question & protocol | [`docs/01_question_and_protocol.md`](docs/01_question_and_protocol.md) | [`templates/protocol_outline.md`](templates/protocol_outline.md) | Source-verify MIDs; register prospectively (PROSPERO) |
| **02** Search strategy | [`docs/02_search.md`](docs/02_search.md) | PRISMA-S log | Verify MeSH/Emtree live; seed-trial & PRESS check |
| **03** Dedup & screening | [`docs/03_screening.md`](docs/03_screening.md) | [`R/01_deduplicate.R`](R/01_deduplicate.R) | 10–20% calibration (≥95% recall); 100% FT exclusion check |
| **04** Data extraction | [`docs/04_data_extraction.md`](docs/04_data_extraction.md) | [`templates/extraction_form.csv`](templates/extraction_form.csv) | 100% human verification of numeric inputs vs. PDFs |
| **05** Risk of bias | [`docs/05_risk_of_bias.md`](docs/05_risk_of_bias.md) | `robvis` (CRAN) | Quote audit; human owns all RoB 2 domain ratings |
| **06** Effect sizes | [`docs/06_effect_sizes.md`](docs/06_effect_sizes.md) | [`R/02_effect_sizes.R`](R/02_effect_sizes.R) | Resolve `implied_sd_flags.csv`; dependence check passes |
| **07** Meta-analysis | [`docs/07_meta_analysis.md`](docs/07_meta_analysis.md) | [`R/03_meta_analysis.R`](R/03_meta_analysis.R), [`R/04_subgroups_and_small_study.R`](R/04_subgroups_and_small_study.R) | Verify REML+HKSJ, plots (zero clipping), ROB-ME |
| **08** Certainty (GRADE) | [`docs/08_certainty_GRADE.md`](docs/08_certainty_GRADE.md) | [`R/06_sof_table.R`](R/06_sof_table.R) | Human sets MIDs & all GRADE domain ratings |
| **09** Reporting & AI log | [`docs/09_reporting_and_AI_disclosure.md`](docs/09_reporting_and_AI_disclosure.md) | [`R/05_prisma_flow.R`](R/05_prisma_flow.R), [`templates/ai_use_and_decisions_log.md`](templates/ai_use_and_decisions_log.md) | PRISMA ID reconciliation + full Cochrane AI disclosure |

## Non-Negotiable Rules

1. **Human authors remain solely accountable** (Flemyng et al. 2025 ED000178; RAISE 1). AI tools are never authors.
2. **Never use AI to search databases or compute pooled statistics.** All searches run live in bibliographic platforms; all conversions and models run in R (`R/01`–`R/06`).
3. **Every extracted number and judgement carries a verbatim quote and page/table locator.** Scripts never silently alter extracted values.
4. **Guidance evolves rapidly — re-check annually.** Handbook chapters (Ch. 10/15/23 updated Nov 2026), RAISE v4 (under review), ROBINS-I V2 (draft), and the PRISMA 2020 GenAI partial update (protocol Oct 2026) are active living standards; check [`docs/sources.md`](docs/sources.md) dates before starting a new review.

## Repository Layout

- `docs/` — Method rules, 9 stage guides, and live-verified `sources.md`
- `R/` — 6 modular stage scripts (`01`–`06`) + shared `functions.R`
- `example/` — Seeded synthetic generator (`make_example_data.R`), synthetic inputs, and expected CSV/Markdown outputs
- `templates/` — Protocol outline, extraction schema, and merged AI-use, calibration, and disclosure log
- `tests/` — `testthat` verification suite (Cochrane Handbook worked examples, independent `metafor` pooling checks, planted-fault guards)
- `AGENTS.md` — Short tool-neutral rules for coding/review agents working in this repository

## Licence and Citation

- **Code** (`R/`, `example/make_example_data.R`, `tests/`, `run_all.R`): **MIT License**.
- **Text, documentation, prompts, templates, metadata, and synthetic outputs** (`README.md`, `AGENTS.md`, `CITATION.cff`, `docs/`, `templates/`, `example/input/`, `example/output/`): **CC BY 4.0**. See [`LICENSE`](LICENSE).
- Citation metadata: [`CITATION.cff`](CITATION.cff).
