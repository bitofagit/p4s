import assert from "node:assert/strict";
import { yinDetect, makeSine } from "./dsp.js";
import {
  allCatalogKeys,
  groupedCatalog,
  keyFromLetter,
  keyFromKeyboardEvent,
  nearestScaleMidi,
  hzToMidi,
  randomCatalogKey,
} from "./scales.js";

function keyEvent({ code, shiftKey = false, ctrlKey = false, altKey = false }) {
  return { code, shiftKey, ctrlKey, altKey };
}

assert.equal(keyFromLetter("A").name, "A Major");
assert.equal(keyFromLetter("C", { sharp: true }).name, "C# Major");
assert.equal(keyFromLetter("E", { minor: true }).name, "E Minor");
assert.equal(keyFromLetter("F", { sharp: true, minor: true }).name, "F# Minor");
assert.equal(keyFromLetter("B", { sharp: true }).name, "B# Major");
assert.equal(keyFromLetter("B", { sharp: true }).rootPc, 0);

assert.equal(keyFromKeyboardEvent(keyEvent({ code: "KeyG" })).key.name, "G Major");
assert.equal(keyFromKeyboardEvent(keyEvent({ code: "KeyG", shiftKey: true })).key.name, "G# Major");
assert.equal(keyFromKeyboardEvent(keyEvent({ code: "KeyD", ctrlKey: true })).key.name, "D Minor");
assert.equal(keyFromKeyboardEvent(keyEvent({ code: "KeyD", shiftKey: true, ctrlKey: true })).key.name, "D# Minor");
assert.equal(keyFromKeyboardEvent(keyEvent({ code: "KeyA", altKey: true })).type, "random");
assert.equal(keyFromKeyboardEvent(keyEvent({ code: "AltLeft", altKey: true })).type, "random");

const aMajor = keyFromLetter("A");
assert.equal(nearestScaleMidi(hzToMidi(440), aMajor.mask), 69);
assert.equal(nearestScaleMidi(hzToMidi(466), aMajor.mask), 69); // A# pulls to A in A major
assert.equal(nearestScaleMidi(hzToMidi(494), aMajor.mask), 71); // B stays B

const catalog = allCatalogKeys();
assert.ok(catalog.length > 400, `expected a long key list, got ${catalog.length}`);
assert.equal(groupedCatalog().flatMap((g) => g.keys).length, catalog.length);

const seen = new Set();
for (let i = 0; i < 40; i++) seen.add(randomCatalogKey(() => i / 40).id);
assert.ok(seen.size > 10);

for (const hz of [110, 196, 261.63, 440, 523.25]) {
  const buf = makeSine(hz, 12000, 1024);
  const det = yinDetect(buf, 12000);
  assert.ok(det.hz > 0, `no pitch for ${hz}`);
  assert.ok(Math.abs(det.hz - hz) / hz < 0.03, `YIN ${det.hz} vs ${hz}`);
}

console.log(`ok — ${catalog.length} keys, keyboard map, scale snap, YIN`);
