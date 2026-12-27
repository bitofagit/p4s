/* Low-latency autotune: fast YIN, short delay-line shift, makeup gain, soft gate. */

class AutotuneProcessor extends AudioWorkletProcessor {
  constructor() {
    super();
    this.mask = [true, true, true, true, true, true, true, true, true, true, true, true];
    this.retune = 0.78;
    this.amount = 1;
    this.gate = 0.006;
    this.mix = 1;
    this.speakersMode = true;
    this.bypass = false;

    this.decim = 4;
    this.analysisRate = sampleRate / this.decim;
    this.analysisSize = 512;
    this.analysis = new Float32Array(this.analysisSize);
    this.windowed = new Float32Array(this.analysisSize);
    this.yin = new Float32Array(this.analysisSize >> 1);
    this.analysisWrite = 0;
    this.decimAcc = 0;
    this.decimCount = 0;
    this.hop = 64;
    this.hopCount = 0;

    this.detectedHz = 0;
    this.confidence = 0;
    this.targetHz = 0;
    this.ratio = 1;
    this.smoothRatio = 1;
    this.env = 1;
    this.makeup = 2.4;
    this.inRms = 0;
    this.outRms = 0;
    this.smoothIn = 0.02;

    this.shiftSize = 1 << 14;
    this.shiftMask = this.shiftSize - 1;
    this.shiftBuf = new Float32Array(this.shiftSize);
    this.shiftWrite = 0;
    this.targetDelay = Math.round(sampleRate * 0.008);
    this.minDelay = Math.round(sampleRate * 0.003);
    this.maxDelay = Math.round(sampleRate * 0.018);
    this.fadeLen = Math.round(sampleRate * 0.006);
    this.readPos = (this.shiftSize - this.targetDelay) & this.shiftMask;
    this.readPos2 = this.readPos;
    this.fading = false;
    this.fade = 0;

    this.hpX = 0;
    this.hpY = 0;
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
    return (this.shiftWrite - readPos + this.shiftSize) % this.shiftSize;
  }

  yinDetect(buffer, rate, threshold) {
    const half = this.yin.length;
    const yin = this.yin;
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
      if (yin[minTau] > 0.5) return { hz: 0, confidence: 0 };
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
      const w = 0.5 - 0.5 * Math.cos(Math.PI * t);
      out = out * (1 - w) + next * w;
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

    const gate = this.speakersMode ? Math.max(this.gate, 0.005) : this.gate;
    let inAcc = 0;
    let outAcc = 0;

    for (let i = 0; i < input.length; i++) {
      let x = input[i];

      // Light high-pass only. The old low-pass was muffling and quieting the voice.
      const hp = 0.992 * (this.hpY + x - this.hpX);
      this.hpX = x;
      this.hpY = hp;
      x = hp;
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
          for (let k = 0; k < this.analysisSize; k++) {
            this.windowed[k] = this.analysis[(this.analysisWrite + k) % this.analysisSize];
          }
          const det = this.yinDetect(this.windowed, this.analysisRate, 0.15);
          this.detectedHz = det.hz;
          this.confidence = det.confidence;
          if (det.hz > 0 && det.confidence > 0.5) {
            this.targetHz = this.nearestScaleHz(det.hz);
            const rawRatio = this.targetHz / det.hz;
            const limited = Math.max(0.89, Math.min(1.12, rawRatio));
            this.ratio = 1 + (limited - 1) * this.amount;
          } else {
            this.targetHz = 0;
            this.ratio = 1;
          }
        }
      }

      const retuneCoeff = 0.04 + this.retune * 0.4;
      this.smoothRatio += (this.ratio - this.smoothRatio) * retuneCoeff;

      const voiced = this.confidence > 0.5 && this.detectedHz > 0;
      const shifted = this.bypass ? x : this.shiftSample(x, voiced ? this.smoothRatio : 1);
      const dry = this.bypass ? x : this.readShift((this.shiftWrite - this.targetDelay + this.shiftSize) & this.shiftMask);
      let y = this.bypass ? x : dry * (1 - this.mix) + shifted * this.mix;

      const absx = Math.abs(x);
      if (absx > gate) this.env += (1 - this.env) * 0.2;
      else this.env += ((this.speakersMode ? 0.04 : 0.18) - this.env) * 0.03;
      y *= this.env;

      this.smoothIn += (this.inRms - this.smoothIn) * 0.002;
      const wanted = Math.max(1.0, Math.min(7.5, 0.24 / Math.max(this.smoothIn, 0.012)));
      this.makeup += (wanted - this.makeup) * 0.0015;
      y *= this.makeup;

      // Keep speakers from running away, but leave the voice loud.
      y = Math.tanh(y * 0.95) * 0.98;
      output[i] = y;
      outAcc += y * y;
    }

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
        env: this.env,
        makeup: this.makeup,
      });
    }
    return true;
  }
}

registerProcessor("autotune-processor", AutotuneProcessor);
