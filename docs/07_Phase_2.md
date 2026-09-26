# Phase 2 — source-backed learning content

Display update (v0.1.2+3): at the user's request, review-status badges, article notices and spoken answer prefixes were removed without replacement. Historical descriptions below record earlier releases. Internal provenance and eligibility metadata remain accurate. The supplied `assets/logos/image.png` now supplies Android launcher icons, the app header/welcome/article logos and a non-interactive faint watermark. Backend answer caches use the changed system prompt, so old prefixed responses are not reused.

Source check: 2026-09-23, Codex (AI-assisted document check, not expert review).

## Resource files

The user-added [SPNF_Assistant_Resources.md](SPNF_Assistant_Resources.md) is the research catalogue. `new_resources.md` is empty. Catalogue entries alone are not evidence: the sources below were checked for the specific content retained. Some MANAGE direct downloads timed out; their indexed document text was available through web search. No inaccessible poster was treated as verified.

## Article audit

Both English and Marathi versions now carry `source-backed` status, exact references, checker and date. Expert approval remains pending. These are concise original learning notes; no source images or complete tables were copied.

| Topic | Evidence checked | Editorial decision |
|---|---|---|
| SPNF overview | NITI [Significant Contributors](https://naturalfarming.niti.gov.in/significant-contributors/), Subhash Palekar section; [Natural Farming](https://naturalfarming.niti.gov.in/natural-farming/), definition | Separate SPNF background from wider natural farming. Remove absolute nutrient, yield and certification claims. |
| Jeevamrut | ICAR-NAARM, [Adoption of Natural Farming and its Effect on Crop Yield and Farmers' Livelihood in India](https://www.niti.gov.in/node/678), section 3.3, printed p.17 | Use one documented preparation and irrigation method. Omit unsupported spraying/storage details and universal crop prescriptions. |
| Beejamrut | MANAGE repository, [Which Inputs are Used in Natural Farming?](https://www.manage.gov.in/nf/studymaterials/KrishiSakhis/Inputs%20used%20in%20NF/Inputs%20used%20in%20NF-%20English.pdf), Beejamrit preparation/application | Use that guide's complete preparation sequence. Retain its distinction for thin-coated legume seeds; omit guaranteed disease prevention. |
| Ghanajeevamrut | NITI, [Natural Farming Training Toolkit](https://www.niti.gov.in/sites/default/files/2026-03/Training-Manual-English.pdf), section 6.2.3, Table 6.5, printed p.65 / PDF p.84 | Correct the draft ingredients and drying/storage sequence against this named variant. Do not present a universal dose or guaranteed shelf life. |
| Acchadana | NITI [Components of Natural Farming](https://naturalfarming.niti.gov.in/components/), Mulching section | Explain residue and living mulch; remove absolute microbial-death claims and unsupported thickness rules. |

The NITI toolkit's Jeevamrit table and preparation text disagree on water quantity, so that formulation was not selected. The Components page's Beejamrit soil wording is inconsistent; the separate MANAGE input guide was selected. The assistant must preserve these named variants rather than combining quantities across documents.

## App and answer behavior

All five topics in both languages are bundled for offline Learn/search. The API exposes ten eligible language variants. Articles and answers retain expert-review warnings. Draft exclusion is still tested using explicit fixtures. Follow-ups after a question explicitly naming multiple topics request clarification even if article lengths change their ranking.

## Validation and release

- Backend policy/API tests: 19 passing.
- Retrieval: 36 passing.
- Flutter tests: 34 passing, including normal-mode Learn and draft-fixture exclusion.
- Flutter analysis: no issues.
- Release version: 0.1.1+2, Android 7 or newer, built against the hosted HTTPS API.
- Backend deployed; health reports ten eligible articles and production draft mode disabled. Public article routes return five per language.
- Live Gemini checks: English Jeevamrut preparation, Marathi Beejamrut preparation, unsupported cotton-specific Ghanajeevamrut dosage and an unrelated cricket question. Recipe quantities matched the supplied articles; unsupported dosage was declined. These spot checks are not a complete model evaluation.
- Removed an unnecessary land-area follow-up observed during live checks; retested the preparation and missing-dose responses.
- APK published at [spnf.apk](https://spnf.dhanwardhan.tech/spnf.apk?v=2), 49,535,336 bytes. Local/server SHA-256 matched: `7ec8ee369f1a58faea09605a4b114f0424192a81567638625b0bb841bc95146b`.
- Both existing public sites returned HTTP 200 after deployment. Only `spnf-api` was restarted; backups are in the SPNF server's private `backups` directory.

The APK still uses the project's prototype debug signing configuration; production signing remains future release work.

Expert review, native-speaker/device evaluation and server-side Groq transcription remain separate work. Do not label these articles expert-reviewed until a named reviewer signs off.

## Crop conversation correction

The user's cotton-pest screenshot exposed an unhelpful generic refusal. A backend-only correction now recognises common crop/pest wording in English, Marathi and limited romanised Marathi, asks for observable symptoms and explicitly explains the treatment-source gap. A symptom reply receives a practical KVK handoff rather than repeating the opening question. Explicit switches to article topics and unrelated questions retain normal routing. This is deterministic intake, not pest diagnosis or new treatment coverage; unrecognised phrasings may still use the general limitation response.

All 23 backend tests passed locally and on the VPS. The exact Marathi cotton question and a symptom follow-up were checked through the public API after restarting only `spnf-api`. Existing installations receive the correction without an APK update.
