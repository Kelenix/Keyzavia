// Original 512×512 stickers drawn from code (ADR-014): a free "moods" pack and a premium "words" pack.
import { resolve } from 'node:path';
import { ROOT, textPath } from '../lib/svg.mjs';

const S = 512;
const C = S / 2;
const INK = '#2B2B3A';
const OUTLINE = 18;

const svg = (body) =>
  `<svg xmlns="http://www.w3.org/2000/svg" width="${S}" height="${S}" viewBox="0 0 ${S} ${S}"><defs><filter id="sh" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="8" stdDeviation="10" flood-color="#000" flood-opacity="0.22"/></filter></defs>${body}</svg>`;

// --- Moods pack -----------------------------------------------------------------------------
const EYES = {
  dot: `<circle cx="-62" cy="-30" r="20" fill="${INK}"/><circle cx="62" cy="-30" r="20" fill="${INK}"/>`,
  big: `<ellipse cx="-62" cy="-34" rx="28" ry="38" fill="#fff" stroke="${INK}" stroke-width="8"/><ellipse cx="62" cy="-34" rx="28" ry="38" fill="#fff" stroke="${INK}" stroke-width="8"/><circle cx="-58" cy="-26" r="14" fill="${INK}"/><circle cx="58" cy="-26" r="14" fill="${INK}"/>`,
  happy: `<path d="M-90-24q28-36 56 0M34-24q28-36 56 0" stroke="${INK}" stroke-width="14" fill="none" stroke-linecap="round"/>`,
  closed: `<path d="M-90-28h56M34-28h56" stroke="${INK}" stroke-width="14" stroke-linecap="round"/>`,
  wink: `<circle cx="-62" cy="-30" r="20" fill="${INK}"/><path d="M34-26q28 20 56 0" stroke="${INK}" stroke-width="14" fill="none" stroke-linecap="round"/>`,
  heart: [-62, 62].map((x) => `<path transform="translate(${x} -34) scale(1.5)" d="M0 12C-14 0-22-6-22-16a11 11 0 0 1 22-4a11 11 0 0 1 22 4C22-6 14 0 0 12z" fill="#E63962"/>`).join(''),
  star: [-62, 62].map((x) => `<path transform="translate(${x} -32)" d="M0-30L9-10L31-9L14 5L20 27L0 15L-20 27L-14 5L-31-9L-9-10Z" fill="#FFB300" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>`).join(''),
  x: `<path d="M-82-50l40 40M-42-50l-40 40M42-50l40 40M82-50l-40 40" stroke="${INK}" stroke-width="13" stroke-linecap="round"/>`,
  glasses: `<rect x="-118" y="-62" width="98" height="62" rx="20" fill="${INK}"/><rect x="20" y="-62" width="98" height="62" rx="20" fill="${INK}"/><path d="M-20-44h40" stroke="${INK}" stroke-width="12"/><path d="M-100-50l26 0" stroke="#fff" stroke-width="8" stroke-linecap="round" opacity="0.7"/>`,
  sad: `<circle cx="-62" cy="-24" r="18" fill="${INK}"/><circle cx="62" cy="-24" r="18" fill="${INK}"/><path d="M-96-70l40-14M96-70l-40-14" stroke="${INK}" stroke-width="11" stroke-linecap="round"/>`,
  angry: `<circle cx="-62" cy="-20" r="18" fill="${INK}"/><circle cx="62" cy="-20" r="18" fill="${INK}"/><path d="M-100-74l58 24M100-74l-58 24" stroke="${INK}" stroke-width="13" stroke-linecap="round"/>`,
  spiral: [-62, 62].map((x) => `<path transform="translate(${x} -30)" d="M0 0a6 6 0 0 1 12 0a12 12 0 0 1-24 0a18 18 0 0 1 36 0a24 24 0 0 1-48 0" stroke="${INK}" stroke-width="7" fill="none" stroke-linecap="round"/>`).join(''),
  side: `<ellipse cx="-62" cy="-30" rx="26" ry="30" fill="#fff" stroke="${INK}" stroke-width="7"/><ellipse cx="62" cy="-30" rx="26" ry="30" fill="#fff" stroke="${INK}" stroke-width="7"/><circle cx="-46" cy="-30" r="12" fill="${INK}"/><circle cx="78" cy="-30" r="12" fill="${INK}"/>`,
  tears: `<path d="M-90-30h56M34-30h56" stroke="${INK}" stroke-width="13" stroke-linecap="round"/><path d="M-62-14v90M62-14v90" stroke="#4FC3F7" stroke-width="22" stroke-linecap="round"/>`,
};
const MOUTHS = {
  smile: `<path d="M-60 40q60 54 120 0" stroke="${INK}" stroke-width="14" fill="none" stroke-linecap="round"/>`,
  grin: `<path d="M-74 30h148q-8 82-74 82t-74-82z" fill="${INK}"/><path d="M-44 86q44 28 88 0q-20-20-44-20t-44 20z" fill="#FF6B6B"/>`,
  laugh: `<path d="M-86 20h172q-6 104-86 104t-86-104z" fill="${INK}"/><path d="M-70 20h140v22h-140z" fill="#fff"/><path d="M-46 98q46 32 92 0q-20-24-46-24t-46 24z" fill="#FF6B6B"/>`,
  flat: `<path d="M-50 60h100" stroke="${INK}" stroke-width="14" stroke-linecap="round"/>`,
  frown: `<path d="M-56 84q56-50 112 0" stroke="${INK}" stroke-width="14" fill="none" stroke-linecap="round"/>`,
  o: `<ellipse cx="0" cy="66" rx="30" ry="38" fill="${INK}"/>`,
  small: `<ellipse cx="0" cy="60" rx="16" ry="12" fill="${INK}"/>`,
  tongue: `<path d="M-60 40q60 54 120 0" stroke="${INK}" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M-4 62h44v24a22 22 0 0 1-44 0z" fill="#FF6B8B" stroke="${INK}" stroke-width="7"/>`,
  kiss: `<path d="M-6 36q36 10 0 30q36 10 0 30" stroke="${INK}" stroke-width="13" fill="none" stroke-linecap="round"/>`,
  wavy: `<path d="M-64 64q16-20 32 0t32 0t32 0t32 0" stroke="${INK}" stroke-width="12" fill="none" stroke-linecap="round"/>`,
  teeth: `<rect x="-74" y="34" width="148" height="56" rx="20" fill="#fff" stroke="${INK}" stroke-width="10"/><path d="M-74 62h148M-37 34v56M0 34v56M37 34v56" stroke="${INK}" stroke-width="6"/>`,
  smirk: `<path d="M-40 62q60 10 90-28" stroke="${INK}" stroke-width="14" fill="none" stroke-linecap="round"/>`,
};
const EXTRAS = {
  blush: `<ellipse cx="-110" cy="24" rx="30" ry="18" fill="#FF6B8B" opacity="0.55"/><ellipse cx="110" cy="24" rx="30" ry="18" fill="#FF6B8B" opacity="0.55"/>`,
  tear: `<path d="M108-6q14 24 0 34q-14-10 0-34z" fill="#4FC3F7" stroke="${INK}" stroke-width="5"/>`,
  sweat: `<path d="M120-120q26 40 0 58q-26-18 0-58z" fill="#8FD3FF" stroke="${INK}" stroke-width="6"/>`,
  zzz: `<text x="100" y="-120" font-family="Inter" font-weight="700" font-size="64" fill="${INK}">z</text><text x="150" y="-170" font-family="Inter" font-weight="700" font-size="44" fill="${INK}">z</text>`,
  hat: `<path d="M-40-160L20-280L70-150z" fill="#2563EB" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/><circle cx="20" cy="-284" r="20" fill="#FFD166" stroke="${INK}" stroke-width="7"/><path d="M-20-190l70 14" stroke="#FFD166" stroke-width="12"/>`,
  sparkle: [[140, -150, 1], [-150, -120, 0.7], [160, 90, 0.6]].map(([x, y, s]) => `<path transform="translate(${x} ${y}) scale(${s})" d="M0-40Q6-6 40 0Q6 6 0 40Q-6 6-40 0Q-6-6 0-40z" fill="#FFD166" stroke="${INK}" stroke-width="6"/>`).join(''),
  anger: `<path transform="translate(130 -130)" d="M-30-8h20v-22M8-30v20h22M30 8h-20v22M-8 30v-20h-22" stroke="#E53935" stroke-width="11" fill="none" stroke-linecap="round"/>`,
  hearts: [[150, -140, 1], [-160, -100, 0.75]].map(([x, y, s]) => `<path transform="translate(${x} ${y}) scale(${2 * s})" d="M0 12C-14 0-22-6-22-16a11 11 0 0 1 22-4a11 11 0 0 1 22 4C22-6 14 0 0 12z" fill="#E63962" stroke="${INK}" stroke-width="3"/>`).join(''),
};

