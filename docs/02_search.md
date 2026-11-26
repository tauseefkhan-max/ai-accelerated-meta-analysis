# Stage 02 — Search Strategy and Information Sources

An AI model cannot search bibliographic databases and fabricates citations. Searches must be executed directly in bibliographic interfaces and trial registers, peer-reviewed before running, and exported cleanly for Stage 03.

---

## 1. What Cochrane Requires

- **Mandatory databases (MECIR C24; Handbook 4.3.1):** Search **CENTRAL**, **MEDLINE**, and **Embase** (where available); add topic-specific databases as needed (C25).
- **Mandatory trial registers (MECIR C27; Handbook 4.3.3):** Search **ClinicalTrials.gov** and the **WHO International Clinical Trials Registry Platform (ICTRP)** to identify unpublished or ongoing trials.
- **No language restrictions (MECIR C35; Handbook 4.4.5):** Do not restrict searches by language; justify any date limits explicitly.
- **Block structure & peer review (Handbook 4.4.2, 4.4.8):** Build Boolean blocks (typically Population + Intervention + validated RCT filter; avoid outcome blocks unless justified). Peer-review the primary strategy using the **PRESS** checklist before running.
- **Transparent search reporting:** Record exact database platform, interface, date searched, full line-by-line strings, and hit counts per **PRISMA-S** (16 items).

---

## 2. What the AI May Do

- **Aligned with Cochrane:** Draft candidate controlled-vocabulary terms (MeSH, Emtree) and free-text synonyms per PICO block; translate a verified MEDLINE (Ovid) strategy into Embase and CENTRAL syntax; run a preliminary PRESS checklist audit.
- **2 + 1 cross-check:** Generate or audit the search string independently with two LLMs to spot missing synonyms, broken Boolean parentheses, or field-tag syntax errors; a third model reconciles discrepancies into a clean revision list for the information specialist / human author.
- **Never delegated:** AI never runs database searches, never invents MeSH/Emtree headings (every heading must be verified in the live MeSH/Emtree browser), and never replaces a librarian/PRESS peer review.

---

## 3. Prompts

### 3A. Search Block Drafting & Translation (Models 1 & 2 Independently)

```text
Role: Medical information specialist drafting a Cochrane-aligned search strategy (Handbook 4.3–4.4; PRISMA-S).
Input: [Paste locked PICO concepts, known seed RCTs (3–5 titles/PMIDs), and target platform: e.g., Ovid MEDLINE]

Task:
1. Build modular Boolean blocks (Population; Intervention; validated RCT filter placeholder — do NOT invent filter lines from memory, mark "[INSERT VALIDATED COCHRANE SENSITIVITY-MAXIMISING RCT FILTER]").
2. Separate candidate controlled terms (marked "[VERIFY IN MESH BROWSER]") from free-text title/abstract synonyms (.ti,ab,kf.).
3. Do NOT add language limits. Flag any term that could over-restrict recall.
4. Do NOT claim hit counts or confirm that any seed trial is retrieved (you have no database access).

Output: numbered line-by-line Ovid search strategy + synonym rationale table.
```

### 3B. PRESS Syntax & Recall Audit (Model 3 Arbiter)

```text
Role: Peer reviewer applying the PRESS checklist (Handbook 4.4.8) to two candidate search strategies.
Inputs: (1) Locked PICO; (2) Strategy A; (3) Strategy B.
Task: Check Boolean logic, nesting/parentheses, truncation, spelling variants (UK/US), field tags, and missing concepts. Flag any controlled term not verified in a live thesaurus and any fabricated hit count or citation claim. Output a concise revision table for human/librarian sign-off.
```

---

## 4. Human Gate (Mandatory Before Stage 03)

1. **Thesaurus verification:** Verify every MeSH and Emtree heading directly in the live database interface (delete or convert unverified headings to free text).
2. **Seed-article test:** Run the strategy live and confirm all known eligible seed RCTs are retrieved; if any seed trial is missed, revise and log why.
3. **PRESS sign-off:** Have a medical librarian or second experienced reviewer complete the PRESS checklist before final execution.
4. **Export integrity:** Export full `.ris` files from every database (convert PubMed `.nbib` to `.ris` first; `R/01_deduplicate.R` reads `*.ris` plus `search_registers.csv` formatted per `templates/search_registers.csv`) with run dates, exact strings, and hit counts logged per PRISMA-S.

---

## 5. Output Needed for Stage 03

- Raw database exports (`*.ris` ordered deterministically, e.g., `01_search_medline.ris`, `02_search_embase.ris`, `03_search_central.ris`) and register export (`search_registers.csv`).
- Completed PRISMA-S search log (exact strings, interfaces, dates, and raw hit counts) appended to `ai_use_and_decisions_log.md`.
