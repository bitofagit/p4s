import {
  NOTE_NAMES_SHARP,
  NOTE_NAMES_FLAT,
  FLAT_ROOTS,
  allCatalogKeys,
  groupedCatalog,
  keyFromLetter,
  letterFromCode,
  makeKey,
  noteNameFromMidi,
  hzToMidi,
  randomCatalogKey,
} from "./scales.js";

const els = {
  status: document.getElementById("status"),
  keyName: document.getElementById("keyName"),
  scaleNotes: document.getElementById("scaleNotes"),
  sungNote: document.getElementById("sungNote"),
  tunedNote: document.getElementById("tunedNote"),
  inMeter: document.getElementById("inMeter"),
  outMeter: document.getElementById("outMeter"),
  startBtn: document.getElementById("startBtn"),
  stopBtn: document.getElementById("stopBtn"),
  keySelect: document.getElementById("keySelect"),
  letterPads: document.getElementById("letterPads"),
  modChips: document.getElementById("modChips"),
  retune: document.getElementById("retune"),
  amount: document.getElementById("amount"),
  mix: document.getElementById("mix"),
  gate: document.getElementById("gate"),
  volume: document.getElementById("volume"),
  speakersMode: document.getElementById("speakersMode"),
  bypass: document.getElementById("bypass"),
  feedbackHint: document.getElementById("feedbackHint"),
};

const catalog = allCatalogKeys();
let currentKey = makeKey(0, "major", "C Major", "C");
let audio = null;

function fillDropdown() {
  els.keySelect.innerHTML = "";
  for (const group of groupedCatalog()) {
    const optgroup = document.createElement("optgroup");
    optgroup.label = group.label;
    for (const key of group.keys) {
      const option = document.createElement("option");
      option.value = key.id;
      option.textContent = key.name;
      optgroup.appendChild(option);
    }
    els.keySelect.appendChild(optgroup);
  }
}

function notesInKey(key) {
  const names = FLAT_ROOTS.has(key.rootPc) || key.rootName.includes("b") ? NOTE_NAMES_FLAT : NOTE_NAMES_SHARP;
  return key.intervals.map((interval) => names[(key.rootPc + interval) % 12]).join(" ");
}

function activeLetterForKey(key) {
  if (key.rootName === "B#") return "B";
  if (key.rootName === "E#") return "E";
  if (key.rootName.startsWith("B") && key.rootPc === 10) return "B";
  const sharpName = NOTE_NAMES_SHARP[key.rootPc];
  const flatName = NOTE_NAMES_FLAT[key.rootPc];
  return (sharpName[0] || flatName[0]);
}

function setMeter(el, value) {
  el.style.width = `${Math.max(0, Math.min(100, value * 100))}%`;
}

function applyKey(key, source) {
  currentKey = key;
  els.keyName.textContent = key.name;
  els.scaleNotes.textContent = notesInKey(key);
  els.keySelect.value = key.id;
  const activeLetter = activeLetterForKey(key);
  for (const btn of els.letterPads.querySelectorAll("button")) {
    btn.classList.toggle("active", btn.dataset.letter === activeLetter);
  }
  if (audio?.node) audio.node.port.postMessage({ mask: key.mask });
  if (source) els.status.textContent = `${key.name} selected from ${source}.`;
}

function sendParams() {
  if (!audio?.node) return;
  audio.node.port.postMessage({
    retune: Number(els.retune.value),
    amount: Number(els.amount.value),
    mix: Number(els.mix.value),
    gate: Number(els.gate.value),
    speakersMode: els.speakersMode.checked,
    bypass: els.bypass.checked,
    mask: currentKey.mask,
  });
  if (audio.gain) audio.gain.gain.value = Number(els.volume.value);
}

async function openMacMic() {
  if (!navigator.mediaDevices?.getUserMedia) {
    throw new Error("This browser cannot use the microphone. Open the page from localhost in Safari or Chrome.");
  }
  const attempts = [
    { echoCancellation: true, autoGainControl: true, noiseSuppression: false },
    { echoCancellation: true, autoGainControl: true },
    true,
  ];
  let lastError = null;
  for (const audio of attempts) {
    try {
      return await navigator.mediaDevices.getUserMedia({ audio, video: false });
    } catch (err) {
      lastError = err;
    }
  }
  throw lastError;
}

