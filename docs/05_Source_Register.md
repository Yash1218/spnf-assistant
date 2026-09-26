# Source Register and Content Review

**Purpose:** keep the knowledge base traceable. A link to a government or
research source makes an article *source-backed*; it does not make it
*expert-reviewed*. Only a named agriculture expert or KVK reviewer can approve
farmer-facing quantities, timings and crop advice.

## Status meanings

| Status | Meaning | May the app answer from it? |
|---|---|---|
| Draft | Team-written; no source check completed | No |
| Source-backed | Each claim checked against the named source | Yes, with a visible “expert review pending” warning |
| Expert-reviewed | A named KVK officer/agriculture faculty/practitioner approved it | Yes |

Never write `reviewed_by: ICAR`, `MANAGE`, or a government department unless a
specific person at that institution actually reviewed the article. Publishing a
source does not mean it endorsed this app.

## Approved research starting points

The expanded [SPNF Assistant resource catalogue](SPNF_Assistant_Resources.md)
is the research queue for this work. Its links and descriptions are not yet
claim-level verification. Keep SPNF teaching, government natural-farming
guidance, scientific research and case studies distinct using its source types.

The [Phase 1 publication policy](06_Phase_1.md) enforces this distinction in code.
Use `review_status: draft` until checking is complete. Promotion to
`source-backed` requires structured `references` (source type, organization,
document, exact page/section and URL), `source_checked_by` and a quoted
`source_checked_at` date. Promotion to `expert-reviewed` additionally requires
a named `reviewed_by` and quoted `reviewed_at` date. See the
[backend frontmatter example](../backend/README.md#content-eligibility).

| ID | Authority | What it supports | Link | Use rule |
|---|---|---|---|---|
| ICAR-NF-2025 | ICAR, *Indian Farming*, “Production techniques in natural farming” (Aug 2025, pp. 18–22) | Natural-farming components; Beejamrit, Jivamrit, Acchadana, Whapasa and plant-protection overview | https://www.icar.gov.in/sites/default/files/2025-12/August_2025%20Indian%20Farming.pdf | Summarise in our own words; record page number for each quantity. |
| MANAGE-NF-POP | National Institute of Agricultural Extension Management (MANAGE), Ministry of Agriculture & Farmers Welfare | Package-of-practices reference material for natural-farming inputs | https://www.manage.gov.in/nf/pop/pop.asp | Adapt, do not reproduce tables/images. Seek written reuse permission. |
| ICAR-CIRCOT-NAGPUR-2026 | ICAR–Central Institute for Research on Cotton Technology | Local Vidarbha context: soil health, Beejamrut and Jeevamrut awareness in Kalmeshwar, Nagpur | https://circot.icar.gov.in/promoting-soil-health-management-and-balanced-fertilizer-use-mgmg-adopted-villages-april-30-2026 | Context only; not a crop-dose recommendation. |
| ICAR-DFR-2026 | ICAR–Directorate of Floricultural Research, Pune | Training/demonstration evidence for Jeevamrit, Beejamrit and Ghan Jeevamrit | https://icar.gov.in/en/icar-dfr-pune-organises-training-cum-demonstration-programme-natural-farming-and-scientific | Context only; use a technical source for exact quantities. |

## Initial article audit (Phase 1)

This table records the initial draft state. The completed source checks and current publication decisions are in [Phase 2](07_Phase_2.md). Both language versions of all five topics are now source-backed; expert review remains pending.

| Existing article | Current state | Needed before source-backed status |
|---|---|---|
| what-is-spnf | Draft | Compare every explanatory claim with ICAR-NF-2025; add exact citation. |
| jeevamrut | Draft | Verify each ingredient, quantity, fermentation interval and application method against a primary source; record page/section. |
| beejamrut | Draft | Verify seed quantity, lime amount, preparation and drying method. |
| ghanajeevamrut | Draft | Locate a primary source specifically supporting the recipe and storage claims. |
| acchadana | Draft | Verify mulch types and crop-specific cautions. |

## Vidarbha content order

1. Cotton: crop stage, sowing, moisture, intercropping and common questions.
2. Soybean: sowing, seed treatment, moisture and crop-residue management.
3. Tur: intercropping and rainfed moisture management.
4. Orange and vegetables: only after a Vidarbha horticulture/KVK source is identified.

Do **not** create disease diagnoses or exact spray schedules from general web
pages. Those must be reviewed against crop- and location-specific KVK advice.

## Review sign-off template

For every Marathi and English pair, capture:

- Article ID and version/date
- Exact source IDs and page/section checked
- Reviewer name, designation and institution
- Reviewer decision: approve / changes requested
- Date and notes

Only then replace `reviewed_by: PENDING`, record `reviewed_at`, and set
`review_status: expert-reviewed` in the Markdown frontmatter. Do not skip
the source-check metadata or exact references.
