/** Musical keys, scale formulas, and Mac keyboard mapping. */

export const NOTE_NAMES_SHARP = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"];
export const NOTE_NAMES_FLAT = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"];
export const FLAT_ROOTS = new Set([1, 3, 5, 8, 10]);

export const LETTER_TO_PC = {
  C: 0,
  D: 2,
  E: 4,
  F: 5,
  G: 7,
  A: 9,
  B: 11,
};

export const SCALES = {
  major: { label: "Major", intervals: [0, 2, 4, 5, 7, 9, 11] },
  minor: { label: "Minor", intervals: [0, 2, 3, 5, 7, 8, 10] },
  harmonicMinor: { label: "Harmonic Minor", intervals: [0, 2, 3, 5, 7, 8, 11] },
  melodicMinor: { label: "Melodic Minor", intervals: [0, 2, 3, 5, 7, 9, 11] },
  dorian: { label: "Dorian", intervals: [0, 2, 3, 5, 7, 9, 10] },
  phrygian: { label: "Phrygian", intervals: [0, 1, 3, 5, 7, 8, 10] },
  lydian: { label: "Lydian", intervals: [0, 2, 4, 6, 7, 9, 11] },
  mixolydian: { label: "Mixolydian", intervals: [0, 2, 4, 5, 7, 9, 10] },
  locrian: { label: "Locrian", intervals: [0, 1, 3, 5, 6, 8, 10] },
  majorPentatonic: { label: "Major Pentatonic", intervals: [0, 2, 4, 7, 9] },
  minorPentatonic: { label: "Minor Pentatonic", intervals: [0, 3, 5, 7, 10] },
  blues: { label: "Blues", intervals: [0, 3, 5, 6, 7, 10] },
  majorBlues: { label: "Major Blues", intervals: [0, 2, 3, 4, 7, 9] },
  chromatic: { label: "Chromatic", intervals: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11] },
  wholeTone: { label: "Whole Tone", intervals: [0, 2, 4, 6, 8, 10] },
  diminishedHW: { label: "Diminished (Half-Whole)", intervals: [0, 1, 3, 4, 6, 7, 9, 10] },
  diminishedWH: { label: "Diminished (Whole-Half)", intervals: [0, 2, 3, 5, 6, 8, 9, 11] },
  phrygianDominant: { label: "Phrygian Dominant", intervals: [0, 1, 4, 5, 7, 8, 10] },
  hungarianMinor: { label: "Hungarian Minor", intervals: [0, 2, 3, 6, 7, 8, 11] },
  doubleHarmonic: { label: "Double Harmonic", intervals: [0, 1, 4, 5, 7, 8, 11] },
  hirajoshi: { label: "Hirajoshi", intervals: [0, 2, 3, 7, 8] },
  inSen: { label: "In Sen", intervals: [0, 1, 5, 7, 10] },
  iwato: { label: "Iwato", intervals: [0, 1, 5, 6, 10] },
  prometheus: { label: "Prometheus", intervals: [0, 2, 4, 6, 9, 10] },
  tritone: { label: "Tritone", intervals: [0, 1, 4, 6, 7, 10] },
  augmented: { label: "Augmented", intervals: [0, 3, 4, 7, 8, 11] },
  bebopDominant: { label: "Bebop Dominant", intervals: [0, 2, 4, 5, 7, 9, 10, 11] },
  bebopMajor: { label: "Bebop Major", intervals: [0, 2, 4, 5, 7, 8, 9, 11] },
  enigmatic: { label: "Enigmatic", intervals: [0, 1, 4, 6, 8, 10, 11] },
  neapolitanMajor: { label: "Neapolitan Major", intervals: [0, 1, 3, 5, 7, 9, 11] },
  neapolitanMinor: { label: "Neapolitan Minor", intervals: [0, 1, 3, 5, 7, 8, 11] },
  persian: { label: "Persian", intervals: [0, 1, 4, 5, 6, 8, 11] },
  arabian: { label: "Arabian", intervals: [0, 1, 4, 5, 7, 8, 11] },
  spanishGypsy: { label: "Spanish Gypsy", intervals: [0, 1, 4, 5, 7, 8, 10] },
  romanianMinor: { label: "Romanian Minor", intervals: [0, 2, 3, 6, 7, 9, 10] },
  ukrainianDorian: { label: "Ukrainian Dorian", intervals: [0, 2, 3, 6, 7, 9, 10] },
  lydianDominant: { label: "Lydian Dominant", intervals: [0, 2, 4, 6, 7, 9, 10] },
  altered: { label: "Altered (Super Locrian)", intervals: [0, 1, 3, 4, 6, 8, 10] },
  mixolydianB6: { label: "Mixolydian ♭6", intervals: [0, 2, 4, 5, 7, 8, 10] },
  locrianNat2: { label: "Locrian ♮2", intervals: [0, 2, 3, 5, 6, 8, 10] },
  ionianAug: { label: "Ionian ♯5", intervals: [0, 2, 4, 5, 8, 9, 11] },
  dorianSharp4: { label: "Dorian ♯4", intervals: [0, 2, 3, 6, 7, 9, 10] },
  lydianAugmented: { label: "Lydian Augmented", intervals: [0, 2, 4, 6, 8, 9, 11] },
  egyptian: { label: "Egyptian", intervals: [0, 2, 5, 7, 10] },
  balinese: { label: "Balinese", intervals: [0, 1, 3, 7, 8] },
  oriental: { label: "Oriental", intervals: [0, 1, 4, 5, 6, 9, 10] },
  hindu: { label: "Hindu", intervals: [0, 2, 4, 5, 7, 8, 10] },
  kumoi: { label: "Kumoi", intervals: [0, 2, 3, 7, 9] },
  pelog: { label: "Pelog", intervals: [0, 1, 3, 7, 8] },
  chinese: { label: "Chinese", intervals: [0, 4, 6, 7, 11] },
  japanese: { label: "Japanese", intervals: [0, 1, 5, 7, 8] },
  yo: { label: "Yo", intervals: [0, 2, 5, 7, 9] },
  ritusen: { label: "Ritusen", intervals: [0, 2, 5, 7, 9] },
  prometheusNeapolitan: { label: "Neapolitan", intervals: [0, 1, 3, 5, 7, 9, 11] },
  leadingWholeTone: { label: "Leading Whole Tone", intervals: [0, 2, 4, 6, 8, 10, 11] },
  sixToneSymmetric: { label: "Six Tone Symmetric", intervals: [0, 1, 4, 5, 8, 9] },
  augmentedHeptatonic: { label: "Augmented Heptatonic", intervals: [0, 2, 3, 5, 6, 8, 9, 11] },
  locrianMajor: { label: "Locrian Major", intervals: [0, 2, 4, 5, 6, 8, 10] },
  halfDiminished: { label: "Half-Diminished", intervals: [0, 2, 3, 5, 6, 8, 10] },
  ultralocrian: { label: "Ultralocrian", intervals: [0, 1, 3, 4, 6, 8, 9] },
  superLocrian: { label: "Super Locrian", intervals: [0, 1, 3, 4, 6, 8, 10] },
  indian: { label: "Indian", intervals: [0, 1, 3, 4, 7, 8, 10] },
  javanese: { label: "Javanese", intervals: [0, 1, 3, 5, 7, 9, 10] },
  byzantine: { label: "Byzantine", intervals: [0, 1, 4, 5, 7, 8, 11] },
  hungarianMajor: { label: "Hungarian Major", intervals: [0, 3, 4, 6, 7, 9, 10] },
  enigmaticMinor: { label: "Enigmatic Minor", intervals: [0, 1, 3, 6, 8, 10, 11] },
  compositeBlues: { label: "Composite Blues", intervals: [0, 2, 3, 4, 5, 6, 7, 9, 10, 11] },
};

