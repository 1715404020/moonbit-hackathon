# Implementation and evidence provenance

The new group-privacy modules, tests and demonstration were produced with AI assistance and locally reviewed and tested. The participant remains responsible for understanding, source accuracy and final quality. This technical record is not a participant-written application.

## New source

- `privacy_release.mbt`: joint tuple grouping, class suppression, explicit output selection and release budget.
- `privacy_composition.mbt`: two-partition linkage assessment with local subject alignment.
- `privacy_diversity.mbt`: distinct l-diversity release — k-anonymity grouping plus a per-class check that the declared sensitive column holds at least l distinct values, suppressing whole classes and honoring the suppression budget.
- `privacy_diversity_test.mbt`: synthetic fixtures, an explicit homogeneity-attack case, and a brute-force oracle over 256 small tables that recounts group sizes and distinct sensitive values directly.
- `privacy_release_test.mbt`: synthetic fixtures, boundary cases and a direct-counting oracle over 256 partition pairs.
- `privacy_release_properties_test.mbt`: a separate direct-counting reference for 4,374 release policy cases, source-mutation isolation, invalid column declarations and supplementary Unicode.
- `scripts/validate.mjs`: Node.js standard-library validation entry point; no package dependencies or install/publication operations.
- `toolchain.lock.json`: fixed official distribution/core release and expected binary version signatures; CI installs those exact releases rather than latest.
- `schema.mbt` / `toolkit_test.mbt`: clarified and regression-tested that reported row positions are CSV record indexes; physical line positions are unavailable after parsing quoted multiline fields.
- `examples/privacy_release`: synthetic executable demonstration; no actual participant, customer or patient records.

These modules call this repository's existing CSV and text helpers. No source files from the two comparison repositories were imported as part of this revision. No network service or identity data is needed to run the tests.

k-anonymity and equivalence-class reasoning are established techniques, not algorithms invented by this project. A conceptual reference is Latanya Sweeney, “k-anonymity: A model for protecting privacy,” 2002, https://doi.org/10.1142/S0218488502001648 . The implementation here groups declared tuples and uses elementary set-intersection reasoning; it is not represented as a port of a particular implementation or as a new privacy theorem.

Distinct l-diversity is likewise an established technique, not an algorithm invented by this project. A conceptual reference is Ashwin Machanavajjhala, Daniel Kifer, Johannes Gehrke and Muthukrishnan Venkatasubramanian, “l-diversity: Privacy beyond k-anonymity,” ACM Transactions on Knowledge Discovery from Data 1(1), 2007, https://doi.org/10.1145/1217293.1217301 . The implementation here counts distinct sensitive values per quasi-identifier equivalence class and suppresses a whole class when it holds fewer than l; it is not a port of a particular implementation and does not claim entropy l-diversity, recursive (c,l)-diversity or t-closeness.

The MIT license at the repository root governs this project's code. The original CSV, masking and statistics modules remain historical baseline functionality, not new functionality attributable to this revision.

The baseline MoonBit files were subsequently normalized by the official formatter to enable the whole-repository formatting gate. This includes compiler-recommended syntax spelling changes, not additional privacy algorithms, and is not counted as functional contribution. The setup action is pinned to its v1.27 commit; its installer and the MoonBit compiler release use different version numbers. Archive accessibility was checked using the compiler distribution `1.0.0-rc2+ca74ebe6d`, not the separate moon build-tool version `0.1.20261207`.

## Comparison evidence

Read-only comparison sources were `clhhhhhh/moon-csv-lite` and `ljlljl678/moonbit-deid`, particularly their quality gate, schema, release-manifest, metrics and structured-data modules. The exact inspected scope and links are recorded in the third-round technical review. This comparison supports a limited statement that the described joint-group/suppression/two-release workflow was not found in those inspected sources; it does not prove novelty across all MoonBit projects.

Mooncakes searches performed on 2026-12-18 included `anonymity`, `privacy`, `kanon`, `k-anonymity` and `quasi-identifier`. Results included unrelated string matches and several adjacent privacy packages. `k-anonymity` returned no modules, which is only a keyword-search observation. In particular, `ppyq882/moon-privacy-budget` describes differential-privacy composition accounting; its description alone is insufficient to rule out every possible overlap. Search results are not a complete ecosystem audit.

The [moon-privacy-budget README](https://github.com/ppyq882/moon-privacy-budget) was subsequently read directly. It describes epsilon/delta budget accounting, noisy SQL aggregates and DP composition accountants. The present suppression budget is a row-count ceiling and the present composition calculation intersects subject equivalence classes; it neither implements nor claims equivalent guarantees to DP mechanisms. This additional README check is not a line-by-line audit of that repository's implementation.

## Submission boundary

The December application form requires a participant-written, one-page Markdown application and at least three complete anticipated scenarios. AI assistance is allowed for project development, but this does not override that field-specific writing requirement. None of the AI-generated technical documents in this revision should be passed off as the participant's application or as human-authored writing.

No registration, publication, Git push or message to organizers is performed by creating these local materials. Existing PDF/HTML application artifacts predate the revised scope and remain unsuitable for resubmission.
