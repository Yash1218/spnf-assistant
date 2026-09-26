/** Source provenance and publication eligibility shared by build and runtime. */
export const SOURCE_TYPES = [
  "SPNF_PRIMARY", "SPNF_BACKGROUND", "SPNF_GOVT_TRAINING",
  "GOVT_NATURAL_FARMING", "NATURAL_FARMING_PRACTICAL", "ICAR_RESEARCH",
  "SPNF_CROP_RESEARCH", "CROP_GUIDE_NATURAL_FARMING",
  "MAHARASHTRA_CROP_GUIDE", "KVK_LOCAL_GUIDE", "FARMER_CASE_STUDY",
];
const STATUSES = ["draft", "source-backed", "expert-reviewed"];
const filled = (value) => typeof value === "string" && value.trim() !== "" && value.trim().toUpperCase() !== "PENDING";
const dated = (value) => typeof value === "string" && /^\d{4}-\d{2}-\d{2}$/.test(value) &&
  !Number.isNaN(Date.parse(value)) && new Date(value).toISOString().slice(0, 10) === value;

export function allowDraftContent() {
  return process.env.ALLOW_DRAFT_CONTENT === "1" && process.env.NODE_ENV !== "production";
}

export function isEligible(article) {
  // Missing/legacy metadata must never silently promote a draft.
  return article.reviewStatus === "source-backed" || article.reviewStatus === "expert-reviewed";
}

export function publicationMetadata(meta) {
  const reviewStatus = meta.review_status ?? "draft";
  if (!STATUSES.includes(reviewStatus)) throw new Error("Invalid review_status");
  const references = meta.references ?? [];
  if (!Array.isArray(references)) throw new Error("references must be an array");
  for (const reference of references) {
    if (!reference || !SOURCE_TYPES.includes(reference.source_type) ||
        ![reference.organization, reference.document, reference.locator].every(filled)) {
      throw new Error("Each reference needs source_type, organization, document and locator (page/section)");
    }
    let url;
    try { url = new URL(reference.url); } catch { throw new Error("Reference URL is invalid"); }
    if (!["http:", "https:"].includes(url.protocol)) throw new Error("Reference URL must use HTTP(S)");
  }
  if (reviewStatus !== "draft" && (!references.length || !filled(meta.source_checked_by) || !dated(meta.source_checked_at))) {
    throw new Error("Publishable articles need references, source_checked_by and source_checked_at (quoted YYYY-MM-DD)");
  }
  if (reviewStatus === "expert-reviewed" && (!filled(meta.reviewed_by) || !dated(meta.reviewed_at))) {
    throw new Error("Expert-reviewed articles need a named reviewed_by and reviewed_at (quoted YYYY-MM-DD)");
  }
  return {
    reviewStatus,
    reviewed: reviewStatus === "expert-reviewed",
    references,
    sourceCheckedBy: meta.source_checked_by ?? null,
    sourceCheckedAt: meta.source_checked_at ?? null,
    reviewedBy: meta.reviewed_by ?? null,
    reviewedAt: meta.reviewed_at ?? null,
  };
}
