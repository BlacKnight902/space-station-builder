#!/usr/bin/env node
/* Runs the ten architecture checks of the JavaScript reference headless.
   Usage: node reference/js/tools/run_checks.cjs [seed ...]   (default seed: slice-1) */
'use strict';
const SSB = require('../sim.js');
const seeds = process.argv.slice(2).length ? process.argv.slice(2) : ['slice-1'];
let failed = 0;
for (const seed of seeds) {
  const t0 = Date.now();
  const { results } = SSB.Checks.run(seed);
  console.log(`\nSeed ${seed} (${Date.now() - t0} ms)`);
  for (const [id, name] of SSB.Checks.list) {
    const r = results[id];
    if (!r.pass) failed++;
    console.log(`${r.pass ? 'PASS' : 'FAIL'}  ${name.padEnd(26)} ${r.evidence}`);
  }
}
console.log(failed ? `\n${failed} check(s) failed.` : '\nAll checks passed.');
process.exit(failed ? 1 : 0);
