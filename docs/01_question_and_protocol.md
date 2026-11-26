# Stage 01 — Review Question and Protocol

Every methodological decision—eligibility, outcomes, minimal important differences (MIDs), statistical model, and planned AI roles—must be fixed before screening or data extraction begins.

---

## 1. What Cochrane Requires

- **Clear question & eligibility criteria (PICO):** Specify Population, Intervention, Comparator, Outcomes, and eligible study designs unambiguously before searching (Handbook 2.3, 3.2; MECIR C5–C13).
- **Prespecified analysis & synthesis plan:** Declare the primary effect measure (MD or SMD), random-effects REML + HKSJ model, handling of change vs. final values (10.5.2), missing-SD/correlation rules (6.5.2.7–6.5.2.8), subgroups (10.11.3), and sensitivity analyses (10.14) in the protocol (MECIR C19–C23).
- **Prospective registration:** Follow **PRISMA-P 2015** for protocol reporting and register prospectively on **PROSPERO** *before data extraction begins* (PROSPERO Eligibility; Cochrane reviews upload automatically). Document any later deviations with dates and reasons.
- **Prespecified AI governance:** Declare every planned AI role, model family, calibration set size, stop criterion, and human-oversight rule in the protocol (Flemyng et al. 2025 ED000178; Gartlehner et al. 2025; RAISE 3).

---

## 2. What the AI May Do

- **Aligned with Cochrane:** AI may help structure the PICO table, check eligibility criteria for edge-case ambiguities (e.g., crossover washout, multi-arm trials, composite endpoints), and draft a PRISMA-P skeleton from author inputs.
- **2 + 1 stress-test (optional):** Run the draft protocol through two independent LLMs (distinct model families) to flag missing MECIR items, unspecified thresholds, or ambiguous definitions; a third model synthesises non-duplicate critiques for the human team.
- **Never delegated:** Authors alone select clinical outcomes, set and source every MID or null threshold (Core GRADE 2), choose the primary model, and submit the PROSPERO record.

---

## 3. Prompts

### 3A. PICO & Eligibility Ambiguity Check (Run Independently on 2 Models)

```text
Role: Systematic review methodologist auditing a draft protocol against Cochrane Handbook v6.5.1 (Ch. 2–3, 10) and PRISMA-P 2015.
Input: [Paste draft PICO, eligibility rules, and planned analysis]

Task:
1. Check every PICO element for boundary ambiguities (population age/diagnosis, dose/duration, comparator types, outcome scale/timepoints, crossover/multi-arm/cluster handling).
2. Check whether the analysis plan specifies: effect measure, change vs. final rule, missing-SD/r rule, REML+HKSJ, a small prespecified set of subgroups (e.g., 2–4; workflow suggestion, no fixed Cochrane cap), sensitivity set, and GRADE MID/null thresholds with citations.
3. Check whether the AI-use section declares: model roles, calibration set, stop rule, human verification gates, and any deviations from Cochrane baseline.
4. For every gap or claim, quote the exact sentence from the draft or write "NOT SPECIFIED IN DRAFT". Do NOT invent literature MIDs, citations, or clinical facts.

Output a Markdown table: | Item | Draft Quote (or NOT SPECIFIED) | Ambiguity / Gap | Suggested Question for Authors |.
```

### 3B. Arbiter Synthesis Prompt (Model 3, Optional)

```text
Role: Methodological arbiter reconciling two independent protocol audits.
Inputs: (1) Draft protocol; (2) Model A audit; (3) Model B audit.
Task: Merge unique gaps, remove duplicate comments, verify every quoted phrase appears verbatim in the draft protocol, and flag any item where Model A or B introduced an unsupported clinical fact or uncited threshold. Output one prioritised author-action checklist.
```

---

## 4. Human Gate (Mandatory Before Stage 02)

1. **Source check:** Reject any MID, citation, or clinical threshold that did not come from a primary paper verified by a human author.
2. **Protocol completeness:** Confirm `templates/protocol_outline.md` has zero `TBD` entries for PICO, primary outcome, MID source, model defaults, subgroups, sensitivity analyses, and AI-use deviations.
3. **Prospective registration:** Register the locked protocol (PROSPERO or OSF for non-human/methods work) and record the registration ID and date in `templates/ai_use_and_decisions_log.md`.

---

## 5. Output Needed for Stage 02

- Locked protocol (`protocol.md` / registered PROSPERO ID) with unambiguous PICO concepts, date/language rules, and list of target databases and trial registers.
- Initialised `ai_use_and_decisions_log.md` recording the protocol lock date and planned AI architecture.