async function start() {
  if (audio) return;
  els.status.textContent = "Asking for the MacBook microphone…";
  const stream = await openMacMic();

  const AudioCtx = window.AudioContext || window.webkitAudioContext;
  const ctx = new AudioCtx({ latencyHint: "interactive" });
  if (ctx.state === "suspended") await ctx.resume();
  await ctx.audioWorklet.addModule("pitch-worklet.js");
  const source = ctx.createMediaStreamSource(stream);
  const node = new AudioWorkletNode(ctx, "autotune-processor", {
    numberOfInputs: 1,
    numberOfOutputs: 1,
    outputChannelCount: [1],
  });
  const gain = ctx.createGain();
  gain.gain.value = Number(els.volume.value);

  source.connect(node);
  node.connect(gain);
  gain.connect(ctx.destination);

  node.port.onmessage = (event) => {
    const data = event.data;
    setMeter(els.inMeter, Math.min(1, data.inRms * 4));
    setMeter(els.outMeter, Math.min(1, data.outRms * 4));
    if (data.detectedHz > 0 && data.confidence > 0.55) {
      els.sungNote.textContent = noteNameFromMidi(hzToMidi(data.detectedHz));
      els.tunedNote.textContent = data.targetHz ? noteNameFromMidi(hzToMidi(data.targetHz)) : "—";
    } else {
      els.sungNote.textContent = "—";
      els.tunedNote.textContent = "—";
    }
    if (data.inRms > 0.01 && data.outRms < 0.01) {
      els.feedbackHint.textContent = "Mic is hearing you, but the speakers are still quiet. Raise Volume.";
    }
  };

  audio = { ctx, stream, source, node, gain };
  sendParams();
  els.startBtn.disabled = true;
  els.stopBtn.disabled = false;
  const track = stream.getAudioTracks()[0];
  const settings = track.getSettings ? track.getSettings() : {};
  const aec = settings.echoCancellation === false ? "off" : "on";
  els.status.textContent = `Live on ${track.label || "microphone"}. Echo cancel ${aec}. Sing into the MacBook.`;
}

function stop() {
  if (!audio) return;
  audio.stream.getTracks().forEach((track) => track.stop());
  audio.source.disconnect();
  audio.node.disconnect();
  audio.gain.disconnect();
  audio.ctx.close();
  audio = null;
  els.startBtn.disabled = false;
  els.stopBtn.disabled = true;
  setMeter(els.inMeter, 0);
  setMeter(els.outMeter, 0);
  els.status.textContent = "Stopped. Press Start when you want to sing again.";
  els.feedbackHint.textContent = "Speakers mode uses MacBook echo cancel and a light gate so the mic and speakers can run together with less delay.";
}

function handleLetter(letter, { sharp, minor, source }) {
  applyKey(keyFromLetter(letter, { sharp, minor }), source);
}

function updateModChips(event) {
  for (const chip of els.modChips.querySelectorAll("span")) {
    const mod = chip.dataset.mod;
    const on =
      (mod === "shift" && event.shiftKey) ||
      (mod === "ctrl" && event.ctrlKey) ||
      (mod === "alt" && event.altKey);
    chip.classList.toggle("on", on);
  }
}

fillDropdown();
applyKey(currentKey);

els.startBtn.addEventListener("click", () => {
  start().catch((err) => {
    els.status.textContent = `Microphone error: ${err.message}`;
  });
});
els.stopBtn.addEventListener("click", stop);
els.keySelect.addEventListener("change", () => {
  const key = catalog.find((item) => item.id === els.keySelect.value);
  if (key) applyKey(key, "the dropdown");
  els.keySelect.blur();
});

for (const input of [els.retune, els.amount, els.mix, els.gate, els.volume, els.speakersMode, els.bypass]) {
  input.addEventListener("input", sendParams);
}

els.letterPads.addEventListener("click", (event) => {
  const btn = event.target.closest("button");
  if (!btn) return;
  handleLetter(btn.dataset.letter, {
    sharp: event.shiftKey,
    minor: event.ctrlKey,
    source: "the letter pad",
  });
});

window.addEventListener("keydown", (event) => {
  updateModChips(event);
  if (event.repeat) return;
  if (event.target.matches("textarea, input[type='text']")) return;

  if (event.altKey || event.code === "AltLeft" || event.code === "AltRight") {
    event.preventDefault();
    applyKey(randomCatalogKey(), "Option / random");
    return;
  }

  const letter = letterFromCode(event.code);
  if (!letter) return;
  event.preventDefault();
  handleLetter(letter, {
    sharp: event.shiftKey,
    minor: event.ctrlKey,
    source: "the keyboard",
  });
});

window.addEventListener("keyup", updateModChips);
