/* Space Station Builder: vertical slice simulation.
   Modules follow the architecture review: Foundation, Environment, Civilization, World.
   Environment and Civilization never reference each other; World passes snapshots between them.
   Plain data only, so the state saves as JSON and the code ports to GDScript class by class. */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.SSB = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';
  const FORMAT_VERSION = 1;
  const DAY = 1440; // 1 tick = 1 game minute
  const STREAMS = ['civ.panic', 'civ.perception', 'offstage.earth'];
  const MAJOR = { 'hull.breach': 1, 'person.died': 1, 'door.closed': 1, 'breach.repaired': 1, 'society.relocated': 1, 'crew.arrived': 1, 'office.assigned': 1 };

  function deepFreeze(o) {
    if (o && typeof o === 'object' && !Object.isFrozen(o)) { Object.freeze(o); for (const k of Object.keys(o)) deepFreeze(o[k]); }
    return o;
  }
  const clone = (o) => JSON.parse(JSON.stringify(o));

  /* ===================== Foundation ===================== */
  const Foundation = {
    fnv(str) {
      let h = 0x811c9dc5;
      for (let i = 0; i < str.length; i++) { h ^= str.charCodeAt(i); h = Math.imul(h, 0x01000193) >>> 0; }
      return h >>> 0;
    },
    canon(v) {
      if (Array.isArray(v)) return '[' + v.map(Foundation.canon).join(',') + ']';
      if (v && typeof v === 'object') return '{' + Object.keys(v).sort().map((k) => JSON.stringify(k) + ':' + Foundation.canon(v[k])).join(',') + '}';
      return JSON.stringify(v);
    },
    hash(v) { return Foundation.fnv(Foundation.canon(v)).toString(16).padStart(8, '0'); },
    create(seed) {
      const rng = {};
      for (const n of STREAMS) rng[n] = { s: Foundation.fnv(String(seed) + ':' + n) };
      return { seed: String(seed), tick: 0, rng, ids: { P: 0, E: 0, H: 0, I: 0 }, log: [], pending: [], commandLog: [] };
    },
    rand(f, name, n) {
      const st = f.rng[name];
      if (!st) throw new Error('Unknown RNG stream: ' + name);
      let t = (st.s = (st.s + 0x6d2b79f5) >>> 0);
      t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) % n;
    },
    mint(f, kind) { f.ids[kind] = (f.ids[kind] || 0) + 1; return kind + '-' + String(f.ids[kind]).padStart(4, '0'); },
    emit(f, ev) {
      const rec = { id: Foundation.mint(f, 'E'), tick: f.tick, type: ev.type, causes: ev.causes || [], subjects: ev.subjects || [], place: ev.place || null, truth: ev.truth || {}, observers: [] };
      f.pending.push(rec);
      return rec.id;
    },
    commit(f) { for (const e of f.pending) f.log.push(e); f.pending = []; },
    find(f, id) {
      if (!id) return null;
      const i = Number(id.slice(2)) - 1;
      if (f.log[i] && f.log[i].id === id) return f.log[i];
      return f.pending.find((e) => e.id === id) || null;
    },
  };

  /* ===================== Environment ===================== */
  const PROFILES = {
    'orbital-outpost': {
      name: 'Orbital outpost, low Earth orbit', gravity: 0, scrubber: 'C1x', power: 'C3', dock: 'C2',
      places: [
        { id: 'C1', name: 'Hydroponics', kind: 'work-bio' },
        { id: 'C2', name: 'Corridor hub', kind: 'work-eng' },
        { id: 'C3', name: 'Habitat and life support', kind: 'home' },
      ],
      doors: [{ id: 'D1', a: 'C1', b: 'C2' }, { id: 'D2', a: 'C2', b: 'C3' }],
    },
    'lunar-habitat': {
      name: 'Lunar surface habitat', gravity: 165, scrubber: 'L4', power: 'L2', dock: 'L2',
      places: [
        { id: 'L2', name: 'Workshop and suit room', kind: 'work-eng' },
        { id: 'L1', name: 'Greenhouse', kind: 'work-bio' },
        { id: 'L3', name: 'Commons', kind: 'hub' },
        { id: 'L4', name: 'Bunks and medbay', kind: 'home' },
      ],
      doors: [{ id: 'LD1', a: 'L2', b: 'L1' }, { id: 'LD2', a: 'L1', b: 'L3' }, { id: 'LD3', a: 'L3', b: 'L4' }],
    },
  };
  PROFILES['orbital-outpost'].scrubber = 'C3';

  const Env = {
    create(profileId) {
      const p = PROFILES[profileId];
      const env = { profile: profileId, gravity: p.gravity, places: {}, doors: {}, scrubber: { place: p.scrubber, capacity: 15, on: true }, power: { place: p.power, supply: 20, demand: 6 }, dock: p.dock, repairs: [], scheduled: [] };
      for (const pl of p.places) env.places[pl.id] = { id: pl.id, name: pl.name, kind: pl.kind, pressure: 1000, air: 10000, breach: null };
      for (const d of p.doors) env.doors[d.id] = { id: d.id, a: d.a, b: d.b, open: true };
      return env;
    },
    doorBetween(env, a, b) {
      for (const id of Object.keys(env.doors).sort()) { const d = env.doors[id]; if ((d.a === a && d.b === b) || (d.a === b && d.b === a)) return d; }
      return null;
    },
    region(env, start) {
      const seen = [start], queue = [start];
      while (queue.length) {
        const cur = queue.shift();
        for (const id of Object.keys(env.doors).sort()) {
          const d = env.doors[id];
          if (!d.open) continue;
          const nxt = d.a === cur ? d.b : d.b === cur ? d.a : null;
          if (nxt && !seen.includes(nxt)) { seen.push(nxt); queue.push(nxt); }
        }
      }
      return seen;
    },
    // actor: {kind:'player'} or {kind:'person', id, location}
    validate(env, cmd, actor) {
      const a = cmd.args || {};
      if (cmd.type === 'door') {
        const d = env.doors[a.door];
        if (!d) return { ok: false, reason: 'unknown-door' };
        if (d.open === !!a.open) return { ok: false, reason: a.open ? 'door-already-open' : 'door-already-closed' };
        if (actor.kind === 'person' && actor.location !== d.a && actor.location !== d.b) return { ok: false, reason: 'not-at-door' };
        return { ok: true };
      }
      if (cmd.type === 'move') {
        if (!env.places[a.to]) return { ok: false, reason: 'unknown-place' };
        const d = Env.doorBetween(env, actor.location, a.to);
        if (!d) return { ok: false, reason: 'not-adjacent' };
        if (!d.open) return { ok: false, reason: 'door-closed' };
        if (env.places[a.to].pressure < 600) return { ok: false, reason: 'place-not-enterable' };
        return { ok: true };
      }
      if (cmd.type === 'carry') {
        if (actor.location === a.targetAt) return { ok: true };
        const d = Env.doorBetween(env, actor.location, a.targetAt);
        if (!d) return { ok: false, reason: 'not-adjacent' };
        if (!d.open) return { ok: false, reason: 'door-closed' };
        return { ok: true };
      }
      if (cmd.type === 'repair') {
        const pl = env.places[a.place];
        if (!pl) return { ok: false, reason: 'unknown-place' };
        if (!pl.breach) return { ok: false, reason: 'no-breach' };
        if (pl.breach.patching) return { ok: false, reason: 'repair-in-progress' };
        if (actor.kind !== 'person') return { ok: false, reason: 'needs-crew' };
        const d = Env.doorBetween(env, actor.location, a.place);
        if (!d) return { ok: false, reason: 'not-adjacent' };
        if (d.open) return { ok: false, reason: 'door-open' };
        return { ok: true };
      }
      return { ok: false, reason: 'unknown-command' };
    },
    apply(env, cmd, actor, f, causes) {
      const a = cmd.args || {};
      if (cmd.type === 'door') { env.doors[a.door].open = !!a.open; return null; }
      if (cmd.type === 'repair') {
        const pl = env.places[a.place];
        pl.breach.patching = true;
        const id = Foundation.emit(f, { type: 'repair.started', place: a.place, subjects: [actor.id], causes: [pl.breach.event], truth: { by: actor.id, ticks: 600 } });
        env.repairs.push({ place: a.place, by: actor.id, progress: 0, needed: 600, event: id });
        return id;
      }
      return null;
    },
    step(env, occ, f) {
      const t = f.tick;
      for (const s of env.scheduled) {
        if (s.tick === t && s.type === 'breach' && env.places[s.place]) {
          const id = Foundation.emit(f, { type: 'hull.breach', place: s.place, truth: { rate: s.rate, cause: 'debris strike', scripted: true } });
          env.places[s.place].breach = { rate: s.rate, patching: false, event: id, lowEvent: null };
        }
      }
      const ids = Object.keys(env.places).sort();
      for (const id of ids) {
        const pl = env.places[id];
        if (!pl.breach || pl.pressure <= 0) continue;
        const rate = pl.breach.patching ? Math.floor((pl.breach.rate * 2) / 5) : pl.breach.rate;
        pl.pressure = Math.max(0, pl.pressure - Math.floor((pl.pressure * rate) / 10000) - 1);
      }
      for (const did of Object.keys(env.doors).sort()) {
        const d = env.doors[did];
        if (!d.open) continue;
        const A = env.places[d.a], B = env.places[d.b];
        const dp = Math.trunc((A.pressure - B.pressure) / 4);
        A.pressure -= dp; B.pressure += dp;
        const da = Math.trunc((A.air - B.air) / 8);
        A.air -= da; B.air += da;
      }
      const powered = env.power.supply >= env.power.demand;
      const done = [];
      for (const id of ids) {
        if (done.includes(id)) continue;
        const reg = Env.region(env, id);
        done.push(...reg);
        if (!powered || reg.some((r) => env.places[r].breach)) continue;
        for (const r of reg) env.places[r].pressure = Math.min(1000, env.places[r].pressure + 2);
      }
      for (const id of ids) env.places[id].air = Math.max(0, env.places[id].air - 3 * (occ.count[id] || 0));
      if (powered && env.scrubber.on && env.places[env.scrubber.place].pressure >= 500) {
        const reg = Env.region(env, env.scrubber.place).filter((r) => env.places[r].pressure >= 500);
        const add = Math.floor((env.scrubber.capacity * 4) / reg.length);
        for (const r of reg) env.places[r].air = Math.min(10000, env.places[r].air + add);
      }
      for (const id of ids) {
        const pl = env.places[id];
        if (pl.breach && !pl.breach.lowEvent && pl.pressure < 800) {
          pl.breach.lowEvent = Foundation.emit(f, { type: 'pressure.low', place: id, causes: [pl.breach.event], truth: { pressure: pl.pressure } });
        }
      }
      for (const r of env.repairs.slice()) {
        r.progress++;
        if (r.progress >= r.needed) {
          Foundation.emit(f, { type: 'breach.repaired', place: r.place, subjects: [r.by], causes: [r.event], truth: { by: r.by } });
          env.places[r.place].breach = null;
          env.repairs.splice(env.repairs.indexOf(r), 1);
        }
      }
    },
    conditions(env) {
      const places = {};
      for (const id of Object.keys(env.places).sort()) {
        const p = env.places[id];
        places[id] = {
          id, name: p.name, kind: p.kind, pressure: p.pressure, air: p.air, gravity: env.gravity,
          enterable: p.pressure >= 600, breach: !!p.breach, repairing: !!(p.breach && p.breach.patching),
          hazardEvent: p.breach ? p.breach.lowEvent || p.breach.event : null,
        };
      }
      const doors = {};
      for (const id of Object.keys(env.doors).sort()) doors[id] = { id, a: env.doors[id].a, b: env.doors[id].b, open: env.doors[id].open };
      return { profile: env.profile, profileName: PROFILES[env.profile].name, gravity: env.gravity, dock: env.dock, places, doors, alarm: Object.values(places).some((p) => p.breach) };
    },
  };

  /* ===================== Civilization ===================== */
  const CREW = [
    ['Amara Okafor', 'commander', 'work-eng'], ['Tomasz Wierzbicki', 'engineer', 'work-eng'], ['Lin Yue', 'engineer', 'work-eng'],
    ['Rafael Duarte', 'medic', 'home'], ['Saanvi Rao', 'botanist', 'work-bio'], ['Jonah Whitfield', 'scientist', 'work-bio'],
    ['Mireille Fontaine', 'technician', 'work-bio'], ['Kofi Mensah', 'scientist', 'work-eng'],
  ];
  const FIRST = ['Ada', 'Bram', 'Chiamaka', 'Dmitri', 'Elif', 'Farah', 'Goran', 'Hana', 'Ilse', 'Jun', 'Kaveh', 'Leila', 'Mateo', 'Noor', 'Oskar', 'Priya', 'Quinn', 'Rosa', 'Sefa', 'Tariq'];
  const LAST = ['Abara', 'Berg', 'Castillo', 'Dahl', 'Eze', 'Fujita', 'Gallo', 'Haddad', 'Ivanova', 'Jensen', 'Kim', 'Lund', 'Moreau', 'Nakamura', 'Osei', 'Petrov', 'Quist', 'Reyes', 'Sato', 'Tan'];
  const ROLE_WORK = { engineer: 'work-eng', technician: 'work-bio', botanist: 'work-bio', scientist: 'work-eng', medic: 'home', commander: 'work-eng' };

  const Civ = {
    create(f, cond) {
      const home = Object.values(cond.places).find((p) => p.kind === 'home').id;
      const civ = { persons: {}, households: {}, institutions: {}, offstage: {}, inbox: [], proposals: [], propSeq: 0 };
      const hh = Foundation.mint(f, 'H');
      civ.households[hh] = { id: hh, name: 'Bunk group A', members: [] };
      for (const [name, role, work] of CREW) {
        const id = Foundation.mint(f, 'P');
        civ.persons[id] = Civ.newPerson(id, name, role, work, hh, home);
        civ.households[hh].members.push(id);
      }
      const P = Object.keys(civ.persons);
      civ.persons[P[4]].rel[P[5]] = 30; civ.persons[P[5]].rel[P[4]] = 30;
      civ.persons[P[1]].rel[P[6]] = 10; civ.persons[P[6]].rel[P[1]] = 10;
      const inst = Foundation.mint(f, 'I');
      civ.institutions[inst] = {
        id: inst, name: 'Duty rota', kind: 'duty-rota',
        offices: { 'warden-D1': { id: 'warden-D1', title: 'Door warden, D1', door: 'D1', guards: 'C1', holder: P[1] } },
        rules: { closeBelowPressure: 750, maxWaitTicks: 45, reopenAbovePressure: 950 },
      };
      civ.offstage.earth = { name: 'Earth applicant pool', roles: { engineer: 300, technician: 200, botanist: 150, scientist: 250, medic: 100 }, drawn: 0 };
      return civ;
    },
    newPerson(id, name, role, work, hh, loc) {
      return { id, name, role, work, home: 'home', household: hh, location: loc, status: 'active', health: 100, freezeUntil: 0, nextMove: 0, exposedBy: null, exposedEvent: null, memory: [], rel: {}, aware: {} };
    },
    able(p) { return p.status === 'active' && p.health >= 30; },
    occupancy(civ) {
      const count = {}, ids = {};
      for (const id of Object.keys(civ.persons).sort()) {
        const p = civ.persons[id];
        if (p.status !== 'active') continue;
        count[p.location] = (count[p.location] || 0) + 1;
        (ids[p.location] = ids[p.location] || []).push(id);
      }
      return { count, ids };
    },
    validate(civ, cmd, tick) {
      const a = cmd.args || {};
      if (cmd.type === 'assign-office') {
        const inst = Object.values(civ.institutions).find((i) => i.offices[a.office]);
        if (!inst) return { ok: false, reason: 'unknown-office' };
        const h = civ.persons[a.holder];
        if (!h) return { ok: false, reason: 'unknown-person' };
        if (!Civ.able(h)) return { ok: false, reason: h.status === 'dead' ? 'actor-dead' : 'actor-incapacitated' };
        return { ok: true, actor: { kind: 'player' } };
      }
      const pid = cmd.issuer === 'player' ? a.person : cmd.issuer;
      if (pid === undefined && cmd.issuer === 'player') return { ok: true, actor: { kind: 'player' } };
      const p = civ.persons[pid];
      if (!p) return { ok: false, reason: 'unknown-person' };
      if (p.status === 'dead') return { ok: false, reason: 'actor-dead' };
      if (p.status !== 'active') return { ok: false, reason: 'actor-not-present' };
      if (p.health < 30) return { ok: false, reason: 'actor-incapacitated' };
      if (p.freezeUntil > tick) return { ok: false, reason: 'actor-frozen-in-panic' };
      if (cmd.type === 'carry') {
        const tg = civ.persons[a.target];
        if (!tg || tg.status !== 'active' || tg.health >= 30) return { ok: false, reason: 'target-not-incapacitated' };
        return { ok: true, actor: { kind: 'person', id: pid, location: p.location }, targetAt: tg.location };
      }
      return { ok: true, actor: { kind: 'person', id: pid, location: p.location } };
    },
    apply(civ, cmd, actor, tick) {
      const a = cmd.args || {};
      if (cmd.type === 'move') { const p = civ.persons[actor.id]; p.location = a.to; p.nextMove = tick + 5; }
      if (cmd.type === 'carry') { const p = civ.persons[actor.id]; civ.persons[a.target].location = p.location; p.nextMove = tick + 8; }
      if (cmd.type === 'assign-office') { for (const i of Object.values(civ.institutions)) if (i.offices[a.office]) i.offices[a.office].holder = a.holder; }
    },
    relocate(civ, mapping) { for (const id of Object.keys(civ.persons).sort()) { const p = civ.persons[id]; if (mapping[p.location]) p.location = mapping[p.location]; } },
    arrive(civ, f, poolId, count, dock) {
      const pool = civ.offstage[poolId], out = [];
      for (let k = 0; k < count; k++) {
        const roles = Object.keys(pool.roles).sort();
        const total = roles.reduce((s, r) => s + pool.roles[r], 0);
        let x = Foundation.rand(f, 'offstage.earth', total), role = roles[0];
        for (const r of roles) { if (x < pool.roles[r]) { role = r; break; } x -= pool.roles[r]; }
        pool.roles[role]--; pool.drawn++;
        const name = FIRST[Foundation.rand(f, 'offstage.earth', FIRST.length)] + ' ' + LAST[Foundation.rand(f, 'offstage.earth', LAST.length)];
        const id = Foundation.mint(f, 'P');
        const hh = Object.keys(civ.households).sort()[0];
        civ.persons[id] = Civ.newPerson(id, name, role, ROLE_WORK[role], hh, dock);
        civ.households[hh].members.push(id);
        out.push({ id, role });
      }
      return out;
    },
    neighbours(cond, place) {
      const out = [];
      for (const d of Object.values(cond.doors)) { if (d.a === place) out.push({ place: d.b, door: d }); if (d.b === place) out.push({ place: d.a, door: d }); }
      return out;
    },
    nextHop(cond, from, to, avoidBreach) {
      if (from === to) return null;
      const prev = { [from]: null }, queue = [from];
      while (queue.length) {
        const cur = queue.shift();
        if (cur === to) break;
        for (const n of Civ.neighbours(cond, cur)) {
          const pl = cond.places[n.place];
          if (!n.door.open || !pl.enterable || (avoidBreach && pl.breach && n.place !== to) || n.place in prev) continue;
          prev[n.place] = cur; queue.push(n.place);
        }
      }
      if (!(to in prev)) return null;
      let step = to;
      while (prev[step] !== from) step = prev[step];
      return step;
    },
    propose(civ, issuer, type, args) { civ.proposals.push({ issuer, type, args, seq: civ.propSeq++ }); },
    perceive(civ, ev, cond, f) {
      if (ev.type === 'person.moved') return;
      const major = !!MAJOR[ev.type];
      const near = ev.place ? Civ.neighbours(cond, ev.place).map((n) => n.place) : [];
      for (const id of Object.keys(civ.persons).sort()) {
        const p = civ.persons[id];
        if (p.status !== 'active' && !(ev.type === 'person.died' && ev.subjects.includes(id))) continue;
        if (ev.type === 'person.died' && ev.subjects.includes(id)) continue;
        let delay, conf;
        if (!ev.place || p.location === ev.place || ev.subjects.includes(id)) { delay = 0; conf = 100; }
        else if (near.includes(p.location)) { delay = 2 + Foundation.rand(f, 'civ.perception', 5); conf = 80; }
        else if (major) { delay = 8 + Foundation.rand(f, 'civ.perception', 5); conf = 60; }
        else continue;
        ev.observers.push({ person: id, delay, confidence: conf });
        civ.inbox.push({ person: id, event: ev.id, at: ev.tick + delay, confidence: conf });
      }
    },
    remember(civ, p, item, ev, f, tick) {
      p.memory.push({ event: ev.id, at: item.at, confidence: item.confidence });
      const bump = (k, v) => { p.rel[k] = Math.max(-100, Math.min(100, (p.rel[k] || 0) + v)); };
      if (ev.type === 'hull.breach') {
        p.aware[ev.id] = tick;
        if (item.confidence === 100 && Foundation.rand(f, 'civ.panic', 100) < 30) {
          p.freezeUntil = tick + 15 + Foundation.rand(f, 'civ.panic', 46);
          Foundation.emit(f, { type: 'person.froze', place: p.location, subjects: [p.id], causes: [ev.id], truth: { until: p.freezeUntil } });
        }
      }
      if (ev.type === 'door.closed' && ev.truth.by && ev.truth.by !== p.id) {
        const left = ev.truth.occupants || [];
        const friendInside = left.some((l) => (p.rel[l] || 0) >= 20);
        if (!ev.truth.breach) { /* routine door use changes nothing */ }
        else if (left.includes(p.id)) bump(ev.truth.by, -30);
        else if (friendInside) bump(ev.truth.by, -20);
        else if (left.length === 0) bump(ev.truth.by, 8);
        else bump(ev.truth.by, -3);
      }
      if (ev.type === 'person.carried') {
        const [carrier, target] = ev.subjects;
        if (p.id === target) bump(carrier, 40);
        else if (p.id !== carrier) bump(carrier, 5);
      }
    },
    step(civ, cond, f) {
      const tick = f.tick, tod = tick % DAY;
      const ids = Object.keys(civ.persons).sort();
      const due = civ.inbox.filter((i) => i.at <= tick);
      civ.inbox = civ.inbox.filter((i) => i.at > tick);
      for (const item of due) {
        const p = civ.persons[item.person];
        const ev = Foundation.find(f, item.event);
        if (p && ev && p.status === 'active') Civ.remember(civ, p, item, ev, f, tick);
      }
      for (const id of ids) {
        const p = civ.persons[id];
        if (p.status !== 'active') continue;
        const c = cond.places[p.location];
        if (!c) continue;
        const eff = Math.floor((c.pressure * c.air) / 10000);
        const dmg = eff < 450 ? 1 : eff < 650 && tick % 3 === 0 ? 1 : 0;
        if (!dmg) continue;
        if (p.exposedBy !== c.hazardEvent || !p.exposedEvent) {
          p.exposedBy = c.hazardEvent;
          p.exposedEvent = Foundation.emit(f, { type: 'person.exposed', place: p.location, subjects: [id], causes: c.hazardEvent ? [c.hazardEvent] : [], truth: { pressure: c.pressure, air: c.air } });
        }
        p.health = Math.max(0, p.health - dmg);
        if (p.health === 0) {
          p.status = 'dead';
          Foundation.emit(f, { type: 'person.died', place: p.location, subjects: [id], causes: [p.exposedEvent], truth: { cause: 'hypoxia' } });
        }
      }
      const inst = Object.values(civ.institutions)[0];
      const office = inst && inst.offices['warden-D1'];
      for (const id of ids) {
        const p = civ.persons[id];
        if (!Civ.able(p) || p.freezeUntil > tick) continue;
        const here = cond.places[p.location];
        if (!here) continue;
        const known = Object.keys(p.aware).sort();
        const knowsBreachAt = (pl) => cond.places[pl] && cond.places[pl].breach && known.some((e) => { const ev = Foundation.find(f, e); return ev && ev.place === pl; });
        const canMove = p.nextMove <= tick;
        const flee = () => {
          if (!canMove) return;
          const opts = Civ.neighbours(cond, p.location).filter((n) => n.door.open && cond.places[n.place].enterable && !cond.places[n.place].breach)
            .sort((x, y) => cond.places[y.place].pressure - cond.places[x.place].pressure || (x.place < y.place ? -1 : 1));
          if (opts.length) Civ.propose(civ, id, 'move', { to: opts[0].place });
        };
        // 1. a known breach right here: flee to the safest open neighbour
        if (here.breach && knowsBreachAt(p.location)) { flee(); continue; }
        // 2. door warden follows the rota's rules and holds the post
        const d = office && office.holder === id ? cond.doors[office.door] : null;
        const g = d ? cond.places[office.guards] : null;
        if (d && g) {
          const safeSide = d.a === office.guards ? d.b : d.a;
          if (g.breach && knowsBreachAt(office.guards)) {
            if (d.open) {
              if (p.location === safeSide) {
                const occ = ids.filter((o) => civ.persons[o].location === office.guards && Civ.able(civ.persons[o])).length;
                const firstKnew = Math.min(...known.filter((e) => { const ev = Foundation.find(f, e); return ev && ev.place === office.guards; }).map((e) => p.aware[e]));
                if (occ === 0 || g.pressure < inst.rules.closeBelowPressure || tick - firstKnew >= inst.rules.maxWaitTicks) Civ.propose(civ, id, 'door', { door: office.door, open: false });
                continue;
              }
              const hop = canMove && Civ.nextHop(cond, p.location, safeSide, true);
              if (hop) { Civ.propose(civ, id, 'move', { to: hop }); continue; }
            }
          } else if (!d.open && !g.breach && g.pressure >= inst.rules.reopenAbovePressure && (p.location === d.a || p.location === d.b)) {
            Civ.propose(civ, id, 'door', { door: office.door, open: true }); continue;
          }
        }
        // 3. low pressure during a known alarm: move somewhere safer
        if (cond.alarm && here.pressure < 800 && known.length) { flee(); continue; }
        // 3. engineers patch a contained breach from the safe side
        if (p.role === 'engineer' && !(office && office.holder === id)) {
          const target = Object.values(cond.places).find((pl) => pl.breach && !pl.repairing && knowsBreachAt(pl.id));
          if (target) {
            const n = Civ.neighbours(cond, target.id).find((x) => !x.door.open);
            if (n && p.location === n.place) { Civ.propose(civ, id, 'repair', { place: target.id }); continue; }
            if (n && canMove) { const hop = Civ.nextHop(cond, p.location, n.place, true); if (hop) { Civ.propose(civ, id, 'move', { to: hop }); continue; } }
          }
        }
        // 4. rescue an incapacitated colleague through an open door
        if (known.length && canMove && (p.role === 'medic' || ids.some((o) => (p.rel[o] || 0) >= 20))) {
          const victim = ids.find((o) => {
            const v = civ.persons[o];
            if (v.status !== 'active' || v.health >= 30 || o === id) return false;
            if (p.role !== 'medic' && (p.rel[o] || 0) < 20) return false;
            const n = Civ.neighbours(cond, p.location).find((x) => x.place === v.location);
            return n && n.door.open;
          });
          if (victim) { Civ.propose(civ, id, 'carry', { target: victim }); continue; }
        }
        // 5. routine: work by day, home at night; shelter in place during a known alarm
        if (cond.alarm && known.length) continue;
        if (!canMove) continue;
        const kind = tod >= 480 && tod < 960 ? p.work : p.home;
        const dest = Object.values(cond.places).find((pl) => pl.kind === kind) || Object.values(cond.places).find((pl) => pl.kind === 'home');
        const hop = Civ.nextHop(cond, p.location, dest.id, true);
        if (hop) Civ.propose(civ, id, 'move', { to: hop });
      }
    },
  };

  /* ===================== World (composition root) ===================== */
  const ENV_CMDS = { door: 1, move: 1, carry: 1, repair: 1 };
  const World = {
    create(seed) {
      const f = Foundation.create(seed);
      const env = Env.create('orbital-outpost');
      env.scheduled.push({ tick: 500, type: 'breach', place: 'C1', rate: 150 });
      const civ = Civ.create(f, Env.conditions(env));
      return { format: FORMAT_VERSION, foundation: f, environment: env, civilization: civ };
    },
    issue(w, type, args) {
      const f = w.foundation;
      f.commandLog = f.commandLog.filter((c) => c.tick <= f.tick);
      const c = { tick: f.tick + 1, issuer: 'player', type, args: clone(args || {}), seq: f.commandLog.length };
      f.commandLog.push(c);
      return c;
    },
    execute(w, c) {
      const f = w.foundation, civ = w.civilization;
      const a = c.args || {};
      const reject = (reason, subj) => { Foundation.emit(f, { type: 'command.rejected', subjects: subj || [], truth: { command: c.type, args: a, issuer: c.issuer, reason } }); return { ok: false, reason }; };
      if (c.type === 'relocate') {
        if (!PROFILES[a.profile]) return reject('unknown-profile');
        if (a.profile === w.environment.profile) return reject('already-there');
        const oldCond = Env.conditions(w.environment);
        const next = Env.create(a.profile);
        const mapping = {};
        const home = PROFILES[a.profile].places.find((p) => p.kind === 'home').id;
        for (const pl of Object.values(oldCond.places)) mapping[pl.id] = (PROFILES[a.profile].places.find((p) => p.kind === pl.kind) || { id: home }).id;
        w.environment = next;
        Civ.relocate(civ, mapping);
        Foundation.emit(f, { type: 'society.relocated', truth: { from: oldCond.profile, to: a.profile, mapping } });
        return { ok: true };
      }
      if (c.type === 'arrival') {
        const pool = civ.offstage[a.pool || 'earth'];
        if (!pool) return reject('unknown-pool');
        const n = a.count | 0;
        if (n < 1 || n > 10) return reject('bad-count');
        const out = Civ.arrive(civ, f, a.pool || 'earth', n, w.environment.dock);
        Foundation.emit(f, { type: 'crew.arrived', place: w.environment.dock, subjects: out.map((o) => o.id), truth: { pool: a.pool || 'earth', roles: out.map((o) => o.role) } });
        return { ok: true };
      }
      const cv = Civ.validate(civ, c, f.tick);
      if (!cv.ok) return reject(cv.reason, c.issuer !== 'player' ? [c.issuer] : a.person ? [a.person] : []);
      const actor = cv.actor;
      if (ENV_CMDS[c.type]) {
        const args = c.type === 'carry' ? Object.assign({}, a, { targetAt: cv.targetAt }) : a;
        const ev = Env.validate(w.environment, { type: c.type, args }, actor);
        if (!ev.ok) return reject(ev.reason, actor.id ? [actor.id] : []);
      }
      const by = actor.kind === 'player' ? 'player' : actor.id;
      if (c.type === 'door') {
        const d = w.environment.doors[a.door];
        const occ = Civ.occupancy(civ);
        const sealed = w.environment.places[d.a].breach ? d.a : w.environment.places[d.b].breach ? d.b : d.a;
        const pl = w.environment.places[sealed];
        Env.apply(w.environment, c, actor, f);
        Foundation.emit(f, {
          type: a.open ? 'door.opened' : 'door.closed', place: actor.kind === 'person' ? actor.location : sealed, subjects: actor.id ? [actor.id] : [],
          causes: pl.breach ? [pl.breach.lowEvent || pl.breach.event] : [],
          truth: { door: a.door, by, sealedPlace: sealed, occupants: a.open ? [] : (occ.ids[sealed] || []).slice(), breach: !!pl.breach },
        });
        return { ok: true };
      }
      if (c.type === 'repair') { Env.apply(w.environment, c, actor, f); return { ok: true }; }
      if (c.type === 'move') {
        Civ.apply(civ, c, actor, f.tick);
        Foundation.emit(f, { type: 'person.moved', place: a.to, subjects: [actor.id], truth: { from: actor.location, to: a.to, orderedBy: by } });
        return { ok: true };
      }
      if (c.type === 'carry') {
        Civ.apply(civ, c, actor, f.tick);
        Foundation.emit(f, { type: 'person.carried', place: actor.location, subjects: [actor.id, a.target], truth: { from: cv.targetAt, to: actor.location } });
        return { ok: true };
      }
      if (c.type === 'assign-office') {
        Civ.apply(civ, c, actor, f.tick);
        Foundation.emit(f, { type: 'office.assigned', subjects: [a.holder], truth: { office: a.office, holder: a.holder, by } });
        return { ok: true };
      }
      return reject('unknown-command');
    },
    tick(w) {
      const f = w.foundation, civ = w.civilization;
      f.tick++;
      const t = f.tick;
      const cmds = f.commandLog.filter((c) => c.tick === t).map((c) => Object.assign({}, c));
      for (const p of civ.proposals) cmds.push({ tick: t, issuer: p.issuer, type: p.type, args: p.args, seq: p.seq });
      civ.proposals = [];
      cmds.sort((x, y) => (x.issuer === 'player' ? 0 : 1) - (y.issuer === 'player' ? 0 : 1) || (x.issuer < y.issuer ? -1 : x.issuer > y.issuer ? 1 : 0) || x.seq - y.seq);
      const results = [];
      for (const c of cmds) results.push({ command: c, result: World.execute(w, c) });
      Env.step(w.environment, deepFreeze(Civ.occupancy(civ)), f);
      const cond = deepFreeze(Env.conditions(w.environment));
      Civ.step(civ, cond, f);
      for (const ev of f.pending) Civ.perceive(civ, ev, cond, f);
      Foundation.commit(f);
      return results;
    },
    run(w, toTick, onTick) { while (w.foundation.tick < toTick) { World.tick(w); if (onTick) onTick(w); } return w; },
    conditions(w) { return Env.conditions(w.environment); },
    quickHash(w) {
      const f = w.foundation;
      return Foundation.hash({ t: f.tick, rng: f.rng, ids: f.ids, n: f.log.length, last: f.log.length ? f.log[f.log.length - 1] : null, env: w.environment, civ: w.civilization });
    },
    fullHash(w) { return Foundation.hash({ format: w.format, foundation: w.foundation, environment: w.environment, civilization: w.civilization }); },
    save(w) { return JSON.stringify({ format: FORMAT_VERSION, savedAtTick: w.foundation.tick, state: { format: w.format, foundation: w.foundation, environment: w.environment, civilization: w.civilization } }); },
    load(json) {
      const data = JSON.parse(json);
      if (data.format !== FORMAT_VERSION) throw new Error('Save format ' + data.format + ' is not supported by this build (expects ' + FORMAT_VERSION + ').');
      return data.state;
    },
    replayTo(seed, commandLog, tick) {
      const w = World.create(seed);
      w.foundation.commandLog = clone(commandLog);
      return World.run(w, tick);
    },
  };

  /* ===================== Architecture checks ===================== */
  const SCRIPT = [
    { tick: 640, type: 'arrival', args: { pool: 'earth', count: 2 } },
    { tick: 1900, type: 'door', args: { door: 'D2', open: false } },
    { tick: 1950, type: 'door', args: { door: 'D2', open: true } },
  ];
  function scripted(seed) {
    const w = World.create(seed);
    w.foundation.commandLog = SCRIPT.map((c, i) => ({ tick: c.tick, issuer: 'player', type: c.type, args: clone(c.args), seq: i }));
    return w;
  }
  function chainDepth(f, id) {
    let depth = 0, cur = Foundation.find(f, id);
    while (cur && cur.causes.length && depth < 50) { cur = Foundation.find(f, cur.causes[0]); depth++; }
    return { depth, root: cur };
  }
  const Checks = {
    END: 2000,
    list: [
      ['replay', 'Deterministic replay', 'Run 2,000 ticks twice from the same seed and command log'],
      ['saveload', 'Save/load continuity', 'Save at tick 520 mid-breach, load, run to 2,000; compare with an unbroken run'],
      ['format', 'Save format versioning', 'Load a save stamped with a future format version'],
      ['owner', 'Single owner', 'Scan module sources for cross-imports; try writing into a frozen snapshot'],
      ['commands', 'Command validation', 'Propose 7 invalid commands at tick 560'],
      ['causal', 'Causal trace', 'Seal D1 on the crew at tick 502, then walk every exposure and death back to its root'],
      ['knowledge', 'Knowledge integrity', 'Check every memory against the event log'],
      ['identity', 'Identity stability', 'Compare ids, relationships and memories across save/load and relocation'],
      ['transition', 'Environment transition', 'Relocate the society to the lunar habitat profile'],
      ['offstage', 'Offstage consistency', 'Draw 60 arrivals from the Earth pool, with a save after 30'],
    ],
    run(seed) {
      const R = {};
      const ok = (id, pass, evidence) => { R[id] = { pass, evidence }; };
      // replay
      const h1 = [], h2 = [];
      const A = World.run(scripted(seed), Checks.END, (w) => h1.push(World.quickHash(w)));
      World.run(scripted(seed), Checks.END, (w) => h2.push(World.quickHash(w)));
      const same = h1.filter((h, i) => h === h2[i]).length;
      ok('replay', same === h1.length && h1.length === Checks.END, `${same.toLocaleString()} of ${h1.length.toLocaleString()} tick hashes match; final ${h1[h1.length - 1]}`);
      // save/load
      const B = World.run(scripted(seed), 520);
      const json = World.save(B);
      const C = World.load(json);
      const rngSame = Foundation.hash(C.foundation.rng) === Foundation.hash(B.foundation.rng);
      const hc = [];
      World.run(C, Checks.END, (w) => hc.push(World.quickHash(w)));
      const tail = h1.slice(520);
      const match = hc.filter((h, i) => h === tail[i]).length;
      ok('saveload', rngSame && match === tail.length && World.fullHash(C) === World.fullHash(A), `${match.toLocaleString()} of ${tail.length.toLocaleString()} hashes match after load; ${Object.keys(C.foundation.rng).length} RNG streams restored; save ${(json.length / 1024).toFixed(0)} KB`);
      // format
      let msg = '';
      try { World.load(JSON.stringify({ format: FORMAT_VERSION + 1, state: {} })); } catch (e) { msg = e.message; }
      ok('format', !!msg, msg ? `Refused with: "${msg}"` : 'Loaded a save it cannot read');
      // owner
      const envSrc = Object.values(Env).map(String).join('\n'), civSrc = Object.values(Civ).map(String).join('\n');
      const envBad = /civilization|persons|Civ\./.test(envSrc), civBad = /environment|Env\./.test(civSrc);
      let frozenHeld = false;
      try { const snap = deepFreeze(Env.conditions(A.environment)); snap.places.C1.pressure = 0; } catch (e) { frozenHeld = true; }
      ok('owner', !envBad && !civBad && frozenHeld, `Environment references Civilization: ${envBad ? 'yes' : 'no'}; Civilization references Environment: ${civBad ? 'yes' : 'no'}; write into snapshot ${frozenHeld ? 'refused' : 'allowed'}`);
      // commands
      const D = World.run(scripted(seed), 560);
      const pids = Object.keys(D.civilization.persons).sort();
      const before = Foundation.hash({ env: D.environment, civ: D.civilization });
      const inC3 = pids.find((p) => D.civilization.persons[p].location === 'C3' && Civ.able(D.civilization.persons[p])) || pids[0];
      const bad = [
        { issuer: inC3, type: 'move', args: { to: 'C1' }, want: 'not-adjacent' },
        { issuer: inC3, type: 'door', args: { door: 'D1', open: !D.environment.doors.D1.open }, want: 'not-at-door' },
        { issuer: 'player', type: 'door', args: { door: 'D2', open: true }, want: 'door-already-open' },
        { issuer: inC3, type: 'carry', args: { target: inC3 }, want: 'target-not-incapacitated' },
        { issuer: inC3, type: 'repair', args: { place: 'C3' }, want: 'no-breach' },
        { issuer: 'player', type: 'move', args: { person: inC3, to: 'C9' }, want: 'unknown-place' },
        { issuer: 'P-0999', type: 'move', args: { to: 'C2' }, want: 'unknown-person' },
      ];
      const n0 = D.foundation.pending.length;
      const got = bad.map((b) => World.execute(D, { tick: D.foundation.tick, issuer: b.issuer, type: b.type, args: b.args, seq: 0 }));
      const rec = D.foundation.pending.slice(n0).filter((e) => e.type === 'command.rejected').length;
      const right = got.filter((g, i) => !g.ok && g.reason === bad[i].want).length;
      const after = Foundation.hash({ env: D.environment, civ: D.civilization });
      ok('commands', right === bad.length && rec === bad.length && before === after, `${right} of ${bad.length} rejected with the expected reason; ${rec} rejections recorded; state ${before === after ? 'unchanged' : 'CHANGED'}`);
      // causal
      const X = scripted(seed);
      X.foundation.commandLog.push({ tick: 502, issuer: 'player', type: 'door', args: { door: 'D1', open: false }, seq: 99 });
      World.run(X, Checks.END);
      const tr = X.foundation.log.filter((e) => e.type === 'person.died' || e.type === 'person.exposed');
      const chains = tr.map((e) => chainDepth(X.foundation, e.id));
      const good = chains.filter((c) => c.depth <= 10 && c.root && (c.root.type === 'hull.breach' || c.root.type === 'command.rejected')).length;
      const deaths = tr.filter((e) => e.type === 'person.died').length;
      ok('causal', tr.length > 0 && good === tr.length, `${tr.length} exposures and deaths (${deaths} deaths) all reach a root; longest chain ${Math.max(0, ...chains.map((c) => c.depth))} steps`);
      // knowledge
      let mems = 0, valid = 0;
      for (const p of Object.values(A.civilization.persons)) for (const m of p.memory) {
        mems++;
        const ev = Foundation.find(A.foundation, m.event);
        const o = ev && ev.observers.find((x) => x.person === p.id);
        if (o && m.at === ev.tick + o.delay && m.at <= A.foundation.tick && m.confidence === o.confidence) valid++;
      }
      ok('knowledge', mems > 0 && valid === mems, `${valid} of ${mems} memories cite an event that lists that person as an observer, at the right delay`);
      // identity + transition
      const snap = (w) => Object.keys(w.civilization.persons).sort().map((id) => { const p = w.civilization.persons[id]; return { id, name: p.name, status: p.status, rel: p.rel, mem: p.memory.map((m) => m.event) }; });
      const s0 = snap(A);
      const E = World.load(World.save(A));
      World.issue(E, 'relocate', { profile: 'lunar-habitat' });
      World.tick(E);
      const s1 = snap(E);
      const allIds = s1.map((x) => x.id);
      const sameIdentity = s0.length === s1.length && s0.every((p, i) => p.id === s1[i].id && p.name === s1[i].name && p.status === s1[i].status && Foundation.hash(p.rel) === Foundation.hash(s1[i].rel) && p.mem.every((m, k) => s1[i].mem[k] === m));
      const noDupes = new Set(allIds).size === allIds.length;
      const relOk = s1.every((p) => Object.keys(p.rel).every((k) => k === 'player' || allIds.includes(k)));
      ok('identity', sameIdentity && noDupes && relOk, `${s1.length} people: ids, names, relationships and memories unchanged after save, load and relocation; ${noDupes ? 'no' : 'DUPLICATE'} duplicate ids`);
      const cond = Env.conditions(E.environment);
      const located = Object.values(E.civilization.persons).every((p) => !!cond.places[p.location]);
      ok('transition', cond.profile === 'lunar-habitat' && cond.gravity === 165 && located && sameIdentity, `Now on ${cond.profileName}, gravity ${(cond.gravity / 1000).toFixed(3)} g; ${located ? 'every person placed in a lunar compartment' : 'SOME PEOPLE UNPLACED'}`);
      // offstage
      const F = World.create(seed);
      for (let i = 0; i < 3; i++) World.execute(F, { tick: 0, issuer: 'player', type: 'arrival', args: { pool: 'earth', count: 10 }, seq: i });
      const G = World.load(World.save(F));
      const drawMore = (w) => { for (let i = 0; i < 3; i++) World.execute(w, { tick: 0, issuer: 'player', type: 'arrival', args: { pool: 'earth', count: 10 }, seq: i }); return Object.keys(w.civilization.persons).sort().map((id) => id + w.civilization.persons[id].role).join(); };
      const same30 = drawMore(F) === drawMore(G);
      const start = { engineer: 300, technician: 200, botanist: 150, scientist: 250, medic: 100 };
      const arrived = Object.values(F.civilization.persons).slice(8);
      const counts = {};
      for (const p of arrived) counts[p.role] = (counts[p.role] || 0) + 1;
      const worst = Math.max(...Object.keys(start).map((r) => Math.abs((counts[r] || 0) - (60 * start[r]) / 1000)));
      const poolOk = Object.keys(start).every((r) => F.civilization.offstage.earth.roles[r] === start[r] - (counts[r] || 0));
      ok('offstage', same30 && poolOk && worst <= 8, `60 arrivals; largest gap from the pool's mix ${worst.toFixed(1)} people; pool counts ${poolOk ? 'match' : 'DO NOT match'} draws; ${same30 ? 'identical' : 'DIFFERENT'} draws after save/load`);
      return { results: R, world: A };
    },
  };

  return { FORMAT_VERSION, DAY, PROFILES, Foundation, Env, Civ, World, Checks, deepFreeze, clone };
});
