/** Shared pitch math used by tests and mirrored in the audio worklet. */

export function yinDetect(buffer, sampleRate, threshold = 0.12) {
  const n = buffer.length;
  const half = Math.floor(n / 2);
  if (half < 4) return { hz: 0, confidence: 0 };

  const yin = new Float32Array(half);
  for (let tau = 1; tau < half; tau++) {
    let sum = 0;
    for (let i = 0; i < half; i++) {
      const d = buffer[i] - buffer[i + tau];
      sum += d * d;
    }
    yin[tau] = sum;
  }

  yin[0] = 1;
  let running = 0;
  for (let tau = 1; tau < half; tau++) {
    running += yin[tau];
    yin[tau] = running === 0 ? 1 : (yin[tau] * tau) / running;
  }

  let tauEst = -1;
  for (let tau = 2; tau < half; tau++) {
    if (yin[tau] < threshold) {
      while (tau + 1 < half && yin[tau + 1] < yin[tau]) tau++;
      tauEst = tau;
      break;
    }
  }

  if (tauEst < 0) {
    let minTau = 2;
    for (let tau = 3; tau < half; tau++) {
      if (yin[tau] < yin[minTau]) minTau = tau;
    }
    if (yin[minTau] > 0.45) return { hz: 0, confidence: 0 };
    tauEst = minTau;
  }

  let betterTau = tauEst;
  if (tauEst > 1 && tauEst + 1 < half) {
    const s0 = yin[tauEst - 1];
    const s1 = yin[tauEst];
    const s2 = yin[tauEst + 1];
    const denom = 2 * (2 * s1 - s2 - s0);
    if (denom !== 0) betterTau = tauEst + (s2 - s0) / denom;
  }

  const hz = sampleRate / betterTau;
  const confidence = Math.max(0, Math.min(1, 1 - yin[tauEst]));
  if (hz < 70 || hz > 1100) return { hz: 0, confidence: 0 };
  return { hz, confidence };
}

export function makeSine(hz, sampleRate, length, amplitude = 0.4) {
  const out = new Float32Array(length);
  for (let i = 0; i < length; i++) {
    out[i] = amplitude * Math.sin((2 * Math.PI * hz * i) / sampleRate);
  }
  return out;
}

export function rms(buffer) {
  let sum = 0;
  for (let i = 0; i < buffer.length; i++) sum += buffer[i] * buffer[i];
  return Math.sqrt(sum / buffer.length);
}