// [slug, emoji, color, eyes, mouth, extras]
const MOODS = [
  ['happy', '😊', '#FFD166', 'dot', 'smile', ['blush']],
  ['grin', '😀', '#FFD166', 'dot', 'grin', []],
  ['laugh', '😂', '#FFC94D', 'happy', 'laugh', ['tear']],
  ['love', '😍', '#FF8FAB', 'heart', 'grin', []],
  ['wink', '😉', '#FFD166', 'wink', 'smile', []],
  ['cool', '😎', '#4FC3F7', 'glasses', 'smile', []],
  ['kiss', '😘', '#FF9EB5', 'wink', 'kiss', ['hearts']],
  ['star-struck', '🤩', '#FFB347', 'star', 'grin', []],
  ['tongue', '😛', '#A5E887', 'dot', 'tongue', []],
  ['surprised', '😮', '#B39DFF', 'big', 'o', []],
  ['sad', '😢', '#8FB8FF', 'sad', 'frown', ['tear']],
  ['crying', '😭', '#6FA8FF', 'tears', 'o', []],
  ['angry', '😠', '#FF6B6B', 'angry', 'frown', ['anger']],
  ['sleepy', '😴', '#9AA5B1', 'closed', 'small', ['zzz']],
  ['party', '🥳', '#FF8A65', 'happy', 'grin', ['hat', 'sparkle']],
  ['thinking', '🤔', '#FFD166', 'side', 'wavy', []],
  ['shy', '😳', '#FFB3C7', 'big', 'small', ['blush']],
  ['nervous', '😅', '#FFD166', 'happy', 'grin', ['sweat']],
  ['dizzy', '😵', '#C3A6FF', 'spiral', 'wavy', []],
  ['yummy', '😋', '#FFB347', 'happy', 'tongue', []],
  ['sparkling', '✨', '#00BFA6', 'happy', 'smile', ['sparkle']],
  ['hug', '🤗', '#FFC94D', 'happy', 'grin', ['blush', 'hearts']],
  ['calm', '😌', '#85CDCA', 'closed', 'smile', ['blush']],
  ['meh', '😐', '#B0BEC5', 'dot', 'flat', []],
  ['oops', '😬', '#FFD166', 'big', 'teeth', []],
  ['sick', '🤢', '#9CCC65', 'closed', 'wavy', ['sweat']],
  ['scared', '😱', '#8FD3FF', 'big', 'o', ['sweat']],
  ['smirk', '😏', '#FFB347', 'side', 'smirk', []],
  ['adoring', '🥰', '#8FD3FF', 'happy', 'smile', ['hearts', 'blush']],
  ['knocked-out', '😵‍💫', '#FF8A65', 'x', 'flat', []],
];

