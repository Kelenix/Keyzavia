/** Typed view of `keyboard-theme.schema.json` (schemaVersion 1). */

export type Color = string;

export type KeyShape = 'rounded' | 'square' | 'pill' | 'soft' | 'circle' | 'outline' | 'underline' | 'bubble';

export interface ThemeConfig {
  schemaVersion: 1;
  background: {
    type: 'color' | 'gradient' | 'image';
    color?: Color;
    gradient?: { kind?: 'linear' | 'radial'; colors: Color[]; angle?: number };
    image?: string;
    brightness?: number;
  };
  keys: {
    shape: KeyShape;
    radius?: number;
    color: Color;
    opacity?: number;
    pressedColor?: Color;
    border?: { color?: Color; width?: number };
    shadow?: boolean;
  };
  specialKeys?: { color?: Color; textColor?: Color };
  text: { color: Color; font?: string; size?: number };
  spacing?: { horizontal?: number; vertical?: number };
  toolbar?: { background?: Color; iconColor?: Color };
  suggestionBar?: { textColor?: Color; highlightColor?: Color };
  effects?: { press?: 'none' | 'pop' | 'glow' | 'ripple' };
  sound?: { id?: string; volume?: number };
  haptics?: { enabled?: boolean; intensity?: number };
}

/** Font slug → CSS/SVG family name. Unknown slugs fall back to Inter. */
export const FONT_FAMILIES: Record<string, string> = {
  inter: 'Inter',
  comfortaa: 'Comfortaa',
  orbitron: 'Orbitron',
  'playfair-display': 'Playfair Display',
  pacifico: 'Pacifico',
};

/** Default corner radius (dp) of each key shape when `keys.radius` is absent. */
export const SHAPE_RADIUS: Record<KeyShape, number> = {
  rounded: 8,
  square: 2,
  pill: 99,
  soft: 14,
  circle: 99,
  outline: 8,
  underline: 0,
  bubble: 18,
};
