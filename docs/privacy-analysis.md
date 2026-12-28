# Privacy analysis API and trust boundary

This is technical documentation for the implementation, not a contest application.

## Single-release analysis

```moonbit
let plan = KReleasePlan::new(["age_band", "region"], ["age_band", "region"], 3, 2)
let outcome = plan.release(table)
match outcome.csv() {
  Some(csv) => { /* deliver only this checked projection */ }
  None => { /* stop delivery; examine outcome.reason() internally */ }
}
```

The quasi-identifiers (QI) are the **joint tuple** of the declared columns, not independent per-column uniqueness tests. Length-prefixed tuple encoding prevents delimiter collisions. Cells are compared exactly: there is no implicit trim, case folding, numeric coercion or generalization. Equivalent-looking textual values can therefore form different groups. Normalize before checking if the policy requires it.

All output columns must be selected explicitly, and every QI must remain in the output. A class with fewer than k records is removed in its entirety. The suppression budget is an absolute maximum **row count**, not a percentage or differential-privacy budget. A budget overrun or an empty remaining population blocks the entire release. The `suppressed_rows` value on a blocked budget outcome describes the proposed suppression, not rows already written to a file. No file is written by this library.

The plan copies the input configuration arrays. It checks empty/duplicate headers, duplicate configured columns, missing QI/output columns, omitted output QI, blank QI values, ragged records, invalid k and negative suppression budgets. It preserves the source table. A successful result contains a serialized projection; failed results contain fixed reason codes and overall counters, without input headers, cells or partial CSV.

The routine counts **records**. It does not establish that the input contains distinct people. Repeated records for the same person can artificially increase k. Callers must ensure their population unit is appropriate. The routine does not infer QIs or remove a direct identifier that a caller explicitly selects for output. Undeclared background knowledge, sensitive attributes, free text and spreadsheet formulas remain outside this check.

## Two-release composition analysis

```moonbit
let before = linkage_snapshot(table_a, "local_subject_id", ["age_band"])
let after = linkage_snapshot(table_b, "local_subject_id", ["region"])
match (before, after) {
  (Some(a), Some(b)) => {
    let audit = audit_composition(a, b, 2)
    // Inspect audit.status() and its numeric counters internally.
  }
  _ => { /* invalid analysis input; do not treat as a passing result */ }
}
```

Snapshots require one distinct, nonblank stable local subject ID per row and exactly the same population on both sides. The API rejects duplicated subjects and mismatched populations, including same-sized populations with different members. Input order may differ. The subject ID column cannot also be a QI. Snapshot construction copies IDs and encoded tuples; later mutation of the original table does not define a new assessment.

For each person, the intersection of their two equivalence classes is the class of their **pair of group keys**. Pair-group counting obtains intersection sizes without enumerating every pair of records. The result reports people whose individual release class is below k and people whose intersection is below k. `allowed` means only that this declared two-release model did not find an intersection smaller than k. It is not authorization to publish real personal information or proof against all linkage attacks.

The four-person fixture is synthetic: age groups `{u1,u2}/{u3,u4}`, region groups `{u1,u3}/{u2,u4}`. Both individual partitions meet k=2; all four intersections have size 1. The tests independently count peers for 256 pairs of binary partitions and compare the result with the implementation. Stable subject IDs are **assessment-only inputs**, not anonymized output.

## Distinct l-diversity release

```moonbit
let plan = LDiversityPlan::new(["age_band"], ["age_band", "disease"], "disease", 2, 2, 2)
let outcome = plan.release(table)
// Inspect outcome.reason() and its numeric counters internally.
```

This module extends the single-release k-anonymity path with a **distinct l-diversity** condition on a declared sensitive column. A class is released only when it holds at least `k` records **and** at least `l` distinct values of the sensitive column; otherwise the whole class is suppressed, and the suppression budget applies to the union of both suppression reasons. The sensitive column drives the diversity check and does not need to appear in the output columns; it also does not need to be a quasi-identifier.

Cells are compared exactly, as in the single-release path: there is no implicit trim, case folding, numeric coercion or generalization. “Blank” means empty or composed only of Unicode White_Space characters; ASCII trim/normalization helpers do not rewrite cell contents. Blank quasi-identifier or sensitive values, ragged records, duplicate/missing/blank headers, an empty dataset, an invalid k, an l below 1, a negative budget, duplicate configured columns, an omitted output QI and a missing sensitive column all block the entire release with a fixed reason code. A successful result contains a serialized projection; failed results contain fixed reason codes and counters, without input headers, cells or partial CSV.

Distinct l-diversity only limits how narrow an inference can be **within this declared model**. It says nothing about entropy-based dominance inside a class (a class split 99/1 can still pass l=2), about recursive (c,l)-diversity, about t-closeness, or about any legal anonymization standard. It counts **records**, not distinct people; repeated records for one person can inflate both k and the apparent diversity. Undeclared background knowledge, additional sensitive attributes and free text remain outside this check, and transforming or adding columns after the check requires re-evaluation.

## Entropy l-diversity release

```moonbit
let plan = EntropyLDiversityPlan::new(["age_band"], ["age_band", "disease"], "disease", 2, 2, 2)
let outcome = plan.release(table)
// Inspect outcome.reason() and its numeric counters internally.
```

