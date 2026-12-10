import { useQuery } from '@tanstack/react-query';
import { must, supabase } from '../lib/supabase';
import type { Category, Font, I18n, Product, Sound } from '../lib/types';

// Publication (§15.3, §15.4) ----------------------------------------------------------------------

export type Publishable = 'themes' | 'fonts' | 'sticker_packs' | 'notifications';
export type StatusAction = 'publish' | 'schedule' | 'cancel' | 'archive' | 'restore';

/**
 * Status changes. Publishing now dates the content (it appears among the new ones); a restored
 * content keeps its first date. Themes and notifications can be scheduled: pg_cron publishes them on time.
 */
export async function changeStatus(table: Publishable, id: string, action: StatusAction, at?: Date): Promise<void> {
  const patch = {
    publish: { status: 'published', published_at: new Date().toISOString() },
    schedule: { status: 'scheduled', published_at: at?.toISOString() },
    cancel: { status: 'draft', published_at: null },
    archive: { status: 'archived' },
    restore: { status: 'published' },
  }[action];
  must(await supabase.from(table).update(patch).eq('id', id).select('id').single());
}

// Categories ---------------------------------------------------------------------------------------

export type CategoryWithCount = Category & { themes: { count: number }[] };

export const useCategories = () =>
  useQuery({
    queryKey: ['categories'],
    queryFn: async () =>
      must(await supabase.from('categories').select('*,themes(count)').order('position').order('slug')) as CategoryWithCount[],
  });

export type CategoryInput = Omit<Category, 'id'>;

export async function saveCategory(id: string | null, input: CategoryInput): Promise<void> {
  const query = id ? supabase.from('categories').update(input).eq('id', id) : supabase.from('categories').insert(input);
  must(await query.select('id').single());
}

// Lists used by the forms ----------------------------------------------------------------------------

export const useFonts = () =>
  useQuery({
    queryKey: ['fonts'],
    queryFn: async () => must(await supabase.from('fonts').select('*').order('position').order('family')) as Font[],
  });

export const useSounds = () =>
  useQuery({
    queryKey: ['sounds'],
    queryFn: async () =>
      must(await supabase.from('sounds').select('slug,name,size_bytes').eq('status', 'published').order('position')) as Sound[],
  });

/** Google Play products sold alone (§12): one-time purchases of a catalog item. */
export const useContentProducts = () =>
  useQuery({
    queryKey: ['products'],
    queryFn: async () =>
      must(
        await supabase
          .from('products')
          .select('id,store_product_id,name,reference_price_micros,reference_currency,product_items(theme_id)')
          .eq('kind', 'content')
          .eq('is_active', true)
          .order('store_product_id'),
      ) as Product[],
  });

/** A product row. The same product must be created in the Play Console (manual task). */
export async function createProduct(input: { storeProductId: string; name: I18n; priceMicros: number | null }): Promise<string> {
  const row = must(
    await supabase
      .from('products')
      .insert({
        store_product_id: input.storeProductId,
        type: 'one_time',
        kind: 'content',
        name: input.name,
        reference_price_micros: input.priceMicros,
        reference_currency: 'USD',
      })
      .select('id')
      .single(),
  ) as { id: string };
  return row.id;
}

/**
 * The products a theme can be sold as alone: no content yet, or this theme only. Packs (several
 * themes) and the products of other contents are managed apart.
 */
export const isOwnProduct = (product: Product, themeId: string | null) =>
  product.product_items.length === 0 || (product.product_items.length === 1 && product.product_items[0].theme_id === themeId);

/** Google Play product ids: lower case, digits, dots and underscores, starting with a letter. */
export const PRODUCT_ID_PATTERN = /^[a-z][a-z0-9_.]{2,99}$/;
