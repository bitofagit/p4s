/* AudioWorklet: YIN pitch detect, scale snap, delay-line shift, gate, howl duck. */

class AutotuneProcessor extends AudioWorkletProcessor {
  constructor() {
    super();
    this.mask = [true, true, true, true, true, true, true, true, true, true, true, true];
    this.retune = 0.55;
    this.amount = 1;
    this.gate = 0.018;
    this.mix = 1;
    this.speakersMode = true;
    this.bypass = false;

    this.decim = 4;
    this.analysisRate = sampleRate / this.decim;
    this.analysisSize = 1024;
    this.analysis = new Float32Array(this.analysisSize);
    this.analysisWrite = 0;
    this.decimAcc = 0;
    this.decimCount = 0;
    this.hop = 256;
    this.hopCount = 0;

    this.detectedHz = 0;
    this.confidence = 0;
    this.targetHz = 0;
    this.ratio = 1;
    this.smoothRatio = 1;
    this.env = 0;
    this.howl = 0;
    this.stableHz = 0;
    this.stableCount = 0;
    this.outRms = 0;
    this.inRms = 0;
    this.prevInRms = 0;

    this.shiftSize = 1 << 15;
    this.shiftMask = this.shiftSize - 1;
    this.shiftBuf = new Float32Array(this.shiftSize);
    this.shiftWrite = 0;
    this.targetDelay = Math.round(sampleRate * 0.04);
    this.minDelay = Math.round(sampleRate * 0.012);
    this.maxDelay = Math.round(sampleRate * 0.08);
    this.fadeLen = Math.round(sampleRate * 0.012);
    this.readPos = (this.shiftSize - this.targetDelay) & this.shiftMask;
    this.readPos2 = this.readPos;
    this.fading = false;
    this.fade = 0;
    this.delay = this.targetDelay;

    this.hpX = 0;
    this.hpY = 0;
    this.lpY = 0;
    this.reportCountdown = 0;

    this.port.onmessage = (event) => {
      const data = event.data || {};
      if (data.mask) this.mask = data.mask;
      if (typeof data.retune === "number") this.retune = data.retune;
      if (typeof data.amount === "number") this.amount = data.amount;
      if (typeof data.gate === "number") this.gate = data.gate;
      if (typeof data.mix === "number") this.mix = data.mix;
      if (typeof data.speakersMode === "boolean") this.speakersMode = data.speakersMode;
      if (typeof data.bypass === "boolean") this.bypass = data.bypass;
    };
  }

  wrapRead(pos) {
    if (pos >= this.shiftSize) return pos - this.shiftSize;
    if (pos < 0) return pos + this.shiftSize;
    return pos;
  }

  currentDelay(readPos) {
    return (this.shiftWrite - readPos + this.shiftSize) & this.shiftMask;
  }

  yinDetect(buffer, rate, threshold) {
    const n = buffer.length;
    const half = n >> 1;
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
    const hz = rate / betterTau;
    const confidence = Math.max(0, Math.min(1, 1 - yin[tauEst]));
    if (hz < 70 || hz > 1100) return { hz: 0, confidence: 0 };
    return { hz, confidence };
  }

  nearestScaleHz(hz) {
    const midi = 69 + 12 * Math.log2(hz / 440);
    const rounded = Math.round(midi);
    let best = rounded;
    let bestDist = Infinity;
    for (let delta = -12; delta <= 12; delta++) {
      const candidate = rounded + delta;
      const pc = ((candidate % 12) + 12) % 12;
      if (!this.mask[pc]) continue;
      const dist = Math.abs(midi - candidate);
      if (dist < bestDist) {
        best = candidate;
        bestDist = dist;
      }
    }
    return 440 * Math.pow(2, (best - 69) / 12);
  }

  readShift(pos) {
    const i0 = Math.floor(pos) & this.shiftMask;
    const i1 = (i0 + 1) & this.shiftMask;
    const frac = pos - Math.floor(pos);
    return this.shiftBuf[i0] * (1 - frac) + this.shiftBuf[i1] * frac;
  }

  shiftSample(x, ratio) {
    this.shiftBuf[this.shiftWrite] = x;
    this.shiftWrite = (this.shiftWrite + 1) & this.shiftMask;

    const delay = this.currentDelay(this.readPos);
    if (!this.fading && (delay < this.minDelay || delay > this.maxDelay)) {
      this.readPos2 = (this.shiftWrite - this.targetDelay + this.shiftSize) & this.shiftMask;
      this.fading = true;
      this.fade = 0;
    }

    let out = this.readShift(this.readPos);
    this.readPos = this.wrapRead(this.readPos + ratio);

    if (this.fading) {
      const next = this.readShift(this.readPos2);
      this.readPos2 = this.wrapRead(this.readPos2 + ratio);
      const t = this.fade / this.fadeLen;
      out = out * (1 - t) + next * t;
      this.fade++;
      if (this.fade >= this.fadeLen) {
        this.readPos = this.readPos2;
        this.fading = false;
      }
    }
    return out;
  }

