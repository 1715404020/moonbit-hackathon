// Smoke test for the browser demo wasm module.
// Instantiates the *production* wasm-gc artifact (no imports) in Node and
// checks that the three canonical examples produce the same numbers as the
// CLI runs and that the k-anonymity output CSV matches examples/privacy_release.
//
// Usage: node scripts/web-smoke.mjs [path-to-webdemo.wasm]

import { readFileSync } from "node:fs";
import { resolve } from "node:path";

const wasmPath =
  process.argv[2] ??
  resolve("_build/wasm-gc/release/build/webdemo/webdemo.wasm");
const bytes = readFileSync(wasmPath);
const mod = new WebAssembly.Module(bytes);
const imports = WebAssembly.Module.imports(mod);
const exports = WebAssembly.Module.exports(mod).map((e) => e.name);

let failures = 0;
function check(label, actual, expected) {
  const ok = actual === expected;
  if (!ok) failures++;
  console.log(`${ok ? "PASS" : "FAIL"}  ${label}: ${JSON.stringify(actual)}${ok ? "" : ` (expected ${JSON.stringify(expected)})`}`);
}

if (imports.length !== 0) {
  console.error("FAIL wasm has imports:", imports);
  process.exit(1);
}
console.log(`wasm: ${bytes.length} bytes, 0 imports, exports: ${exports.join(", ")}`);

const instance = await WebAssembly.instantiate(mod, {});
const ex = instance.exports;
const enc = new TextEncoder();
const dec = new TextDecoder();

function call(name, request) {
  ex.web_reset();
  for (const ch of request) ex.web_push(ch.codePointAt(0));
  const rc = ex[name]();
  if (rc !== 0) throw new Error(`${name} returned ${rc}`);
  const len = ex.web_out_len();
  const out = new Uint8Array(len);
  for (let i = 0; i < len; i++) out[i] = ex.web_out_byte(i);
  return JSON.parse(dec.decode(out));
}

// --- k-anonymity: examples/privacy_release, cases 1 and 2 -----------------
const privacyCsv =
  "age,area,internal_note\n20,N,private-A\n20,N,private-B\n30,S,private-C";
const kAnon = call("web_run_kanon", JSON.stringify({
  csv: privacyCsv,
  quasi: ["age", "area"],
  output: ["age", "area"],
  k: 2,
  max_suppressed: 1,
}));
check("k-anon released status", kAnon.released.ok, true);
check("k-anon released report", kAnon.released.report,
  "status=released; input_rows=3; released_rows=2; suppressed_rows=1; small_groups=1; min_released_group=2");
check("k-anon released csv", kAnon.released.csv, "age,area\r\n20,N\r\n20,N");
check("k-anon blocked status", kAnon.blocked.ok, false);
check("k-anon blocked report", kAnon.blocked.report,
  "status=suppression_budget_exceeded; input_rows=3; released_rows=0; suppressed_rows=1; small_groups=1; min_released_group=0");
check("k-anon blocked csv is null", kAnon.blocked.csv, null);

// --- linkage composition: examples/privacy_release, case 3 ----------------
const comp = call("web_run_composition", JSON.stringify({
  left_csv: "id,age\nu1,20\nu2,20\nu3,30\nu4,30",
  right_csv: "id,area\nu4,S\nu2,S\nu1,N\nu3,N",
  left_quasi: ["age"],
  right_quasi: ["area"],
  k: 2,
}));
check("composition status", comp.audit.status, "intersection_below_k");
check("composition report", comp.audit.report,
  "status=intersection_below_k; subjects=4; individually_below_k=0; intersection_below_k=4; minimum_intersection=1");
check("composition subjects", comp.audit.subjects, 4);
check("composition minimum_intersection", comp.audit.minimum_intersection, 1);

// --- entropy l-diversity: examples/entropy_diversity, cases 1-3 -----------
const divCsv =
  "age,disease\n20,flu\n20,flu\n20,cold\n20,cold\n30,flu\n30,flu\n30,flu\n30,cold";
const div = call("web_run_diversity", JSON.stringify({
  csv: divCsv, quasi: ["age"], output: ["age", "disease"], sensitive: "disease", k: 2, l: 2,
}));
check("diversity distinct report", div.distinct.report,
  "status=released; input_rows=8; released_rows=8; suppressed_rows=0; small_groups=0; non_diverse_groups=0; min_released_group=4; min_released_diversity=2");
check("diversity entropy report", div.entropy.report,
  "status=released; input_rows=8; released_rows=4; suppressed_rows=4; small_groups=0; non_diverse_groups=1; min_released_group=4; min_released_diversity=2");
check("diversity entropy csv", div.entropy.csv,
  "age,disease\r\n20,flu\r\n20,flu\r\n20,cold\r\n20,cold");

const homo = call("web_run_diversity", JSON.stringify({
  csv: "age,disease\n20,flu\n20,flu\n20,flu\n20,flu",
  quasi: ["age"], output: ["age", "disease"], sensitive: "disease", k: 2, l: 2,
}));
check("diversity homogeneous status", homo.entropy.ok, false);
check("diversity homogeneous report", homo.entropy.report,
  "status=no_rows_remaining; input_rows=4; released_rows=0; suppressed_rows=4; small_groups=0; non_diverse_groups=1; min_released_group=0; min_released_diversity=0");

// --- selftest export -------------------------------------------------------
ex.web_reset();
ex.web_selftest();
check("selftest entropy report",
  dec.decode(Uint8Array.from({ length: ex.web_out_len() }, (_, i) => ex.web_out_byte(i))),
  "status=released; input_rows=8; released_rows=4; suppressed_rows=4; small_groups=0; non_diverse_groups=1; min_released_group=4; min_released_diversity=2");

console.log(failures === 0 ? "\nAll web-demo wasm smoke checks passed." : `\n${failures} check(s) failed.`);
process.exit(failures === 0 ? 0 : 1);
