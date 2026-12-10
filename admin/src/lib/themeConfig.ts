import type { KeyShape, ThemeConfig } from './types';

/** A new theme starts in the brand colors (INTAKE §2). */
export const DEFAULT_CONFIG: ThemeConfig = {
  schemaVersion: 1,
  background: {
    type: 'gradient',
    color: '#2563EB',
    gradient: { kind: 'linear', colors: ['#2563EB', '#00BFA6'], angle: 135 },
    brightness: 0,
  },
  keys: { shape: 'rounded', color: '#FFFFFF', opacity: 0.92, shadow: true },
  specialKeys: { color: '#DCE6FE', textColor: '#14243B' },
  text: { color: '#14243B', font: 'inter', size: 1 },
  effects: { press: 'pop' },
};

export const KEY_SHAPES: { value: KeyShape; label: string }[] = [
  { value: 'rounded', label: 'Arrondie' },
  { value: 'square', label: 'Carrée' },
  { value: 'pill', label: 'Pilule' },
  { value: 'soft', label: 'Douce' },
  { value: 'circle', label: 'Ronde' },
  { value: 'outline', label: 'Contour' },
  { value: 'underline', label: 'Soulignée' },
  { value: 'bubble', label: 'Bulle' },
];

export const PRESS_EFFECTS = [
  { value: 'none', label: 'Aucun' },
  { value: 'pop', label: 'Rebond' },
  { value: 'glow', label: 'Halo' },
  { value: 'ripple', label: 'Onde' },
];

/**
 * The configuration as the form edits it: every optional group present, empty strings for the
 * colors not set. Keys the form does not show (spacing, vibration…) are kept as they are.
 */
export function toFormConfig(config: ThemeConfig): ThemeConfig {
  return {
    ...config,
    background: {
      color: '#2563EB',
      brightness: 0,
      ...config.background,
      gradient: { kind: 'linear', colors: ['#2563EB', '#00BFA6'], angle: 135, ...config.background.gradient },
    },
    keys: { opacity: 1, shadow: false, pressedColor: '', ...config.keys, border: { color: '', width: 0, ...config.keys.border } },
    specialKeys: { color: '', textColor: '', ...config.specialKeys },
    text: { font: 'inter', size: 1, ...config.text },
    toolbar: { background: '', iconColor: '', ...config.toolbar },
    suggestionBar: { textColor: '', highlightColor: '', ...config.suggestionBar },
    effects: { press: 'pop', ...config.effects },
    sound: { id: '', volume: 0.6, ...config.sound },
  };
}

const isEmptyObject = (value: unknown) =>
  typeof value === 'object' && value !== null && !Array.isArray(value) && Object.keys(value).length === 0;

function prune(value: unknown): unknown {
  if (Array.isArray(value)) return value.map(prune);
  if (typeof value !== 'object' || value === null) return value;
  const entries = Object.entries(value)
    .map(([k, v]) => [k, prune(v)] as const)
    .filter(([, v]) => v !== '' && v !== undefined && v !== null && !isEmptyObject(v));
  return Object.fromEntries(entries);
}

/**
 * The configuration saved: empty colors removed (the shared schema refuses them), and only the
 * parts of the chosen background kept. A border without width and a sound without id are dropped.
 */
export function cleanConfig(form: ThemeConfig): ThemeConfig {
  const config = structuredClone(form);
  const { background } = config;
  if (background.type !== 'gradient') delete background.gradient;
  else if (background.gradient?.kind === 'radial') delete background.gradient.angle;
  if (background.type !== 'image') delete background.image;
  if (!config.keys.border?.width) delete config.keys.border;
  if (!config.sound?.id) delete config.sound;
  return prune(config) as ThemeConfig;
}

export const HEX_COLOR = /^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/;

const stable = (value: unknown): string =>
  Array.isArray(value)
    ? `[${value.map(stable).join()}]`
    : value && typeof value === 'object'
      ? `{${Object.keys(value)
          .sort()
          .map((k) => `${JSON.stringify(k)}:${stable((value as Record<string, unknown>)[k])}`)
          .join()}}`
      : JSON.stringify(value);

/** The same JSON value, whatever the order of the keys. */
export const sameJson = (a: unknown, b: unknown) => stable(a) === stable(b);
