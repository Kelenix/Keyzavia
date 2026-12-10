import { describe, expect, it, vi } from 'vitest';

// The API client needs the browser's /config.js; these rules do not call it.
vi.mock('../src/lib/supabase', () => ({ supabase: {}, must: (r: { data: unknown }) => r.data }));

const { isOwnProduct } = await import('../src/api/catalog');
const { pictureVersion } = await import('../src/api/themes');
const { changedFields } = await import('../src/api/operations');
const { cleanConfig, DEFAULT_CONFIG, sameJson, toFormConfig } = await import('../src/lib/themeConfig');
const { formValues, toInput, validateTheme } = await import('../src/pages/theme-editor/form');

describe('pictureVersion: a theme already on phones gets a new version', () => {
  it('overwrites the pictures of a draft or a scheduled theme', () => {
    expect(pictureVersion(null)).toBe(1);
    expect(pictureVersion({ status: 'draft', version: 1 })).toBe(1);
    expect(pictureVersion({ status: 'scheduled', version: 3 })).toBe(3);
  });
  it('makes version n + 1 for a published or archived theme', () => {
    expect(pictureVersion({ status: 'published', version: 1 })).toBe(2);
    expect(pictureVersion({ status: 'archived', version: 4 })).toBe(5);
  });
});

describe('isOwnProduct: the editor never touches packs', () => {
  const product = (themes: (string | null)[]) => ({
    id: 'p', store_product_id: 'kz_x', name: { en: 'X' }, reference_price_micros: null, reference_currency: 'USD',
    product_items: themes.map((theme_id) => ({ theme_id })),
  });
  it('offers a new product or the product of this theme alone', () => {
    expect(isOwnProduct(product([]), 't1')).toBe(true);
    expect(isOwnProduct(product(['t1']), 't1')).toBe(true);
  });
  it('leaves out packs, other themes and other contents', () => {
    expect(isOwnProduct(product(['t1', 't2']), 't1')).toBe(false);
    expect(isOwnProduct(product(['t2']), 't1')).toBe(false);
    expect(isOwnProduct(product([null]), 't1')).toBe(false);
  });
});

describe('theme configuration', () => {
  it('saves only valid parts: no empty color, no unused background', () => {
    const form = toFormConfig(DEFAULT_CONFIG);
    expect(form.keys.pressedColor).toBe('');
    const saved = cleanConfig(form);
    expect(saved.keys.pressedColor).toBeUndefined();
    expect(saved.keys.border).toBeUndefined();
    expect(saved.sound).toBeUndefined();
    expect(saved.background.image).toBeUndefined();
    expect(saved.background.gradient?.colors).toEqual(['#2563EB', '#00BFA6']);
  });

  it('drops the angle of a radial gradient and the gradient of a plain color', () => {
    const radial = toFormConfig({ ...DEFAULT_CONFIG, background: { type: 'gradient', gradient: { kind: 'radial', colors: ['#000000', '#FFFFFF'] } } });
    expect(cleanConfig(radial).background.gradient?.angle).toBeUndefined();
    const plain = toFormConfig({ ...DEFAULT_CONFIG, background: { type: 'color', color: '#112233' } });
    expect(cleanConfig(plain).background.gradient).toBeUndefined();
  });

  it('sees an unchanged look as unchanged, whatever the key order (no needless new version)', () => {
    const reversed = (value: unknown): unknown =>
      value && typeof value === 'object' && !Array.isArray(value)
        ? Object.fromEntries(Object.entries(value).reverse().map(([k, v]) => [k, reversed(v)]))
        : value;
    const stored = reversed(DEFAULT_CONFIG) as typeof DEFAULT_CONFIG;
    expect(JSON.stringify(stored)).not.toBe(JSON.stringify(DEFAULT_CONFIG));
    expect(sameJson(cleanConfig(toFormConfig(stored)), cleanConfig(toFormConfig(DEFAULT_CONFIG)))).toBe(true);
    const changed = { ...DEFAULT_CONFIG, keys: { ...DEFAULT_CONFIG.keys, shape: 'pill' as const } };
    expect(sameJson(cleanConfig(toFormConfig(changed)), cleanConfig(toFormConfig(DEFAULT_CONFIG)))).toBe(false);
  });
});

describe('theme form', () => {
  const valid = () => {
    const values = formValues(null, []);
    values.name.en = 'Aurora';
    values.description.en = 'Northern lights';
    values.slug = 'aurora';
    values.category_id = 'c1';
    return values;
  };

  it('accepts a complete theme and cleans its texts', () => {
    const values = valid();
    values.tags = [' Night ', 'night', 'sky'];
    expect(validateTheme(values, false)).toEqual({});
    const input = toInput(values);
    expect(input.name).toEqual({ en: 'Aurora' });
    expect(input.tags).toEqual(['night', 'sky']);
  });

  it('lists what is missing', () => {
    const values = formValues(null, []);
    values.access_type = 'purchase';
    values.config.text.color = 'blue';
    values.config.background.type = 'image';
    expect(Object.keys(validateTheme(values, false)).sort()).toEqual([
      'category_id', 'config.background.image', 'config.text.color', 'description.en', 'name.en', 'productId', 'slug',
    ]);
  });
});

describe('changedFields (audit log)', () => {
  it('shows only the fields an update changed', () => {
    const fields = changedFields({
      before: { slug: 'a', status: 'draft', updated_at: '1', config: { x: 1 } },
      after: { slug: 'a', status: 'published', updated_at: '2', config: { x: 2 } },
    });
    expect(fields.map((f) => f.field)).toEqual(['config', 'status']);
  });
  it('shows every field of an addition', () => {
    expect(changedFields({ before: null, after: { slug: 'a', name: 'b' } })).toHaveLength(2);
  });
});
