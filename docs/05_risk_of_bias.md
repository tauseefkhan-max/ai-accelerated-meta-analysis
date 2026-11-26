# Stage 05 — Risk of Bias Assessment (RoB 2 & ROBINS-I)

Risk-of-bias judgements shape sensitivity analyses and GRADE certainty ratings. AI extracts verbatim methodological quotes and proposes structured signalling responses; **human reviewers own every domain and overall judgement**.

---

## 1. What Cochrane Requires

- **Domain-based tools only (Handbook 7.1.2):** Use **RoB 2** (22 Aug 2019 parallel version; 18 Mar 2021 cluster and crossover variants) for randomised trials—assessing bias *per outcome/result*, not merely per study. Never use summary quality scores or numerical cut-offs.
- **Five RoB 2 domains (Handbook Ch. 8):** (D1) Randomisation process; (D2) Deviations from intended interventions (specify effect of assignment vs. adhering); (D3) Missing outcome data; (D4) Measurement of the outcome; (D5) Selection of the reported result (compared against protocol/registry).
- **Independent dual assessment (Handbook 7.3.2; MECIR C53):** At least **two people working independently** must assess risk of bias and record verbatim supporting text for every judgement.
- **Non-randomised studies (Handbook Ch. 24–25):** If an observational/NRSI addendum is included, use **ROBINS-I (2016)** (noting ROBINS-I V2 is a Nov 2025 draft; Handbook 25.1).

---

## 2. What the AI May Do (Intentional Deviation Explained)

- **Intentional deviation from MECIR C53 (2 + 1 evidence-extraction & reasoning-support workflow; human owns judgements):**
  1. **Human calibration:** Two humans (or senior methodologist) independently score **≥5 included trials** with RoB 2 to calibrate domain reasoning (e.g., evaluating missing-data mechanism and bias impact in D3, blinding impact on objective vs. subjective outcomes in D4).
  2. **2 + 1 drafting & triage:** Two distinct LLM families extract verbatim quotes for every RoB 2 signalling question and propose candidate answers (`Y / PY / PN / N / NI`) with reasoning. A third distinct LLM arbitrates discrepancies and checks that every quote exists verbatim in the PDF/protocol.
  3. **Human sign-off (Li 2026):** Standalone LLMs do not match human RoB reliability; therefore a human reviewer inspects the extracted quotes, resolves every disagreement, verifies D5 against the trial registry/protocol, and **assigns/approves every domain and overall RoB 2 rating**.
- **Plotting (`robvis`, no custom script needed):** Once `rob2_ratings.csv` is human-signed, render traffic-light and summary plots directly with CRAN package `robvis`:
  ```r
  d <- read.csv("example/input/rob2_ratings.csv", stringsAsFactors = FALSE)
  p <- robvis::rob_traffic_light(d[, c("Study", "D1", "D2", "D3", "D4", "D5", "Overall")], tool = "ROB2")
  ggplot2::ggsave("example/output/rob2_traffic_light.png", p, width = 8, height = 6, dpi = 300)
  ```

---

## 3. Prompts

### 3A. RoB 2 Quote Extraction & Signalling Proposal (Models 1 & 2 Independently)

```text
Role: Methodologist drafting a Cochrane RoB 2 (22 Aug 2019; or crossover/cluster variant) assessment for one trial result.
Inputs: (1) Trial PDF text; (2) Trial protocol / registry entry (if available); (3) Target outcome and effect of interest (assignment vs. adhering).

Rules:
1. Answer each RoB 2 signalling question using the official variant worksheet (parallel D1–D5; crossover adds Domain S for period/carryover; cluster adds Domain 1b for identification/recruitment) with ONLY: Y, PY, PN, N, NI (No Information), or NA (Not Applicable per conditional routing).
2. For EVERY signalling question, supply a verbatim quote + page number from the PDF/protocol, OR write "NO INFORMATION IN SOURCE" (never assume allocation concealment or blinding if not stated).
3. Apply the official RoB 2 signalling algorithm to propose domain judgements (Low / Some concerns / High) as CANDIDATE proposals for human review.
4. For D5, compare reported outcome/timepoint/analysis against the registry/protocol; if no protocol/registry is provided, mark D5.1 as NI and explain.

Output: Structured Markdown table (Domain | Signalling Q | Candidate Answer | Verbatim Quote & Page | Brief Justification) + Candidate Domain Summary.
```

### 3B. RoB 2 Discrepancy & Quote-Verification Arbiter (Model 3)

```text
Role: Third-reviewer RoB 2 arbiter.
Inputs: (1) Trial PDF + protocol text; (2) Model 1 RoB 2 table; (3) Model 2 RoB 2 table.

Task:
1. Verify every verbatim quote cited by Models 1 and 2 against the source text. Flag any fabricated, paraphrased-as-verbatim, or out-of-context quote as "UNSUPPORTED_QUOTE".
2. Highlight every domain or signalling question where Model 1 and Model 2 disagree, or where either model guessed instead of selecting NI.
3. Recommend a consensus candidate rating for human sign-off (or mark "HUMAN_ADJUDICATION_REQUIRED").

Output: Discrepancy & quote-audit table + human sign-off checklist.
```

---

## 4. Human Gate (Mandatory Before Stage 06)

1. **Quote audit:** Verify every quote underpinning **every** domain rating (`Low`, `Some concerns`, or `High`) against the PDF; reject any assumption not explicitly printed (e.g., "randomised" alone does not establish allocation concealment in D1.2).
2. **Protocol/registry check (D5):** Confirm D5 was checked against ClinicalTrials.gov / WHO ICTRP / published protocol where available.
3. **Final ownership:** Human reviewer enters final domain and overall ratings in `rob2_ratings.csv` (using `templates/rob2_ratings.csv`) and syncs `rob2_overall` (`Low`, `Some concerns`, `High`) into `extraction_trials.csv` **before** running `R/02_effect_sizes.R` (which carries `rob2_overall` into `effect_sizes.csv` for Stage 07 sensitivity analysis).
4. **Log metrics:** Record calibration agreement, model discrepancy rate, and human override rate in `templates/ai_use_and_decisions_log.md`.

---

## 5. Output Needed for Stage 06 and Stage 07

- Human-approved `rob2_ratings.csv` (parallel-group columns `Study, D1, D2, D3, D4, D5, Overall`; add `DS` or `D1b` column if assessing crossover/cluster variants) + archived signalling-question evidence table for manuscript supplement.
- Verified `rob2_overall` column in `extraction_trials.csv` ready for Stage 07 sensitivity analysis and Stage 08 GRADE Domain 1.
