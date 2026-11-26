# Stage 09 — Reporting, PRISMA Reconciliation, and AI Disclosure

Transparent reporting turns an accelerated review into a reproducible, peer-reviewable publication. Reconcile every PRISMA count and study ID in R first, then verify PRISMA 2020 and full AI-use disclosure before submission.

---

## 1. What Cochrane, PRISMA, RAISE, and ISPOR Require

- **PRISMA 2020 & extensions:** Report all 27 items of **PRISMA 2020** (plus the 12-item **PRISMA 2020 for Abstracts** checklist and 16-item **PRISMA-S** search reporting checklist). Reconcile record counts and study IDs from search exports to pooled studies via `R/05_prisma_flow.R`.
- **Mandatory AI disclosure (Flemyng et al. 2025 ED000178; Gartlehner et al. 2025; RAISE 1–3 v4; Flemyng Jun 2026):** Declare every AI system/model, exact version/snapshot, provider, dates used, tasks impacted, justification, in-review calibration/validation metrics, human-verification steps, limitations/biases (including proprietary model drift [Hu 2026] and HIC/English-corpus gaps [Sousa 2026]), and conflicts of interest. Archive prompts, raw model outputs, and R scripts publicly.
- **Evolving AI reporting checklists:** **ISPOR Special Task Force (Fleurence et al. 2026)** endorses proportional reporting aligned with **ELEVATE-GenAI**, **TRIPOD-LLM**, and **PRISMA-trAIce** (Holst 2025; community proposal, not yet a formal PRISMA extension). A formal **PRISMA 2020 partial update for generative AI** is under development (protocol posted 13 Oct 2026; Ribeiro Junior 2026 highlights the current binding-standards gap).
- **Explicit deviation reporting:** Because this workflow's **2 + 1 multi-model standard** accelerates beyond current Cochrane baseline (Handbook 4.6.6.2, MECIR C39/C46/C53), the Methods and AI Disclosure sections **must** explicitly name each deviation, cite its empirical rationale (Hilkenmeier 2026; Vivekanantha 2026; Li 2026; Laignelot 2026; Clark 2025), and report observed calibration recall, disagreement, and human-override rates.

---

## 2. What the AI May Do

- **Aligned with Cochrane:** AI may run a line-by-line PRISMA 2020 + AI-disclosure completeness check against your manuscript draft, check internal consistency between text, tables, `prisma_counts.csv`, `meta_summary.csv`, and `sof_table.md`, and draft the boilerplate Methods & AI Disclosure text from `templates/ai_use_and_decisions_log.md`.
- **2 + 1 pre-submission referee pass:** Run two independent LLMs on the manuscript + raw CSV outputs to flag missing PRISMA items, text-vs.-CSV number mismatches, undisclosed AI deviations, or overclaimed certainty wording; Model 3 merges verified findings into one revision list for the human authors.
- **Never delegated:** Human authors write/approve final manuscript interpretations, sign ICMJE authorship (AI tools are never authors), and submit the manuscript and open repository.

---

## 3. Prompts

### 3A. PRISMA 2020, Numeric Consistency & AI-Disclosure Audit (Models 1 & 2 Independently)

```text
Role: Systematic review peer reviewer auditing a manuscript draft against PRISMA 2020, Cochrane Table 15.6.b, and Flemyng et al. (2025 ED000178) / RAISE v4 AI disclosure rules.
Inputs: (1) Manuscript Methods & Results draft; (2) prisma_counts.csv, meta_summary.csv, sof_table.csv; (3) templates/ai_use_and_decisions_log.md.

Task:
1. Check every number in the manuscript (record counts, k, N, pooled MD/CI/PI, tau^2, I^2, sensitivity estimates, subgroup P, Egger P, GRADE rating) directly against the supplied CSVs. Flag ANY mismatch.
2. Audit PRISMA 2020 key items (registration ID, search dates/strings, selection/extraction/RoB process, synthesis model, sensitivity/subgroup, certainty).
3. Audit AI disclosure completeness: exact model names/versions/dates, explicit statement of deviations from Cochrane baseline, calibration metrics, human-verification scope, archived prompts/code, limitations (drift, automation bias, equity), and COI.
4. Quote the exact manuscript line for every finding (or write "MISSING FROM DRAFT"). Never invent numbers or citations.

Output: | Check Domain | Manuscript Quote (or MISSING) | Reference CSV / Rule | Status (Pass / Mismatch / Missing) | Required Fix |.
```

### 3B. Pre-Submission Arbiter (Model 3)

```text
Role: Senior journal editor reconciling two independent pre-submission audits.
Inputs: (1) Manuscript draft + raw CSVs + AI-use log; (2) Audit 1; (3) Audit 2.
Task: Verify every flagged mismatch against the actual CSVs and manuscript text. Reject any false positive or fabricated claim from Audit 1 or 2 ("FALSE_ALARM"). Produce one prioritised revision checklist for human authors.
```

---

## 4. Human Gate (Mandatory Before Submission)

1. Run `Rscript R/05_prisma_flow.R --input-dir=<in> --output-dir=<out>` and confirm zero arithmetic or study-ID errors; verify `prisma_flow.png` matches `prisma_counts.csv` and the Results text.
2. Run the full reproducible check (`Rscript run_all.R --input-dir=<in> --output-dir=<out>` on your review folder, plus `Rscript tests/testthat.R`) and confirm exit 0 and all tests pass.
3. Paste the completed **"Disclosure of AI use"** statement from `templates/ai_use_and_decisions_log.md` into the manuscript Methods/Disclosure section and verify every bracketed field is replaced with exact logged versions, dates, and calibration rates.
4. Archive locked protocol, PRISMA-S strings, prompts, AI-use log, de-identified extraction/RoB/GRADE CSVs, and R scripts + `renv.lock` in an open repository (Zenodo DOI optional).

---

## 5. Final Deliverables

- Submission-ready manuscript + completed PRISMA 2020 / Abstracts / PRISMA-S checklists + full AI-use disclosure statement.
- Reproducible analysis archive (`R/`, `renv.lock`, inputs, `prisma_flow`, `forest_plot`, `funnel_plot`, `sof_table.md`, `ai_use_and_decisions_log.md`, plus `rob2_traffic_light` generated via the Stage 05 `robvis` snippet).