This module strengthens distinct l-diversity into **entropy l-diversity**. A class is released only when it holds at least `k` records **and** the Shannon entropy of its sensitive-value distribution is at least log2(l) bits; otherwise the whole class is suppressed, and the suppression budget applies to the union of both suppression reasons. The API surface mirrors `LDiversityPlan` (same plan fields, same `LDiversityOutcome`), so the two can be compared directly on one table.

MoonBit's `Double` exposes no logarithm and this package is dependency-free, so the entropy condition is decided through the exactly equivalent integer inequality n^n >= l^n * prod_i(n_i^n_i), where n is the class size and n_i the frequency of each distinct sensitive value. Both sides are computed with `BigInt` exponentiation by squaring, so the decision involves no floating point and no approximation. On a released outcome, `non_diverse_groups` counts classes that pass k but fail the entropy check, and `min_released_diversity` reports the smallest number of distinct sensitive values among released classes (entropy l-diversity guarantees this is at least l).

Entropy l-diversity subsumes distinct l-diversity at the same l (entropy >= log2(l) forces at least l distinct values) and additionally resists dominance inside a class (a 99/1 split fails l=2 despite two distinct values). Classes with fewer than l distinct values fail before the BigInt powers are built; remaining checks still grow with class size — n^n has about n*log10(n) digits — so very large classes incur BigInt cost. It still says nothing about recursive (c,l)-diversity, t-closeness, or any legal anonymization standard, and it counts **records**, not distinct people. There is no bounded-memory or streaming promise.

## Resource and confidentiality boundaries

The implementation stores encoded keys and per-record bookkeeping in memory. Its map operations avoid a quadratic pairwise intersection loop, but total cost still grows with record count, selected fields and string sizes. There is no streaming input, bounded-memory promise or cryptographic memory erasure. Parsed tables and snapshots may contain sensitive data and require ordinary access controls.

Reports omit literal subject IDs, headers, QI values and memberships. They still reveal aggregate population and suppression information, and should be restricted to internal reviewers. This is not a claim of zero information leakage. Transforming or adding columns after the check requires re-evaluation.

The library consumes an already parsed table. Existing `parse_csv` is permissive and is not a strict syntax-validation boundary. The new modules neither repair malformed CSV nor certify it as valid RFC 4180. No automatic generalization, differential privacy, recursive (c,l)-diversity, t-closeness, attribute-disclosure guarantee or composition of three or more releases is implemented; distinct l-diversity and entropy l-diversity are (see the sections above).

## Reproduction

```text
moon check --deny-warn
moon test --deny-warn
moon test --target wasm-gc --deny-warn
moon run examples/privacy_release
moon run examples/privacy_release --target wasm-gc
```

The CI workflow is configured to check, test, build and run the masking example plus the verified demos on wasm, wasm-gc and JS. Local results do not imply a successful remote CI run before the revision is pushed.

Local verification via `node scripts/validate.mjs` passes the current 110-test suite on wasm, wasm-gc and JS (105 tests at `eb46d13`). The matching feature-code commit `eb46d13` passed all three target jobs in [GitHub Actions run #65](https://github.com/1715404020/moonbit-hackathon/actions/runs/50792678090); the current head `65c0beb`, which adds the browser wasm demo, passed all three target jobs in [run #77](https://github.com/1715404020/moonbit-hackathon/actions/runs/52140390464). The entropy implementation also has direct tests for the non-power-of-two l=3 equality boundary, distributions below that threshold (including fewer than l distinct values), a 2:1:1 distribution, Unicode whitespace-only sensitive values, and a balanced 32-record class. A separate earlier Colab Linux x86-64 CPU verification with GCC 13.3.0 and the locked MoonBit release passed native check, build, all tests and the then-existing examples when the suite had 70 tests; it has not been re-run for the l-diversity additions. Windows native was not verified.

The historical baseline sources have now been formatted with the same official toolchain. `node scripts/validate.mjs --format-only` runs the real whole-repository `moon fmt --check`, rather than selecting a subset of files. Formatting changes are not counted as new project functionality.

For the complete local suite, use `node scripts/validate.mjs` (Node.js 22+). Use `--target wasm`, `--target wasm-gc` or `--target js` for one target; `--demo-only` verifies the executable output without running the full suite. Both flags can be combined. `--toolchain-only` checks installed versions without checking formats or executing tests. The script locates the project from its own path, honors a toolchain available on PATH and falls back to the standard MoonBit installation. It runs no install, publish or Git commands. Success is emitted only after command exit codes and the exact synthetic demo output are checked.

Every mode first verifies the expected moon/moonc/moonrun signatures in `toolchain.lock.json`. CI installs the fixed distribution and matching core `1.0.0-rc3+59b6157b9`, with the setup action pinned to a commit; it does not install `latest`. The local version guard checks binaries, not the complete contents of a potentially modified core library. Do not treat it as cryptographic attestation of the environment. Upgrades require updating the CI versions and lock file together and re-running the suite. The CI matrix covers wasm, wasm-gc and JS.

Additional direct-counting reference tests enumerate 243 possible assignments of five records to three values, k in 2/3/4 and budgets 0 through 5: 4,374 policy cases. They check retained row order and values, exact proposed suppression counts, number of small groups, minimum retained class size and absence of partial output on refusal. Snapshot tests also change the original table after construction and verify that existing snapshots remain unchanged. These are bounded tests, not a proof over arbitrary populations.
