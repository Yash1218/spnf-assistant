# Phase 1 — SPNF reliability baseline

Historical baseline: the five topics were drafts at completion of Phase 1. [Phase 2](07_Phase_2.md) records their subsequent source checking and publication.

Implemented scope: a curated SPNF assistant with no unrestricted general-farming fallback. This document supersedes older setup assumptions in the concept and requirements documents; it does not replace the community research or content-review plan.

## Publication policy

Normal API and app paths exclude drafts. Source-backed content needs exact references plus the checker and date; expert-reviewed content additionally needs a named reviewer and date. Missing legacy status defaults to draft even if an old `reviewed` flag says otherwise. The current five topics remain drafts.

The backend preview switch is `ALLOW_DRAFT_CONTENT=1`, disabled by `NODE_ENV=production`. The app switch is `--dart-define=ALLOW_DRAFT_CONTENT=true`, disabled in release builds. Preview permits draft answers for development and includes a warning in the answer itself. Normal source-backed answers also announce that expert review is pending.

## Source catalogue integration

[SPNF_Assistant_Resources.md](SPNF_Assistant_Resources.md) supplies the source categories used by `backend/src/content-policy.js`. Articles store exact document, organization, page/section and URL references. These are preserved in the index, included in model context, returned in API citations and displayed in the app article reader.

SPNF primary teaching, broader natural-farming guidance, research and farmer experiences retain distinct categories. Their presence in the catalogue is not evidence that an article's claims have been checked. No external resource was downloaded or verified during Phase 1, and no draft was promoted. A vector database is not needed to retain this metadata.

## Conversation and cache

History is bounded to six user/assistant pairs. Explicit new questions retrieve independently. Recognised short follow-ups inherit only a clear recent topic; missing or ambiguous references ask for clarification. Resolution stops at unrelated questions instead of reviving an earlier farming topic. This is a conservative bilingual/romanised rule set, not unrestricted conversational inference.

First-turn cache keys retain the full question and include language, ordered article content and references, review status, system prompt, provider/model and preview mode. Follow-up turns bypass the cache. Old keys are not reused.

## Validation and remaining boundaries

Backend tests exercise code-level refusals, English/Marathi follow-ups, topic changes, cache reuse/invalidation, publication validation and HTTP routes without live model calls. Retrieval tests intentionally include draft fixtures; passing them does not approve their agricultural content. App tests cover draft filtering, source-review distinctions, offline search, spoken text and basic screens.

Keyword retrieval can still find articles whose words overlap an unsupported question. The model prompt must refuse unsupported details in that case; this behavior needs live evaluation against a reviewed question set. Automated fixture generation does not prove model faithfulness. Additional follow-up phrasings may request the topic again.

Before a farmer demonstration: source-check the five topics, arrange expert review, test Marathi wording/audio on a physical phone, and configure a reachable backend. Streaming, background content sync and the beginner learning sequence remain later work.
