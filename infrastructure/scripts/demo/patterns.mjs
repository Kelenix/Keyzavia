// Original background artworks for the demo themes, drawn from code (ADR-014).
// Each pattern returns the inner SVG of a W×H canvas; `c` is the theme palette.

export const W = 1080;
export const H = 720;

export function rngFor(seed) {
  let a = [...seed].reduce((h, ch) => Math.imul(h ^ ch.charCodeAt(0), 16777619), 2166136261) >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const rect = (fill, extra = '') => `<rect width="${W}" height="${H}" fill="${fill}" ${extra}/>`;
const lin = (id, colors, vertical = true) =>
  `<linearGradient id="${id}" x1="0" y1="0" x2="${vertical ? 0 : 1}" y2="${vertical ? 1 : 0}">${colors
    .map((col, i) => `<stop offset="${i / (colors.length - 1)}" stop-color="${col}"/>`)
    .join('')}</linearGradient>`;
const glow = (id, sd) => `<filter id="${id}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="${sd}"/></filter>`;
const pick = (r, arr) => arr[Math.floor(r() * arr.length)];
const range = (n) => [...Array(n).keys()];
const scatter = (r, n, draw) =>
  range(n).map((i) => draw(r() * W, r() * H, r, i)).join('');
const at = (x, y, rot, s, body) => `<g transform="translate(${x.toFixed(1)} ${y.toFixed(1)}) rotate(${rot.toFixed(1)}) scale(${s.toFixed(3)})">${body}</g>`;

const heart = (fill) => `<path d="M0 12C-14 0-26-8-26-20a13 13 0 0 1 26-4a13 13 0 0 1 26 4C26-8 14 0 0 12z" fill="${fill}"/>`;
const star = (fill, r = 20) =>
  `<path d="${range(10).map((i) => { const a = (Math.PI / 5) * i - Math.PI / 2; const rr = i % 2 ? r * 0.45 : r; return `${i ? 'L' : 'M'}${(Math.cos(a) * rr).toFixed(1)} ${(Math.sin(a) * rr).toFixed(1)}`; }).join('')}Z" fill="${fill}"/>`;
const petal = (fill) => `<path d="M0-18C10-12 12 4 0 16C-12 4-10-12 0-18z M0-18l-3 5h6z" fill="${fill}"/>`;
const flower = (petals, center) =>
  range(5).map((i) => `<ellipse cx="0" cy="-16" rx="10" ry="16" fill="${petals}" transform="rotate(${i * 72})"/>`).join('') + `<circle r="8" fill="${center}"/>`;
const snowflake = (stroke) =>
  range(6).map((i) => `<g transform="rotate(${i * 60})"><path d="M0 0V-22M0-12l-6-6M0-12l6-6" stroke="${stroke}" stroke-width="3" stroke-linecap="round" fill="none"/></g>`).join('');
const wave = (y, amp, len, phase) => {
  let d = `M0 ${y}`;
  for (let x = 0; x <= W; x += 20) d += `L${x} ${(y + Math.sin((x / len) * Math.PI * 2 + phase) * amp).toFixed(1)}`;
  return d;
};

export const PATTERNS = {
  wax: (r, c) => {
    const s = 180;
    let out = rect(c[0]);
    for (let y = -s / 2; y < H + s; y += s) {
      for (let x = 0; x < W + s; x += s) {
        const ox = (y / s) % 2 ? s / 2 : 0;
        const cx = x - ox;
        out += [70, 52, 34, 16].map((rad, i) => `<circle cx="${cx}" cy="${y}" r="${rad}" fill="${c[(i % 3) + 1]}"/>`).join('');
        out += `<path d="M${cx + s / 2} ${y - 60}q40 60 0 120q-40-60 0-120z" fill="${c[3]}" opacity="0.85"/>`;
      }
    }
    return out;
  },
  kente: (r, c) => {
    let out = rect(c[0]);
    const bw = 90;
    for (let x = 0; x < W; x += bw) {
      const band = (x / bw) % 2;
      for (let y = 0; y < H; y += 60) {
        const col = c[1 + ((x / bw + y / 60) % 3)];
        out += `<rect x="${x}" y="${y}" width="${bw}" height="60" fill="${band ? col : c[0]}"/>`;
        out += band
          ? `<rect x="${x + 10}" y="${y + 24}" width="${bw - 20}" height="12" fill="${c[0]}"/>`
          : `<path d="M${x + 15} ${y + 10}h${bw - 30}v40h-${bw - 30}z M${x + 30} ${y + 25}h${bw - 60}v10h-${bw - 60}z" fill="${col}" fill-rule="evenodd"/>`;
      }
    }
    return out;
  },
  bogolan: (r, c) => {
    let out = rect(c[0]);
    const ink = c[1];
    for (let row = 0, y = 40; y < H; y += 90, row++) {
      const kind = row % 4;
      for (let x = 30; x < W; x += 60) {
        if (kind === 0) out += `<circle cx="${x}" cy="${y}" r="7" fill="${ink}"/><circle cx="${x + 30}" cy="${y}" r="3" fill="${ink}"/>`;
        if (kind === 1) out += `<path d="M${x - 30} ${y + 15}l30-30l30 30" fill="none" stroke="${ink}" stroke-width="6"/>`;
        if (kind === 2) out += `<path d="M${x - 12} ${y}h24M${x} ${y - 12}v24" stroke="${ink}" stroke-width="6"/>`;
        if (kind === 3) out += `<rect x="${x - 14}" y="${y - 14}" width="28" height="28" fill="none" stroke="${ink}" stroke-width="5"/><circle cx="${x}" cy="${y}" r="4" fill="${ink}"/>`;
      }
      out += `<path d="M0 ${y + 45}H${W}" stroke="${c[2]}" stroke-width="4" stroke-dasharray="18 10"/>`;
    }
    return out;
  },
  savanna: (r, c) =>
    `<defs>${lin('sky', [c[0], c[1]])}</defs>${rect('url(#sky)')}<circle cx="760" cy="330" r="150" fill="${c[2]}" opacity="0.9"/>` +
    `<path d="M0 560Q300 500 540 540T${W} 520V${H}H0z" fill="${c[3]}"/>` +
    [[220, 520, 1], [520, 535, 0.7], [880, 515, 1.2]]
      .map(([x, y, s]) => at(x, y, 0, s, `<path d="M-6 0V-120h12V0z" fill="${c[3]}"/><ellipse cx="0" cy="-125" rx="110" ry="22" fill="${c[3]}"/><ellipse cx="-40" cy="-140" rx="60" ry="14" fill="${c[3]}"/>`))
      .join(''),
  hearts: (r, c) => rect(c[0]) + scatter(r, 70, (x, y) => at(x, y, r() * 60 - 30, 0.5 + r() * 1.6, heart(pick(r, c.slice(1))))),
  roses: (r, c) =>
    rect(c[0]) +
    scatter(r, 26, (x, y) =>
      at(x, y, r() * 360, 0.7 + r() * 0.9,
        range(4).map((i) => `<circle r="${44 - i * 10}" fill="${c[1 + (i % 2)]}" opacity="${0.9 - i * 0.12}"/>`).join('') +
        `<path d="M-20 0a20 20 0 0 1 40 0a14 14 0 0 1-28 0a8 8 0 0 1 16 0" fill="none" stroke="${c[3]}" stroke-width="3"/>` +
        `<ellipse cx="38" cy="30" rx="22" ry="9" fill="${c[4]}" transform="rotate(35 38 30)"/>`)),
  pixel: (r, c) => {
    let out = rect(c[0]);
    for (let y = 0; y < H; y += 30) for (let x = 0; x < W; x += 30) if (r() < 0.12) out += `<rect x="${x}" y="${y}" width="30" height="30" fill="${pick(r, c.slice(1))}" opacity="${0.5 + r() * 0.5}"/>`;
    out += scatter(r, 8, (x, y) => `<path d="M${x} ${y}h30v-30h30v30h30v30h-30v30h-30v-30h-30z" fill="${c[2]}"/>`);
    return out;
  },
  circuit: (r, c) =>
    rect(c[0]) +
    scatter(r, 60, (x, y) => {
      const len = 60 + r() * 160;
      const dir = r() < 0.5;
      const d = dir ? `M${x} ${y}h${len}v${40}h${len / 2}` : `M${x} ${y}v${len}h${40}v${len / 2}`;
      return `<path d="${d}" fill="none" stroke="${c[1]}" stroke-width="4" opacity="0.7"/><circle cx="${x}" cy="${y}" r="8" fill="none" stroke="${c[2]}" stroke-width="4"/>`;
    }),
  hex: (r, c) => {
    let out = rect(c[0]);
    const s = 48;
    const hw = s * Math.sqrt(3);
    for (let row = 0, y = 0; y < H + s; y += s * 1.5, row++) {
      for (let x = row % 2 ? hw / 2 : 0; x < W + hw; x += hw) {
        const pts = range(6).map((i) => { const a = (Math.PI / 3) * i + Math.PI / 6; return `${(x + Math.cos(a) * s).toFixed(1)},${(y + Math.sin(a) * s).toFixed(1)}`; }).join(' ');
        out += `<polygon points="${pts}" fill="${r() < 0.15 ? c[2] : 'none'}" fill-opacity="0.35" stroke="${c[1]}" stroke-width="3"/>`;
      }
    }
    return out;
  },
  synthwave: (r, c) => {
    let out = `<defs>${lin('sky', [c[0], c[1]])}${lin('sun', [c[2], c[3]])}${glow('g', 6)}</defs>${rect('url(#sky)')}`;
    out += `<circle cx="540" cy="360" r="170" fill="url(#sun)"/>`;
    out += range(6).map((i) => `<rect x="360" y="${380 + i * 26}" width="360" height="${6 + i * 2}" fill="${c[1]}"/>`).join('');
    out += `<rect y="440" width="${W}" height="280" fill="${c[0]}"/>`;
    const grid = range(14).map((i) => `<path d="M540 440L${-600 + i * 175} ${H}" />`).join('') + range(8).map((i) => `<path d="M0 ${440 + i * i * 4.6}H${W}"/>`).join('');
    out += `<g stroke="${c[4]}" stroke-width="3" fill="none" filter="url(#g)">${grid}</g><g stroke="${c[4]}" stroke-width="2" fill="none">${grid}</g>`;
    return out;
  },
  clouds: (r, c) =>
    rect(c[0]) +
    scatter(r, 14, (x, y) =>
      at(x, y, 0, 0.6 + r() * 0.8,
        `<g fill="${pick(r, c.slice(1, 3))}"><circle cx="-40" cy="10" r="38"/><circle cx="10" cy="-12" r="50"/><circle cx="60" cy="12" r="36"/><rect x="-78" y="10" width="174" height="38" rx="19"/></g>` +
        `<circle cx="-4" cy="10" r="5" fill="${c[3]}"/><circle cx="28" cy="10" r="5" fill="${c[3]}"/><path d="M4 22q8 7 16 0" stroke="${c[3]}" stroke-width="3" fill="none" stroke-linecap="round"/>` +
        `<ellipse cx="-16" cy="22" rx="7" ry="4" fill="${c[4]}"/><ellipse cx="44" cy="22" rx="7" ry="4" fill="${c[4]}"/>`)),
  dots: (r, c) => {
    let out = rect(c[0]);
    for (let y = 30; y < H; y += 60) for (let x = (y / 60) % 2 ? 60 : 30; x < W; x += 60) out += `<circle cx="${x}" cy="${y}" r="9" fill="${c[1]}"/>`;
    out += scatter(r, 40, (x) => `<circle cx="${x}" cy="${H - 20 - r() * 140}" r="${12 + r() * 10}" fill="${c[2]}"/>`);
    out += `<path d="${wave(H - 170, 12, 300, 0)}V${H}H0z" fill="${c[3]}" opacity="0.5"/>`;
    return out;
  },
  kawaiiStars: (r, c) =>
    rect(c[0]) + scatter(r, 60, (x, y) => at(x, y, r() * 40 - 20, 0.5 + r() * 1.1, r() < 0.6 ? star(pick(r, c.slice(1)), 24) : heart(pick(r, c.slice(1))))),
  animeSky: (r, c) =>
    `<defs>${lin('sky', [c[0], c[1]])}${glow('g', 30)}</defs>${rect('url(#sky)')}<circle cx="860" cy="150" r="110" fill="${c[2]}" filter="url(#g)"/><circle cx="860" cy="150" r="70" fill="${c[2]}"/>` +
    [[180, 520, 1.6], [620, 600, 2], [980, 560, 1.3], [380, 330, 0.9]]
      .map(([x, y, s]) => at(x, y, 0, s, `<g fill="${c[3]}"><circle cx="-60" cy="0" r="50"/><circle cx="0" cy="-40" r="70"/><circle cx="70" cy="-10" r="55"/><circle cx="120" cy="20" r="40"/><rect x="-110" y="0" width="270" height="60"/></g>`))
      .join(''),
  sakura: (r, c) =>
    `<defs>${lin('bg', [c[0], c[1]])}</defs>${rect('url(#bg)')}` + scatter(r, 90, (x, y) => at(x, y, r() * 360, 0.5 + r() * 1.2, petal(pick(r, c.slice(2))))),
  sakuraNight: (r, c) =>
    `<defs>${lin('bg', [c[0], c[1]])}${glow('g', 20)}</defs>${rect('url(#bg)')}<circle cx="220" cy="180" r="100" fill="${c[2]}" filter="url(#g)"/><circle cx="220" cy="180" r="80" fill="${c[2]}"/>` +
    `<path d="M${W} 120C900 200 820 160 700 260S560 300 480 380" stroke="${c[3]}" stroke-width="18" fill="none" stroke-linecap="round"/>` +
    scatter(r, 110, (x, y) => at(x, y, r() * 360, 0.4 + r() * 1.1, petal(pick(r, c.slice(4))))),
  pitch: (r, c) => {
    let out = range(12).map((i) => `<rect x="${i * 90}" width="90" height="${H}" fill="${i % 2 ? c[0] : c[1]}"/>`).join('');
    out += `<g stroke="${c[2]}" stroke-width="6" fill="none" opacity="0.9"><path d="M540 0V${H}"/><circle cx="540" cy="360" r="110"/><rect x="-6" y="200" width="170" height="320"/><rect x="${W - 164}" y="200" width="170" height="320"/></g><circle cx="540" cy="360" r="8" fill="${c[2]}"/>`;
    return out;
  },
  balls: (r, c) =>
    rect(c[0]) +
    scatter(r, 26, (x, y) =>
      at(x, y, r() * 360, 0.6 + r() * 0.9,
        `<circle r="44" fill="${c[1]}" stroke="${c[2]}" stroke-width="3"/><polygon points="0,-16 15,-5 9,13 -9,13 -15,-5" fill="${c[2]}"/>` +
        range(5).map((i) => `<path d="M0 -16L0 -44" stroke="${c[2]}" stroke-width="3" transform="rotate(${i * 72})"/>`).join(''))),
  stadium: (r, c) =>
    `<defs>${lin('bg', [c[0], c[1]])}</defs>${rect('url(#bg)')}` +
    [140, 400, 680, 940].map((x) => `<path d="M${x - 20} 0h40L${x + 260} ${H}H${x - 260}z" fill="${c[2]}" opacity="0.14"/><circle cx="${x}" cy="20" r="26" fill="${c[2]}"/>`).join('') +
    `<rect y="${H - 120}" width="${W}" height="120" fill="${c[3]}"/>` +
    scatter(r, 260, (x) => `<circle cx="${x}" cy="${H - 110 + r() * 100}" r="5" fill="${pick(r, c.slice(4))}"/>`),
  mountains: (r, c) => {
    let out = `<defs>${lin('sky', [c[0], c[1]])}</defs>${rect('url(#sky)')}`;
    [[300, c[2]], [400, c[3]], [500, c[4]], [600, c[5]]].forEach(([base, col], layer) => {
      let d = `M0 ${H}L0 ${base}`;
      for (let x = 0; x <= W; x += 120) d += `L${x + 60} ${base - 60 - r() * (160 - layer * 30)}L${x + 120} ${base - r() * 40}`;
      out += `<path d="${d}L${W} ${H}z" fill="${col}"/><rect y="${base + 20}" width="${W}" height="30" fill="#fff" opacity="0.08"/>`;
    });
    return out;
  },
  flowers: (r, c) => rect(c[0]) + scatter(r, 45, (x, y) => at(x, y, r() * 72, 0.6 + r() * 1.1, flower(pick(r, c.slice(1, 4)), c[4]))),
  leaves: (r, c) =>
    rect(c[0]) +
    scatter(r, 28, (x, y) =>
      at(x, y, r() * 360, 0.8 + r() * 1.2,
        `<path d="M0-90C60-50 60 50 0 90C-60 50-60-50 0-90z" fill="${pick(r, c.slice(1, 4))}"/><path d="M0-80V85" stroke="${c[4]}" stroke-width="4"/>` +
        range(5).map((i) => `<path d="M0 ${-55 + i * 28}l${i % 2 ? 35 : -35} -22" stroke="${c[4]}" stroke-width="3"/>`).join(''))),
  lines: (r, c) => rect(c[0]) + range(40).map((i) => `<path d="M${i * 60 - 400} 0l${H * 0.6} ${H}" stroke="${c[1]}" stroke-width="2" opacity="0.18"/>`).join(''),
  neonStrokes: (r, c) => {
    const paths = range(9).map(() => {
      const y = r() * H;
      return `<path d="M${-50} ${y}C${300} ${y - 200 + r() * 400} ${700} ${y - 200 + r() * 400} ${W + 50} ${r() * H}" stroke="${pick(r, c.slice(1))}" stroke-width="5" fill="none" stroke-linecap="round"/>`;
    }).join('');
    return `<defs>${glow('g', 9)}</defs>${rect(c[0])}<g filter="url(#g)">${paths}</g>${paths}`;
  },
  neonWaves: (r, c) => {
    const waves = range(7).map((i) => `<path d="${wave(120 + i * 80, 30 + r() * 40, 260 + r() * 200, r() * 6)}" stroke="${c[1 + (i % (c.length - 1))]}" stroke-width="4" fill="none"/>`).join('');
    return `<defs>${glow('g', 8)}</defs>${rect(c[0])}<g filter="url(#g)">${waves}</g>${waves}`;
  },
  neonRings: (r, c) => {
    const rings = range(9).map((i) => `<circle cx="540" cy="360" r="${40 + i * 70}" stroke="${c[1 + (i % (c.length - 1))]}" stroke-width="${i % 2 ? 3 : 6}" fill="none" stroke-dasharray="${i % 3 ? '' : '30 18'}"/>`).join('');
    return `<defs>${glow('g', 10)}</defs>${rect(c[0])}<g filter="url(#g)">${rings}</g>${rings}`;
  },
  paws: (r, c) =>
    rect(c[0]) +
    scatter(r, 40, (x, y) =>
      at(x, y, r() * 80 - 40, 0.5 + r() * 0.8,
        `<g fill="${pick(r, c.slice(1))}"><ellipse cx="0" cy="12" rx="24" ry="20"/><ellipse cx="-26" cy="-14" rx="9" ry="12"/><ellipse cx="-9" cy="-28" rx="9" ry="12"/><ellipse cx="9" cy="-28" rx="9" ry="12"/><ellipse cx="26" cy="-14" rx="9" ry="12"/></g>`)),
  spots: (r, c) =>
    rect(c[0]) +
    scatter(r, 120, (x, y) =>
      at(x, y, r() * 180, 0.5 + r() * 0.8, `<ellipse rx="26" ry="20" fill="${c[1]}"/><ellipse rx="22" ry="15" fill="none" stroke="${c[2]}" stroke-width="7" stroke-dasharray="20 9"/>`)),
  snow: (r, c) =>
    `<defs>${lin('bg', [c[0], c[1]])}</defs>${rect('url(#bg)')}` +
    scatter(r, 50, (x, y) => at(x, y, r() * 60, 0.5 + r() * 1.2, snowflake(c[2]))) +
    scatter(r, 120, (x, y) => `<circle cx="${x}" cy="${y}" r="${2 + r() * 4}" fill="${c[2]}" opacity="0.8"/>`),
  christmas: (r, c) =>
    `<defs>${lin('bg', [c[0], c[1]])}</defs>${rect('url(#bg)')}` +
    scatter(r, 18, (x, y) => at(x, y, 0, 0.6 + r() * 0.8, `<path d="M0-60L40 0H20L50 40H-50L-20 0H-40z" fill="${c[2]}"/><rect x="-8" y="40" width="16" height="18" fill="${c[3]}"/>${star(c[4], 12).replace('<path', '<path transform="translate(0 -64)"')}`)) +
    scatter(r, 40, (x, y) => at(x, y, r() * 60, 0.4 + r() * 0.6, snowflake(c[5]))),
  ramadan: (r, c) =>
    `<defs>${lin('bg', [c[0], c[1]])}${glow('g', 12)}</defs>${rect('url(#bg)')}` +
    `<circle cx="830" cy="190" r="110" fill="${c[2]}" filter="url(#g)"/><path d="M830 80a110 110 0 1 0 0 220a90 90 0 1 1 0-220z" fill="${c[2]}"/>` +
    scatter(r, 60, (x, y) => at(x, y, 0, 0.25 + r() * 0.5, star(c[2]))) +
    [120, 300, 480].map((x, i) =>
      `<path d="M${x} 0V${120 + i * 50}" stroke="${c[2]}" stroke-width="3"/>` +
      at(x, 160 + i * 50, 0, 1, `<path d="M-30-30h60l-10 70h-40z" fill="${c[3]}" stroke="${c[2]}" stroke-width="4"/><path d="M-18-30l18-22l18 22" fill="${c[2]}"/><ellipse cx="0" cy="10" rx="10" ry="18" fill="${c[4]}" filter="url(#g)"/>`)).join(''),
  halloween: (r, c) =>
    `<defs>${lin('bg', [c[0], c[1]])}</defs>${rect('url(#bg)')}<circle cx="840" cy="170" r="120" fill="${c[2]}"/>` +
    scatter(r, 14, (x, y) => at(x, y * 0.6, r() * 30 - 15, 0.5 + r() * 0.6, `<path d="M0 0q-20-20-50-10q15 10 5 25q15-5 25 10q10-10 20-10q10 0 20 10q10-15 25-10q-10-15 5-25q-30-10-50 10z" fill="${c[3]}"/>`)) +
    scatter(r, 9, (x) =>
      at(x, H - 80 - r() * 60, 0, 0.7 + r() * 0.6,
        `<ellipse cx="0" cy="0" rx="58" ry="46" fill="${c[4]}"/><ellipse cx="0" cy="0" rx="22" ry="46" fill="${c[5]}" opacity="0.35"/><path d="M-4-46q4-20 14-22" stroke="${c[6]}" stroke-width="8" fill="none"/>` +
        `<path d="M-30-10l12-14l12 14z M6-10l12-14l12 14z M-30 14q30 26 60 0l-10 4l-10-8l-10 8l-10-8l-10 8z" fill="${c[3]}"/>`)),
  memphis: (r, c) =>
    rect(c[0]) +
    scatter(r, 70, (x, y) => {
      const col = pick(r, c.slice(1));
      const kind = Math.floor(r() * 4);
      if (kind === 0) return at(x, y, r() * 360, 1, `<path d="M-40 0q10-20 20 0t20 0t20 0t20 0" stroke="${col}" stroke-width="7" fill="none" stroke-linecap="round"/>`);
      if (kind === 1) return at(x, y, r() * 360, 0.6 + r(), `<polygon points="0,-24 22,16 -22,16" fill="${col}"/>`);
      if (kind === 2) return `<circle cx="${x}" cy="${y}" r="${8 + r() * 22}" fill="none" stroke="${col}" stroke-width="6"/>`;
      return at(x, y, r() * 90, 1, range(9).map((i) => `<circle cx="${(i % 3) * 14}" cy="${Math.floor(i / 3) * 14}" r="3.5" fill="${col}"/>`).join(''));
    }),
  fluid: (r, c) =>
    rect(c[0]) +
    range(6).map((i) => `<path d="${wave(140 + i * 110, 50, 500 + i * 60, i)}V${H}H0z" fill="${c[1 + (i % (c.length - 1))]}" opacity="0.85"/>`).join(''),
  marble: (r, c) => {
    // Each vein is drawn twice: a wide faint halo, then the sharp line (a blur filter here
    // crashes the renderer).
    return rect(c[0]) + range(26).map(() => {
      let x = r() * W;
      let y = -20;
      let d = `M${x.toFixed(0)} ${y}`;
      while (y < H + 20) {
        y += 60 + r() * 80;
        x += (r() - 0.5) * 220;
        d += `Q${(x + (r() - 0.5) * 120).toFixed(0)} ${(y - 40).toFixed(0)} ${x.toFixed(0)} ${y.toFixed(0)}`;
      }
      const color = pick(r, c.slice(1));
      const width = 1 + r() * 5;
      const opacity = 0.25 + r() * 0.6;
      return `<path d="${d}" stroke="${color}" stroke-width="${width * 4}" fill="none" opacity="${opacity * 0.18}"/>` +
        `<path d="${d}" stroke="${color}" stroke-width="${width}" fill="none" opacity="${opacity}"/>`;
    }).join('');
  },
  artDeco: (r, c) => {
    let out = rect(c[0]);
    const s = 120;
    for (let row = 0, y = 0; y < H + s; y += s / 2, row++) {
      for (let x = row % 2 ? s / 2 : 0; x < W + s; x += s) {
        out += range(4).map((i) => `<path d="M${x - s / 2 + i * 12} ${y}a${s / 2 - i * 12} ${s / 2 - i * 12} 0 0 1 ${s - i * 24} 0" fill="${i ? 'none' : c[0]}" stroke="${c[1 + (i % 2)]}" stroke-width="3"/>`).join('');
      }
    }
    return out;
  },
  bubbles: (r, c) =>
    `<defs>${lin('bg', [c[0], c[1]])}</defs>${rect('url(#bg)')}` +
    scatter(r, 90, (x, y) => { const rad = 4 + r() * 22; return `<circle cx="${x}" cy="${y}" r="${rad}" fill="${c[2]}" fill-opacity="0.25" stroke="${c[3]}" stroke-width="2"/><circle cx="${x - rad * 0.35}" cy="${y - rad * 0.35}" r="${rad * 0.22}" fill="#fff" opacity="0.7"/>`; }),
};

export function renderPattern(name, seed, colors) {
  const pattern = PATTERNS[name];
  if (!pattern) throw new Error(`Unknown pattern: ${name}`);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${pattern(rngFor(seed), colors)}</svg>`;
}