function face([, , color, eyes, mouth, extras], index) {
  const shapes = [
    `<circle r="196"/>`,
    `<rect x="-190" y="-180" width="380" height="370" rx="150"/>`,
    `<path d="M0-200C120-200 200-120 196 0C192 130 110 196 0 196S-196 130-196 0S-120-200 0-200z"/>`,
  ];
  const shape = shapes[index % shapes.length];
  return svg(
    `<g transform="translate(${C} ${C + 10})">` +
      `<g filter="url(#sh)" fill="#fff" stroke="#fff" stroke-width="${OUTLINE * 2}" stroke-linejoin="round">${shape}</g>` +
      `<g fill="${color}" stroke="${INK}" stroke-width="8">${shape}</g>` +
      `<ellipse cx="-70" cy="-130" rx="56" ry="26" fill="#fff" opacity="0.35" transform="rotate(-20 -70 -130)"/>` +
      EYES[eyes] + MOUTHS[mouth] + extras.map((e) => EXTRAS[e]).join('') +
      `</g>`,
  );
}

// --- Words pack -----------------------------------------------------------------------------
const JAKARTA = 'PlusJakartaSans-ExtraBold.ttf';
const PACIFICO = resolve(ROOT, 'assets/fonts/catalog/Pacifico-Regular.ttf');
const BUBBLES = ['#2563EB', '#00BFA6', '#FF6B6B', '#FFD166', '#14243B', '#A78BFA'];

