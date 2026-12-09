// Key-press sounds synthesized from code (original, no samples): 16-bit mono WAV, 22.05 kHz.
const RATE = 22050;

function wav(samples) {
  const data = Buffer.alloc(samples.length * 2);
  samples.forEach((s, i) => data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, s)) * 32767), i * 2));
  const header = Buffer.alloc(44);
  header.write('RIFF', 0);
  header.writeUInt32LE(36 + data.length, 4);
  header.write('WAVEfmt ', 8);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20); // PCM
  header.writeUInt16LE(1, 22); // mono
  header.writeUInt32LE(RATE, 24);
  header.writeUInt32LE(RATE * 2, 28);
  header.writeUInt16LE(2, 32);
  header.writeUInt16LE(16, 34);
  header.write('data', 36);
  header.writeUInt32LE(data.length, 40);
  return Buffer.concat([header, data]);
}

function noise(seed) {
  let x = seed;
  return () => {
    x = (x * 1103515245 + 12345) & 0x7fffffff;
    return (x / 0x3fffffff) - 1;
  };
}

/** Renders `ms` milliseconds of `fn(t)`, with a short fade-out to avoid clicks. */
function render(ms, fn) {
  const n = Math.round((RATE * ms) / 1000);
  return Array.from({ length: n }, (_, i) => fn(i / RATE) * Math.min(1, (n - i) / 40));
}

const decay = (t, k) => Math.exp(-t * k);
const sine = (f, t) => Math.sin(2 * Math.PI * f * t);

export function buildSounds() {
  const n1 = noise(7);
  const n2 = noise(11);
  const n3 = noise(23);
  return {
    'soft-click': render(30, (t) => 0.5 * n1() * decay(t, 260) + 0.25 * sine(1800, t) * decay(t, 300)),
    typewriter: render(70, (t) => 0.6 * n2() * decay(t, 180) + 0.3 * sine(2600, t) * decay(t, 60) + 0.2 * sine(3900, t) * decay(t, 90)),
    bubble: render(90, (t) => 0.55 * sine(300 + 6000 * t, t) * decay(t, 45)),
    mechanical: render(80, (t) => (t < 0.035 ? 0.6 * n3() * decay(t, 200) + 0.4 * sine(140, t) * decay(t, 70) : 0.45 * n3() * decay(t - 0.035, 260))),
    crystal: render(160, (t) => 0.35 * sine(2093, t) * decay(t, 22) + 0.25 * sine(3136, t) * decay(t, 30)),
    'retro-8bit': render(70, (t) => 0.3 * Math.sign(sine(t < 0.03 ? 880 : 1320, t)) * decay(t, 25)),
    'wood-block': render(60, (t) => 0.55 * sine(820, t) * decay(t, 70) + 0.25 * sine(1640, t) * decay(t, 110) + 0.15 * n1() * decay(t, 400)),
  };
}

export function toWav(samples) {
  return wav(samples);
}

export const durationMs = (samples) => Math.round((samples.length / RATE) * 1000);
