import type { ThemeConfig } from '../../../shared/theme-schema/src/theme.ts';

export type { KeyShape, ThemeConfig } from '../../../shared/theme-schema/src/theme.ts';

/** A translated text: English is required by the database (`private.is_i18n`). */
export interface I18n {
  fr?: string;
  en: string;
  it?: string;
}

export type Status = 'draft' | 'scheduled' | 'published' | 'archived';
export type Access = 'free' | 'premium' | 'purchase';
export type Audience = 'all' | 'free' | 'plus';

/** A news item of the app's inbox (§11, ADR-056). */
export interface AppNotification {
  id: string;
  slug: string;
  title: I18n;
  body: I18n;
  /** A route of the app, such as /theme/aurora; never an external address. */
  link: string | null;
  audience: Audience;
  status: Status;
  published_at: string | null;
  ends_at: string | null;
}

export interface Category {
  id: string;
  slug: string;
  name: I18n;
  description: I18n | null;
  icon: string | null;
  position: number;
  is_active: boolean;
}

export interface ThemeAsset {
  kind: 'thumbnail' | 'preview' | 'background';
  path: string;
  version: number;
  size_bytes: number;
}

export interface Theme {
  id: string;
  slug: string;
  name: I18n;
  description: I18n;
  category_id: string;
  tags: string[];
  config: ThemeConfig;
  access_type: Access;
  reward_eligible: boolean;
  version: number;
  license: string;
  status: Status;
  published_at: string | null;
  updated_at: string;
  download_count: number;
  theme_assets: ThemeAsset[];
  product_items: { product_id: string }[];
}

export interface Font {
  id: string;
  slug: string;
  family: string;
  access_type: Access;
  is_bundled: boolean;
  file_path: string | null;
  size_bytes: number | null;
  preview_path: string | null;
  license: string;
  status: Status;
  published_at: string | null;
}

export interface Sticker {
  id: string;
  slug: string;
  file_path: string;
  position: number;
}

export interface StickerPack {
  id: string;
  slug: string;
  name: I18n;
  description: I18n | null;
  access_type: Access;
  cover_path: string | null;
  status: Status;
  published_at: string | null;
  stickers: Sticker[];
}

export interface Sound {
  slug: string;
  name: I18n;
  size_bytes: number;
}

export interface Product {
  id: string;
  store_product_id: string;
  name: I18n;
  reference_price_micros: number | null;
  reference_currency: string;
  /** What the product sells: one theme, several (a pack), or another content. */
  product_items: { theme_id: string | null }[];
}

/** The thumbnail of the theme's current version. */
export const thumbnailOf = (theme: Pick<Theme, 'version' | 'theme_assets'>) =>
  theme.theme_assets.find((a) => a.kind === 'thumbnail' && a.version === theme.version)?.path;