// [slug, text, emoji]
const WORDS = [
  ['merci', 'Merci !', '🙏'], ['thanks', 'Thanks!', '🙏'], ['grazie', 'Grazie!', '🙏'],
  ['bravo', 'Bravo !', '👏'], ['lol', 'LOL', '😂'], ['ok', 'OK', '👌'],
  ['coucou', 'Coucou', '👋'], ['hello', 'Hello', '👋'], ['ciao', 'Ciao!', '👋'],
  ['bisous', 'Bisous', '😘'], ['love-you', 'Love you', '❤️'], ['ti-amo', 'Ti amo', '❤️'],
  ['wow', 'Wow', '😮'], ['yes', 'Yes!', '👍'], ['non', 'Non', '🙅'],
  ['nope', 'Nope', '🙅'], ['bonne-nuit', 'Bonne nuit', '🌙'], ['good-night', 'Good night', '🌙'],
  ['buonanotte', 'Buonanotte', '🌙'], ['a-plus', 'À plus', '✌️'], ['see-ya', 'See ya', '✌️'],
  ['a-dopo', 'A dopo', '✌️'], ['trop-bien', 'Trop bien', '🤩'], ['amazing', 'Amazing', '🤩'],
  ['fantastico', 'Fantastico', '🤩'], ['courage', 'Courage !', '💪'], ['you-got-this', 'You got this', '💪'],
  ['forza', 'Forza!', '💪'], ['joyeux-anniv', 'Joyeux anniv’ !', '🎂'], ['happy-birthday', 'Happy birthday', '🎂'],
];

function wordSticker([, text], index) {
  const bubble = BUBBLES[index % BUBBLES.length];
  const ink = bubble === '#FFD166' ? '#14243B' : '#FFFFFF';
  const font = index % 3 === 2 ? PACIFICO : JAKARTA;
  // Never break before French trailing punctuation (« anniv’ ! »).
  const words = text.split(/ (?![!?])/);
  const lines = words.length > 1 && text.length > 9 ? [words.slice(0, Math.ceil(words.length / 2)).join(' '), words.slice(Math.ceil(words.length / 2)).join(' ')] : [text];
  const maxWidth = 380;
  const probe = Math.max(...lines.map((line) => textPath(font, line, 0, 0, 100).width));
  const size = Math.min(150, (maxWidth / probe) * 100, 230 / (lines.length * 1.1));
  const lineH = size * 1.05;
  const top = C - 20 - ((lines.length - 1) * lineH) / 2 + size * 0.35;
  const paths = lines
    .map((line, i) => {
      const width = textPath(font, line, 0, 0, size).width;
      return textPath(font, line, C - width / 2, top + i * lineH, size).d;
    })
    .join('');
  const tilt = ((index * 37) % 11) - 5;
  const body = `<path d="M70 110h372a50 50 0 0 1 50 50v190a50 50 0 0 1-50 50H230l-70 70v-70H70a50 50 0 0 1-50-50V160a50 50 0 0 1 50-50z"/>`;
  return svg(
    `<g transform="rotate(${tilt} ${C} ${C})">` +
      `<g filter="url(#sh)" fill="#fff" stroke="#fff" stroke-width="${OUTLINE * 2}" stroke-linejoin="round">${body}</g>` +
      `<g fill="${bubble}">${body}</g>` +
      `<path d="${paths}" fill="${ink}"/></g>`,
  );
}

export function buildStickers() {
  return [
    { pack: 'keyzavia-moods', items: MOODS.map((m, i) => ({ slug: m[0], emojis: [m[1]], svg: face(m, i) })) },
    { pack: 'hello-words', items: WORDS.map((w, i) => ({ slug: w[0], emojis: [w[2]], svg: wordSticker(w, i) })) },
  ];
}
