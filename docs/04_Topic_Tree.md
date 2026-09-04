# Topic Tree — What the App Teaches

**Status:** Draft, derived from the MANAGE Natural Farming Knowledge Repository
**Source:** <https://www.manage.gov.in/nf/pop/pop.asp> — MANAGE (National Institute of Agricultural Extension Management), Ministry of Agriculture & Farmers Welfare
**Last updated:** 2026-09-03

Every leaf is one article, written in **both Marathi and English** (`<id>.mr.md` and `<id>.en.md`).

---

## Licensing — read before writing anything

MANAGE is a Ministry of Agriculture institute, which makes it a **Tier-1 source** under `02_Requirements.md` §5.1. But the POP page carries **no explicit copyright or licence statement**, and absence of a notice is not permission.

**Therefore:**

1. **Adapt and summarise. Do not paste.** Read the MANAGE PDF, understand it, then write the article in our own words at our users' reading level. This is legally clean and produces better content — their material is written for master trainers, ours is for a farmer with a phone.
2. **Cite the specific PDF** in each article's `sources:` field. Not just "MANAGE" — the actual document.
3. **Request written permission.** One email, costs nothing, and "we obtained written permission from the Ministry's extension institute" is a strong line in the report. Draft is in §5 below.
4. **Never reproduce their images, posters, or tables verbatim.**

---

## 1. Fundamentals — `topic: fundamentals`

| Article id | Title | Priority | Owner | Status |
|---|---|---|---|---|
| `what-is-spnf` | What is Subhash Palekar Natural Farming | **Must** | | ✅ drafted, unverified |
| `four-pillars` | The four pillars of natural farming | **Must** | | |
| `spnf-vs-organic` | How SPNF differs from organic farming | **Must** | | partly inside `what-is-spnf` |
| `spnf-vs-conventional` | How SPNF differs from chemical farming | Should | | |
| `terminology` | Key terms explained simply | **Must** | | |
| `getting-started` | How to start — your first season | **Must** | | |

> **`four-pillars` is the spine of the whole curriculum.** SPNF rests on Beejamrit, Jeevamrit, Acchadana, and Whapasa. Every input and practice article should link back to it, and a beginner should meet it early.

## 2. Natural inputs — `topic: natural-inputs`

| Article id | Title | Priority | Owner | Status |
|---|---|---|---|---|
| `jeevamrut` | Jeevamrut — liquid microbial culture | **Must** | | ✅ drafted, unverified |
| `beejamrut` | Beejamrut — seed treatment | **Must** | | ✅ drafted, unverified |
| `ghanajeevamrut` | Ghanajeevamrut — the solid form | **Must** | | ✅ drafted, unverified |
| `neemastra` | Neemastra — for sucking pests | Should | | |
| `agniastra` | Agniastra — for boring and leaf-eating pests | Should | | |
| `brahmastra` | Brahmastra — broad-spectrum plant extract | Could | | |
| `dashparni` | Dashparni ark — ten-leaf extract | Could | | |

> The four pest preparations are all on MANAGE and all currently missing from our app. They matter because "what do I spray when pests come?" is the question that most often sends a farmer back to chemicals.

## 3. Practices — `topic: practices`

| Article id | Title | Priority | Owner | Status |
|---|---|---|---|---|
| `acchadana` | Acchadana — mulching | **Must** | | ✅ drafted, unverified |
| `whapasa` | Whapasa — soil moisture and air | **Must** | | |
| `intercropping` | Intercropping and mixed cropping | Should | | |
| `soil-health` | Keeping soil alive | Should | | |
| `water-management` | Water in natural farming | Could | | |
| `desi-cow` | Why indigenous cow dung matters | Should | | |

## 4. Crop guidance — `topic: crops`

Confirm the crop list from field visit #1 (D-10). Vidarbha-relevant candidates:

| Article id | Title | Priority | Owner | Status |
|---|---|---|---|---|
| `crop-cotton` | Cotton under natural farming | **Must** | | Vidarbha's main crop |
| `crop-soybean` | Soybean under natural farming | **Must** | | |
| `crop-wheat` | Wheat under natural farming | Should | | MANAGE has a guide |
| `crop-vegetables` | Vegetables under natural farming | Should | | serves home growers |

## 5. Beginner and home farming — `topic: home`

| Article id | Title | Priority | Owner | Status |
|---|---|---|---|---|
| `home-garden-start` | Starting a natural kitchen garden | **Must** | | user group C |
| `small-scale-inputs` | Making inputs in small quantities | **Must** | | our recipes are per-acre — useless for a backyard |
| `common-mistakes` | Mistakes beginners make | Should | | |

> `small-scale-inputs` matters more than it looks. Every recipe we have is sized for an acre. A user with ten pots cannot use "200 litres of water and 10 kg of dung", and telling them to scale it themselves is exactly the kind of gap that makes an app feel useless.

## 6. Connected CEP topics — `topic: sustainable`

| Article id | Title | Priority | Owner | Status |
|---|---|---|---|---|
| `vermicomposting` | Vermicomposting basics | Should | | CEP statement |
| `solar-irrigation` | Solar-powered irrigation | Should | | CEP statement |

---

## Scope for v1

**Must-have: 16 articles × 2 languages = 32 files.** Currently 5 drafted (all unverified).

Everything marked Should or Could goes to a v2 backlog unless the must-have set is complete and reviewed. `02_Requirements.md` §4.2 caps v1 at 50–70 articles; we are well inside that, deliberately — **depth over breadth.** Sixteen articles a farmer can trust beats forty nobody has checked.

## Writing order

1. `four-pillars` — everything else references it
2. `whapasa` — completes the four pillars alongside the three already drafted
3. `small-scale-inputs` — unblocks the entire home-grower audience
4. `neemastra`, `agniastra` — the pest questions that drive farmers back to chemicals
5. `getting-started`, `terminology`
6. Crop articles, once field visit #1 confirms which crops

---

## 5. Draft permission email

> **To:** the contact address on <https://www.manage.gov.in>
> **Subject:** Permission to adapt Natural Farming material for a student academic project
>
> Respected Sir/Madam,
>
> We are third-semester engineering students at Shri Sant Gajanan Maharaj College of Engineering, Shegaon, Maharashtra. As part of a Community Engagement Project, we are building a free, non-commercial mobile application that helps farmers and beginners learn Subhash Palekar Natural Farming in Marathi.
>
> We would like to adapt information from the Natural Farming Knowledge Repository on the MANAGE website (https://www.manage.gov.in/nf/pop/pop.asp) — specifically the Package of Practices for natural farming inputs — into simplified Marathi and English explanations for farmers. Every article would clearly credit MANAGE and name the source document.
>
> We would be grateful for your written permission to do so, and for any guidance on how you would like the attribution to appear. The application is entirely non-commercial and is being developed for academic and community benefit.
>
> Thank you for your time.
>
> [Names, roll numbers]
> [Department, College]
> [Contact email and phone]
> [Faculty guide's name and contact]

Send this in **week 1**. A reply may take time, and content writing should not wait on it — adapted-and-cited content is defensible meanwhile. Permission simply makes it unambiguous.