const LETTER_SHARP_NAME = {
  C: "C#",
  D: "D#",
  E: "E#",
  F: "F#",
  G: "G#",
  A: "A#",
  B: "B#",
};

export function pitchClassForLetter(letter, sharp) {
  const base = LETTER_TO_PC[letter];
  if (base === undefined) return null;
  return sharp ? (base + 1) % 12 : base;
}

export function displayRoot(letter, sharp) {
  return sharp ? LETTER_SHARP_NAME[letter] : letter;
}

export function keyFromLetter(letter, { sharp = false, minor = false } = {}) {
  const rootPc = pitchClassForLetter(letter, sharp);
  if (rootPc === null) return null;
  const scaleId = minor ? "minor" : "major";
  const rootName = displayRoot(letter, sharp);
  return makeKey(rootPc, scaleId, `${rootName} ${SCALES[scaleId].label}`, rootName);
}

export function makeKey(rootPc, scaleId, name, rootName) {
  const scale = SCALES[scaleId];
  const mask = scaleMask(rootPc, scale.intervals);
  return {
    id: `${rootPc}:${scaleId}`,
    name: name || `${rootName || NOTE_NAMES_SHARP[rootPc]} ${scale.label}`,
    rootPc,
    rootName: rootName || NOTE_NAMES_SHARP[rootPc],
    scaleId,
    scaleLabel: scale.label,
    intervals: scale.intervals.slice(),
    mask,
  };
}

