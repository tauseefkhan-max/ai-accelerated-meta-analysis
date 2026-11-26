# AI-Use, Calibration, and Protocol Decisions Log

Keep one running file per review. Archive this log alongside prompts and R outputs in the study's open repository or manuscript supplement (Flemyng et al. 2025 ED000178; RAISE 1–3 v4).

---

## 1. AI Tool & Model Register (RAISE 3 Responsible Handover Summary)

| Role in 2 + 1 Workflow | Model / Tool Name | Exact Version / Snapshot | Provider | Dates Used | Opt-Out of Training Confirmed? | Terms / Copyright Check |
|---|---|---|---|---|---|---|
| Assessor 1 (Model family A) | [e.g., Model A] | [exact version] | [vendor] | [YYYY-MM-DD] | [Yes / API zero-retention] | [Pass / notes] |
| Assessor 2 (Model family B) | [e.g., Model B] | [exact version] | [vendor] | [YYYY-MM-DD] | [Yes / API zero-retention] | [Pass / notes] |
| Informed Arbiter (Model family C) | [e.g., Model C] | [exact version] | [vendor] | [YYYY-MM-DD] | [Yes / API zero-retention] | [Pass / notes] |

---

## 2. Stage Calibration, Agreement, and Human-Audit Metrics

| Stage | Calibration Set (n) | Stop Criterion | Observed Recall / Accuracy | Model 1–2 Disagreement (%) | Arbiter Escalations (n) | Human Audit Scope & Override Rate | Pass / Action |
|---|---|---|---|---|---|---|---|
| Stage 03: T/A screening | [n = ... records; k = ... positives] | [Recall ≥ 95% (+ 95% CI); held-out check] | [n/N (% ; 95% CI)] | [%] | [n] | [5–10% audit of unanimous excludes + 100% arbiter excludes] | [Pass / Refine] |
| Stage 03: Full-text screening | [n = ...] | [0 missed includes] | [%] | [%] | [n] | [100% excludes & arbitrated + 10–20% includes] | [Pass / Refine] |
| Stage 04: Data extraction | [n = ... trials] | [100% human check of numeric inputs] | [% fields] | [%] | [n] | [100% numeric cells checked; n corrections] | [Pass] |
| Stage 05: RoB 2 | [n ≥ 5 trials] | [Human owns all ratings] | [% domain match] | [%] | [n] | [100% quotes & ratings reviewed; % changed] | [Pass] |

---

## 3. Protocol Deviations & Methodological Decisions Log

| Date | Stage | Deviation / Decision | Rationale | Impact on Analysis / Reporting | Approved By |
|---|---|---|---|---|---|
| [YYYY-MM-DD] | [01–09] | [Describe change from registered protocol or Cochrane baseline] | [Why needed] | [Sensitivity check / limitation noted] | [Author initials] |

---

## 4. Manuscript "Disclosure of AI Use" Statement (Cochrane Review Template)

> Adapted from Flemyng et al. (*Cochrane Database Syst Rev* 2025;ED000178) and Cochrane's operational disclosure template (Flemyng, 15 Jun 2026). Complete every bracketed field before submission.

"We used [Model 1 name, exact version, dates], [Model 2 name, exact version, dates], and [Model 3 name, exact version, dates] developed by [providers] in a two-assessor plus third-model arbiter ('2 + 1') workflow for [list exact stages: e.g., title/abstract screening, full-text triage, first-pass data extraction, and RoB 2 evidence-quote extraction]. Prompts were locked prior to execution and are archived with raw model outputs and R scripts at [repository URL / supplementary file].

Outputs from this multi-model workflow are justified for use in our synthesis because:
- **Human oversight:** [Describe human calibration set size, stop criterion, 5–10% audit of unanimous T/A exclusions, 100% human verification of full-text exclusions, 100% human verification of primary numerical outcome data, human ownership of all RoB 2 and GRADE judgements, and scripted R statistical analysis with zero LLM pooling.]
- **Methodological soundness and intentional deviations from Cochrane baseline:** [State explicitly where the 2 + 1 workflow goes beyond current Cochrane/MECIR guidance (e.g., Handbook 4.6.6.2, MECIR C39/C46/C53), citing calibration performance and empirical multi-LLM evidence (Hilkenmeier 2026; Vivekanantha 2026; Li 2026).]
- **In-review calibration and validation:** [Report observed calibration recall/precision, inter-model disagreement rate, and human override rate from Section 2 above.]

**Limitations and interests:** Known limitations include potential shared training biases across commercial LLMs, non-determinism across API snapshots, and automation bias during human verification; [describe actual mitigations performed, e.g., independent model families, verbatim quote/page anchoring, held-out calibration]. The authors declare [no / describe] financial or non-financial conflicts of interest in the AI tools used, and remain solely accountable for all review methods, data, and conclusions."
