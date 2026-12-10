import type { UseFormReturnType } from '@mantine/form';
import type { ThemeInput } from '../../api/themes';
import { cleanI18n } from '../../components/common';
import { SLUG_PATTERN } from '../../lib/format';
import { cleanConfig, DEFAULT_CONFIG, HEX_COLOR, toFormConfig } from '../../lib/themeConfig';
import type { Access, I18n, Theme, ThemeConfig } from '../../lib/types';

export interface Texts {
  fr: string;
  en: string;
  it: string;
}

export interface ThemeForm {
  slug: string;
  name: Texts;
  description: Texts;
  category_id: string | null;
  tags: string[];
  access_type: Access;
  reward_eligible: boolean;
  license: string;
  productId: string | null;
  config: ThemeConfig;
}

export type ThemeFormApi = UseFormReturnType<ThemeForm>;

export const texts = (value?: I18n | null): Texts => ({ fr: value?.fr ?? '', en: value?.en ?? '', it: value?.it ?? '' });

/** The form of a theme; a new theme starts in the brand colors. */
export function formValues(theme: Theme | null, ownProducts: string[]): ThemeForm {
  return {
    slug: theme?.slug ?? '',
    name: texts(theme?.name),
    description: texts(theme?.description),
    category_id: theme?.category_id ?? null,
    tags: theme?.tags ?? [],
    access_type: theme?.access_type ?? 'free',
    reward_eligible: theme?.reward_eligible ?? false,
    license: theme?.license ?? 'Keyzavia original',
    productId: theme?.product_items.map((p) => p.product_id).find((id) => ownProducts.includes(id)) ?? null,
    config: toFormConfig(theme?.config ?? DEFAULT_CONFIG),
  };
}

export function toInput(values: ThemeForm): ThemeInput {
  return {
    slug: values.slug,
    name: cleanI18n(values.name),
    description: cleanI18n(values.description),
    category_id: values.category_id!,
    tags: [...new Set(values.tags.map((t) => t.trim().toLowerCase()).filter(Boolean))],
    access_type: values.access_type,
    reward_eligible: values.reward_eligible,
    license: values.license.trim(),
    config: cleanConfig(values.config),
    productId: values.productId,
  };
}

const REQUIRED_EN = 'Obligatoire en anglais (langue par défaut de l’application).';

/** The errors of the form, by field; empty when the theme can be saved. */
export function validateTheme(values: ThemeForm, hasBackground: boolean): Record<string, string> {
  const errors: Record<string, string> = {};
  if (!SLUG_PATTERN.test(values.slug)) errors.slug = 'Minuscules, chiffres et tirets (ex. aurore-boreale).';
  if (!values.name.en.trim()) errors['name.en'] = REQUIRED_EN;
  if (!values.description.en.trim()) errors['description.en'] = REQUIRED_EN;
  if (!values.category_id) errors.category_id = 'Choisissez une catégorie.';
  if (!values.license.trim()) errors.license = 'Indiquez la licence.';
  if (values.access_type === 'purchase' && !values.productId) errors.productId = 'Choisissez ou créez le produit Google Play.';

  const { config } = values;
  const color = (path: string, value: string | undefined, required = false) => {
    if (value ? !HEX_COLOR.test(value) : required) errors[`config.${path}`] = 'Couleur au format #RRGGBB.';
  };
  if (config.background.type === 'color') color('background.color', config.background.color, true);
  if (config.background.type === 'gradient') {
    config.background.gradient!.colors.forEach((c, i) => color(`background.gradient.colors.${i}`, c, true));
  }
  if (config.background.type === 'image' && !hasBackground) errors['config.background.image'] = 'Ajoutez une image de fond.';
  color('keys.color', config.keys.color, true);
  color('keys.pressedColor', config.keys.pressedColor);
  color('keys.border.color', config.keys.border?.color);
  color('specialKeys.color', config.specialKeys?.color);
  color('specialKeys.textColor', config.specialKeys?.textColor);
  color('text.color', config.text.color, true);
  color('toolbar.background', config.toolbar?.background);
  color('toolbar.iconColor', config.toolbar?.iconColor);
  color('suggestionBar.textColor', config.suggestionBar?.textColor);
  color('suggestionBar.highlightColor', config.suggestionBar?.highlightColor);
  return errors;
}
