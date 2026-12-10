#!/usr/bin/env node
/* Regenerates reference/fixtures from the JavaScript reference.
   Usage: node reference/js/tools/export_fixtures.cjs [--check]
   --check: compare with the committed fixtures and exit 1 on any difference (CI drift check). */
'use strict';
const fs = require('fs');
const path = require('path');
const SSB = require('../sim.js');
const { build } = require('./fixtures.js');

const root = path.resolve(__dirname, '..', '..');
const scen = JSON.parse(fs.readFileSync(path.join(root, 'scenarios', 'scenarios.json'), 'utf8'));
const outDir = path.join(root, 'fixtures');
const check = process.argv.includes('--check');
const files = build(SSB, scen);
let drift = 0;
for (const [name, content] of Object.entries(files)) {
  const p = path.join(outDir, name);
  if (check) {
    const old = fs.existsSync(p) ? fs.readFileSync(p, 'utf8') : null;
    if (old !== content) { drift++; console.log(`DRIFT ${name}`); } else console.log(`same  ${name}`);
  } else {
    fs.mkdirSync(outDir, { recursive: true });
    fs.writeFileSync(p, content);
    console.log(`wrote ${name} (${content.length} bytes)`);
  }
}
if (check && drift) { console.error(`${drift} fixture file(s) differ from the JavaScript reference.`); process.exit(1); }