  process(inputs, outputs) {
    const input = inputs[0] && inputs[0][0];
    const output = outputs[0] && outputs[0][0];
    if (!output) return true;
    if (!input) {
      output.fill(0);
      return true;
    }

    const gate = this.speakersMode ? Math.max(this.gate, 0.022) : this.gate;
    let inAcc = 0;
    let outAcc = 0;

    for (let i = 0; i < input.length; i++) {
      let x = input[i];

      // High-pass ~90 Hz, then gentle low-pass to keep speaker hiss down.
      const hp = 0.995 * (this.hpY + x - this.hpX);
      this.hpX = x;
      this.hpY = hp;
      this.lpY += 0.35 * (hp - this.lpY);
      x = this.lpY;

      inAcc += x * x;

      this.decimAcc += x;
      this.decimCount++;
      if (this.decimCount >= this.decim) {
        this.analysis[this.analysisWrite] = this.decimAcc / this.decim;
        this.analysisWrite = (this.analysisWrite + 1) % this.analysisSize;
        this.decimAcc = 0;
        this.decimCount = 0;
        this.hopCount++;
        if (this.hopCount >= this.hop) {
          this.hopCount = 0;
          const windowed = new Float32Array(this.analysisSize);
          for (let k = 0; k < this.analysisSize; k++) {
            windowed[k] = this.analysis[(this.analysisWrite + k) % this.analysisSize];
          }
          const det = this.yinDetect(windowed, this.analysisRate, 0.14);
          this.detectedHz = det.hz;
          this.confidence = det.confidence;
          if (det.hz > 0 && det.confidence > 0.55) {
            this.targetHz = this.nearestScaleHz(det.hz);
            const rawRatio = this.targetHz / det.hz;
            const limited = Math.max(0.84, Math.min(1.19, rawRatio));
            this.ratio = 1 + (limited - 1) * this.amount;
          } else {
            this.targetHz = 0;
            this.ratio = 1;
          }
        }
      }

      const retuneCoeff = 0.02 + this.retune * 0.35;
      this.smoothRatio += (this.ratio - this.smoothRatio) * retuneCoeff;

      const voiced = this.confidence > 0.55 && this.detectedHz > 0;
      const shifted = this.bypass ? x : this.shiftSample(x, voiced ? this.smoothRatio : 1);
      const dryDelay = this.readShift((this.shiftWrite - this.delay + this.shiftSize) & this.shiftMask);
      let y = this.bypass ? x : dryDelay * (1 - this.mix) + shifted * this.mix;

      const absx = Math.abs(x);
      if (absx > gate) this.env += (1 - this.env) * 0.08;
      else this.env += (0 - this.env) * (this.speakersMode ? 0.04 : 0.02);
      y *= this.env;

      if (this.speakersMode) {
        // Duck only a runaway loop: rising energy with a locked, non-vocal peak.
        const rising = this.inRms > 0.12 && this.outRms > 0.12 && this.inRms > this.prevInRms * 1.08;
        if (voiced && Math.abs(this.detectedHz - this.stableHz) < 0.8) this.stableCount++;
        else {
          this.stableHz = this.detectedHz;
          this.stableCount = 0;
        }
        const howling = rising && this.stableCount > 140 && this.detectedHz > 700;
        this.howl += ((howling ? 1 : 0) - this.howl) * 0.08;
        y *= 1 - this.howl * 0.9;
        y *= 0.86;
      }

      // Soft clip / limiter so a spike cannot run away into the speakers.
      y = Math.tanh(y * 1.15) * 0.92;
      output[i] = y;
      outAcc += y * y;
    }

    this.prevInRms = this.inRms;
    this.inRms = Math.sqrt(inAcc / input.length);
    this.outRms = Math.sqrt(outAcc / output.length);

    this.reportCountdown -= input.length;
    if (this.reportCountdown <= 0) {
      this.reportCountdown = 1024;
      this.port.postMessage({
        detectedHz: this.detectedHz,
        targetHz: this.targetHz,
        confidence: this.confidence,
        inRms: this.inRms,
        outRms: this.outRms,
        howl: this.howl,
        env: this.env,
      });
    }
    return true;
  }
}

registerProcessor("autotune-processor", AutotuneProcessor);