export function scaleMask(rootPc, intervals) {
  const mask = new Array(12).fill(false);
  for (const interval of intervals) {
    mask[(rootPc + interval) % 12] = true;
  }
  return mask;
}

export function allCatalogKeys() {
  const keys = [];
  for (let pc = 0; pc < 12; pc++) {
    const rootName = NOTE_NAMES_SHARP[pc];
    for (const [scaleId, scale] of Object.entries(SCALES)) {
      keys.push(makeKey(pc, scaleId, `${rootName} ${scale.label}`, rootName));
    }
  }
  return keys;
}

export function groupedCatalog() {
  const groups = [
    { label: "Major", scaleIds: ["major"] },
    { label: "Minor", scaleIds: ["minor"] },
    {
      label: "More minor colours",
      scaleIds: ["harmonicMinor", "melodicMinor", "hungarianMinor", "neapolitanMinor", "romanianMinor"],
    },
    {
      label: "Church modes",
      scaleIds: ["dorian", "phrygian", "lydian", "mixolydian", "locrian"],
    },
    {
      label: "Pentatonic, blues, and folk",
      scaleIds: [
        "majorPentatonic",
        "minorPentatonic",
        "blues",
        "majorBlues",
        "egyptian",
        "yo",
        "ritusen",
        "hirajoshi",
        "inSen",
        "iwato",
        "kumoi",
        "japanese",
        "chinese",
        "balinese",
        "pelog",
      ],
    },
    {
      label: "Symmetric and jazz",
      scaleIds: [
        "chromatic",
        "wholeTone",
        "diminishedHW",
        "diminishedWH",
        "augmented",
        "bebopDominant",
        "bebopMajor",
        "altered",
        "lydianDominant",
        "prometheus",
        "tritone",
        "sixToneSymmetric",
        "leadingWholeTone",
        "compositeBlues",
      ],
    },
    {
      label: "World and harmonic colours",
      scaleIds: [
        "phrygianDominant",
        "doubleHarmonic",
        "persian",
        "arabian",
        "spanishGypsy",
        "byzantine",
        "oriental",
        "hindu",
        "hungarianMajor",
        "neapolitanMajor",
        "enigmatic",
        "enigmaticMinor",
        "ukrainianDorian",
        "mixolydianB6",
        "locrianNat2",
        "ionianAug",
        "dorianSharp4",
        "lydianAugmented",
        "javanese",
        "indian",
        "halfDiminished",
        "locrianMajor",
        "ultralocrian",
        "superLocrian",
        "augmentedHeptatonic",
        "prometheusNeapolitan",
      ],
    },
  ];

  return groups.map((group) => ({
    label: group.label,
    keys: group.scaleIds.flatMap((scaleId) =>
      Array.from({ length: 12 }, (_, pc) =>
        makeKey(pc, scaleId, `${NOTE_NAMES_SHARP[pc]} ${SCALES[scaleId].label}`, NOTE_NAMES_SHARP[pc])
      )
    ),
  }));
}

export function randomCatalogKey(rng = Math.random) {
  const keys = allCatalogKeys();
  return keys[Math.floor(rng() * keys.length)];
}

export function keyFromKeyboardEvent(event) {
  const letter = letterFromCode(event.code);
  if (event.altKey) {
    return { type: "random" };
  }
  if (!letter) return null;
  return {
    type: "letter",
    key: keyFromLetter(letter, { sharp: event.shiftKey, minor: event.ctrlKey }),
  };
}

export function letterFromCode(code) {
  if (!code || !code.startsWith("Key")) return null;
  const letter = code.slice(3);
  return LETTER_TO_PC[letter] === undefined ? null : letter;
}

export function midiToHz(midi) {
  return 440 * Math.pow(2, (midi - 69) / 12);
}

export function hzToMidi(hz) {
  return 69 + 12 * Math.log2(hz / 440);
}

export function nearestScaleMidi(midi, mask) {
  const rounded = Math.round(midi);
  let best = rounded;
  let bestDist = Infinity;
  for (let delta = -12; delta <= 12; delta++) {
    const candidate = rounded + delta;
    const pc = ((candidate % 12) + 12) % 12;
    if (!mask[pc]) continue;
    const dist = Math.abs(midi - candidate);
    if (dist < bestDist - 1e-9 || (Math.abs(dist - bestDist) < 1e-9 && Math.abs(candidate - midi) < Math.abs(best - midi))) {
      best = candidate;
      bestDist = dist;
    }
  }
  return best;
}

export function noteNameFromMidi(midi) {
  const rounded = Math.round(midi);
  const pc = ((rounded % 12) + 12) % 12;
  const octave = Math.floor(rounded / 12) - 1;
  return `${NOTE_NAMES_SHARP[pc]}${octave}`;
}
