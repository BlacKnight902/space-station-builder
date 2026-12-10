/* Builds the golden fixtures that the Godot implementation is compared against.
   Runs unchanged in Node (export_fixtures.cjs) and in a browser (export.html). */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.SSBFixtures = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  function commandLog(s) {
    return s.commands.map((c, i) => ({ tick: c.tick, issuer: 'player', type: c.type, args: JSON.parse(JSON.stringify(c.args)), seq: i }));
  }
  function stateOf(w) {
    return { format: w.format, foundation: w.foundation, environment: w.environment, civilization: w.civilization };
  }
  function summarize(SSB, w) {
    const persons = Object.keys(w.civilization.persons).sort().map((id) => {
      const p = w.civilization.persons[id];
      return { id, name: p.name, role: p.role, status: p.status, health: p.health, location: p.location, memories: p.memory.length, rel: p.rel };
    });
    const events = w.foundation.log.filter((e) => e.type !== 'person.moved')
      .map((e) => `${e.tick} ${e.id} ${e.type} ${e.place || '-'} ${e.subjects.join(',') || '-'} obs=${e.observers.length}`);
    return { persons, events };
  }

  function build(SSB, scen) {
    const { World, Foundation } = SSB;
    const files = {};
    const traces = [];
    for (const s of scen.scenarios) {
      for (const seed of s.seeds) {
        const w = World.create(seed);
        w.foundation.commandLog = commandLog(s);
        const hashes = [], checkpoints = {};
        while (w.foundation.tick < s.ticks) {
          World.tick(w);
          hashes.push(World.quickHash(w));
          if (scen.checkpoints.includes(w.foundation.tick)) checkpoints[w.foundation.tick] = World.fullHash(w);
        }
        traces.push({ scenario: s.name, seed, ticks: s.ticks, hashes, checkpoints, fullHash: World.fullHash(w), summary: summarize(SSB, w) });
        if (s.name === scen.saveAt.scenario && seed === scen.saveAt.seed) files[`state_${s.name}_${seed}_${s.ticks}.json`] = JSON.stringify(stateOf(w), null, 1);
      }
    }
    files['traces.json'] = JSON.stringify({ generator: 'reference/js/sim.js', formatVersion: SSB.FORMAT_VERSION, traces }, null, 1);

    const sa = scen.saveAt;
    const sc = scen.scenarios.find((x) => x.name === sa.scenario);
    const ws = World.create(sa.seed);
    ws.foundation.commandLog = commandLog(sc);
    World.run(ws, sa.tick);
    files[`save_${sa.scenario}_${sa.seed}_${String(sa.tick).padStart(4, '0')}.json`] = World.save(ws);

    const f = Foundation.create('slice-1');
    const rng = {};
    for (const name of Object.keys(f.rng).sort()) {
      rng[name] = { seedState: f.rng[name].s, values: [] };
      for (let i = 0; i < 16; i++) rng[name].values.push(Foundation.rand(f, name, 4294967296));
    }
    const strings = ['', 'a', 'slice-1:civ.panic', 'Hydroponics', 'Saanvi Rao'];
    const objects = [
      { b: 1, a: [true, false, null], c: { z: 'x', y: -3 } },
      { name: 'A "quoted" \\ name', list: [], obj: {} },
      { n: 4294967295, m: -2147483648, s: 'tab\tnew\nline' },
    ];
    files['primitives.json'] = JSON.stringify({
      rng,
      fnv: strings.map((s) => ({ input: s, hash: Foundation.fnv(s) })),
      canon: objects.map((o) => ({ input: o, canon: Foundation.canon(o), hash: Foundation.hash(o) })),
    }, null, 1);

    // Pass flags only: the evidence strings use toLocaleString, which varies by runtime locale.
    const checks = SSB.Checks.run('slice-1').results;
    const pass = {};
    for (const [id] of SSB.Checks.list) pass[id] = checks[id].pass;
    files['checks_js.json'] = JSON.stringify({ seed: 'slice-1', pass }, null, 1);
    return files;
  }

  return { build };
});
