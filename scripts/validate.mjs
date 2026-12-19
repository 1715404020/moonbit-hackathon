// Local/CI entry point. No installation, publication, deletion or Git mutations.
import { spawnSync } from 'node:child_process';
import { readFileSync, existsSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
let targets = ['wasm', 'wasm-gc', 'js'];
let formatOnly = false;
let demoOnly = false;
let toolchainOnly = false;
for (let i = 0; i < args.length; i++) {
  if (args[i] === '--target') {
    const target = args[++i];
    if (!['wasm', 'wasm-gc', 'js'].includes(target)) throw new Error('Expected --target wasm|wasm-gc|js');
    targets = [target];
  } else if (args[i] === '--format-only') {
    formatOnly = true;
  } else if (args[i] === '--demo-only') {
    demoOnly = true;
  } else if (args[i] === '--toolchain-only') {
    toolchainOnly = true;
  } else {
    throw new Error(`Unknown option: ${args[i]}`);
  }
}
if ([formatOnly, demoOnly, toolchainOnly].filter(Boolean).length > 1) {
  throw new Error('Choose only one of --format-only, --demo-only or --toolchain-only');
}
const suffix = process.platform === 'win32' ? '.exe' : '';
function executable(name) {
  // Prefer the toolchain selected by CI/PATH. Fall back to the standard local
  // installation when the Windows shell has not refreshed PATH after install.
  const probe = spawnSync(name + suffix, ['--help'], { cwd: root, stdio: 'ignore', timeout: 30000 });
  if (!probe.error && probe.status === 0) return name + suffix;
  const local = join(process.env.MOONBIT_HOME || process.env.MOON_HOME || join(homedir(), '.moon'), 'bin', name + suffix);
  if (existsSync(local)) return local;
  throw new Error(`${name} not found: install the official MoonBit toolchain or add its bin directory to PATH`);
}
const moon = executable('moon');
function run(command, commandArgs, capture = false) {
  const result = spawnSync(command, commandArgs, {
    cwd: root,
    encoding: 'utf8',
    stdio: capture ? ['ignore', 'pipe', 'inherit'] : 'inherit',
    timeout: 120000,
    maxBuffer: 16 * 1024 * 1024,
    windowsHide: true,
  });
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error(`${command} ${commandArgs.join(' ')} failed (exit ${result.status}, signal ${result.signal || 'none'})`);
  return result.stdout || '';
}
const normalize = text => text.replace(/\r\n/g, '\n');
function checkFormatting() {
  run(moon, ['fmt', '--check']);
  console.log('Whole-repository formatting verified');
}
function checkToolchain() {
  const lock = JSON.parse(readFileSync(join(root, 'toolchain.lock.json'), 'utf8'));
  const actual = normalize(run(moon, ['version', '--all'], true));
  const lines = actual.split('\n').map(line => line.trim());
  for (const expected of lock.expectedVersionLines) {
    if (!lines.some(line => line === expected || line.startsWith(expected + ' '))) {
      throw new Error(`Toolchain mismatch. Expected ${expected}. Install distribution ${lock.distribution}; do not silently validate with latest.\n${actual}`);
    }
  }
  console.log(`Locked MoonBit toolchain verified: ${lock.distribution}`);
}
function checkDemo(target) {
  const output = normalize(run(moon, ['run', 'examples/privacy_release', '--target', target], true));
  const expected = [
    '# 1. A rare joint group exceeds the suppression budget',
    'status=suppression_budget_exceeded; input_rows=3; released_rows=0; suppressed_rows=1; small_groups=1; min_released_group=0',
    'csv_present=false',
    '# 2. Allow one suppressed row; export only declared columns',
    'status=released; input_rows=3; released_rows=2; suppressed_rows=1; small_groups=1; min_released_group=2',
    'age,area', '20,N', '20,N',
    '# 3. Two individually 2-anonymous partitions intersect to singletons',
    'status=intersection_below_k; subjects=4; individually_below_k=0; intersection_below_k=4; minimum_intersection=1',
    '',
  ].join('\n');
  assert.equal(output, expected, `${target}: executable example no longer matches its verified output`);
  console.log(`Demonstration output verified: ${target}`);
}
function checkEntropyDemo(target) {
  const output = normalize(run(moon, ['run', 'examples/entropy_diversity', '--target', target], true));
  const expected = [
    '# 1. distinct l-diversity releases both groups (two distinct values each)',
    'status=released; input_rows=8; released_rows=8; suppressed_rows=0; small_groups=0; non_diverse_groups=0; min_released_group=4; min_released_diversity=2',
    'csv_present=true',
    '# 2. entropy l-diversity suppresses the dominated age=30 group (~0.81 bits < 1)',
    'status=released; input_rows=8; released_rows=4; suppressed_rows=4; small_groups=0; non_diverse_groups=1; min_released_group=4; min_released_diversity=2',
    'age,disease', '20,flu', '20,flu', '20,cold', '20,cold',
    '# 3. a homogeneous group fails entropy l-diversity entirely (0 bits)',
    'status=no_rows_remaining; input_rows=4; released_rows=0; suppressed_rows=4; small_groups=0; non_diverse_groups=1; min_released_group=0; min_released_diversity=0',
    'csv_present=false',
    '',
  ].join('\n');
  assert.equal(output, expected, `${target}: entropy example no longer matches its verified output`);
  console.log(`Entropy demonstration output verified: ${target}`);
}
checkToolchain();
if (!demoOnly && !toolchainOnly) checkFormatting();
if (!formatOnly && !toolchainOnly) {
  for (const target of targets) {
    if (!demoOnly) {
      run(moon, ['check', '--target', target, '--deny-warn']);
      run(moon, ['test', '--target', target, '--deny-warn']);
      run(moon, ['build', '--target', target]);
      run(moon, ['run', 'examples/masking', '--target', target], true);
      console.log(`Baseline masking example completed: ${target}`);
    }
    checkDemo(target);
    checkEntropyDemo(target);
  }
}
