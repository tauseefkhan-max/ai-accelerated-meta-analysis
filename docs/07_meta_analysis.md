# Stage 07 — Pairwise Meta-Analysis, Subgroups, Sensitivity, and Small-Study Effects

All pooling, heterogeneity statistics, subgroup interaction tests, sensitivity analyses, and plots are generated reproducibly by `R/03_meta_analysis.R` and `R/04_subgroups_and_small_study.R` (`meta` 9.0-0, `renv.lock`).

---

## 1. What Cochrane Requires

- **Random-effects vs. common-effect model (Handbook 10.10.4.1, 10.10.4.5):** Never choose a model based on a heterogeneity test. Prespecify random effects as primary; when $k = 2$ or $3$, compare random-effects and common-effect results in sensitivity analysis because $\tau^2$ is poorly estimated.
- **Estimator & confidence interval (Handbook 10.10.4.4–10.10.4.5):** Use **REML** for $\tau^2$ (RevMan default; DerSimonian-Laird as sensitivity) and **Hartung-Knapp (HKSJ)** for the pooled 95% CI with the ad hoc guard `adhoc.hakn.ci = "ci"` (Jackson 2017 Hybrid 2, never narrower than Wald), reporting **Wald CI** as sensitivity.
- **Heterogeneity & prediction interval (Handbook 10.10.2 [MECIR C63], 10.10.4.3–10.10.4.4):** Report $\tau^2$ (with Q-profile 95% CI), $I^2$, and $Q$ with $P$; avoid hard $I^2$/$P_Q$ threshold rules. Report a **95% prediction interval** ($M \pm t_{k-1}\sqrt{\tau^2 + \mathrm{SE}(M)^2}$; `method.predict = "HK"`, `adhoc.hakn.pi = "se"`) when $k \ge 5$ and there is no clear funnel asymmetry.
- **Prespecified sensitivity & subgroups (Handbook 10.14 [C71], 10.11.3.1 [C67], 10.11.5):** Run prespecified sensitivity analyses (DL $\tau^2$, Wald CI, common effect at $k \le 3$, excluding High RoB 2, excluding imputed values; no routine leave-one-out). Limit subgroups to a small prespecified set of clinical/methodological hypotheses using a formal random-effects test for subgroup differences (separate $\tau^2$ per subgroup, `tau.common = FALSE`; opt-in via `--subgroup-col` on real reviews; no study-count cut-off; meta-regression [≥10 studies] and dose-response are out of v1).
- **Small-study effects & missing evidence (Handbook 13.3, 13.3.4.2–13.3.4.5):** Assess risk of bias due to missing evidence (**ROB-ME**) at **any** $k$. Plot a funnel plot only at $k \ge 10$ (contour-enhanced vs. SE for MD; sample-size y-axis for SMD per Zwetsloot 2017). Run **Egger's test** only for **MD** at $k \ge 10$ with non-identical SEs (`R/04` skips equal-SE regression automatically); use **plot-only** for **SMD** (artefactual effect-SE correlation) and **RR** (unevaluated / no recommended test); do not run trim-and-fill.
- **Forest plots:** Use data-derived x-axis limits so no study CI, pooled CI, or prediction interval is ever clipped silently.

---

## 2. What the AI May Do

- **Aligned with Cochrane (zero LLM pooling):** R computes every estimate and generates every plot (`forest_plot.png/.pdf`, `forest_subgroup.png/.pdf`, `funnel_plot.png/.pdf`). AI never calculates pooled effects, heterogeneity, or interaction $P$ values in text.
- **2 + 1 results-narrative & consistency check:** Once R outputs exist, two distinct LLMs may draft or audit a neutral Results summary reading strictly from `meta_summary.csv`, `subgroup_summary.csv`, and `small_study_check.csv`; Model 3 checks every drafted number against the CSVs and flags any over-interpretation (e.g., treating non-significant $Q$-between as proof of equivalence, or citing $I^2$ cut-offs).

---

## 3. Prompts

### 3A. Script-Grounded Results Summary & Interpretation Check (Models 1 & 2 Independently)

```text
Role: Biostatistician drafting a neutral Cochrane-aligned Results summary from scripted R outputs (Handbook Ch. 10 & Ch. 13).
Inputs: [Paste meta_summary.csv, subgroup_summary.csv, and small_study_check.csv verbatim]

Strict rules:
1. Quote ONLY numbers present in the supplied CSVs (rounded consistently to 2 decimals; tau^2 to 3; exact P values). Never compute new statistics.
2. Report: k, primary REML+HKSJ estimate and 95% CI, tau^2 (with Q-profile CI), I^2, Q (df, P), 95% PI (only when pi_reported == TRUE AND the human reviewer confirms no clear funnel asymmetry per 10.10.4.3), every sensitivity row, subgroup estimates + Q-between P (if run), and small-study check.
3. Do NOT apply hard I^2 thresholds (e.g., "moderate/high heterogeneity") as binary rules (10.10.2), do NOT equate funnel symmetry with absence of publication bias (13.3.4.5), and do NOT infer clinical importance without a prespecified MID.

Output: Structured Results draft (<=200 words) + a Number Traceability Table mapping each reported figure to its exact CSV file, row, and column.
```

### 3B. Numeric & Interpretation Arbiter (Model 3)

```text
Role: Statistical referee auditing two Results drafts against raw R CSV outputs.
Inputs: (1) meta_summary.csv, subgroup_summary.csv, small_study_check.csv; (2) Draft 1; (3) Draft 2.
Task: Check every single number in Drafts 1 and 2 against the CSVs. Flag any mismatch, unrounded drift, invented statistic, hard I^2 threshold claim, or causal/clinical overstatement as "REJECT_UNSUPPORTED". Output one verified findings summary for human review.
```

---

## 4. Human Gate (Mandatory Before Stage 08)

1. Run `Rscript R/03_meta_analysis.R` and `Rscript R/04_subgroups_and_small_study.R`; confirm exit 0 and inspect `meta_summary.csv` to verify `method_tau = "REML"`, `method_ci = "HK"`, `adhoc_hakn = "ci"`, and `method_predict = "HK"`.
2. Visually inspect `forest_plot.png`, `forest_subgroup.png`, and `funnel_plot.png` (confirm zero clipped CIs, correct direction labels, and sensible subgroup layout).
3. Complete the **ROB-ME** assessment for missing evidence (at any $k$, not only $k \ge 10$) before entering Stage 08 GRADE Domain 5.

---

## 5. Output Needed for Stage 08

- Verified `meta_summary.csv`, `subgroup_summary.csv`, `small_study_check.csv`, forest and funnel plots, and human-completed ROB-ME judgement.
