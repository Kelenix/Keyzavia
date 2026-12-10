import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { supabase } from '../lib/supabase';
import type { I18n } from '../lib/types';
import { searchTerm } from './themes';

/**
 * Verified transactions (§15.5), read only: the database refuses any write from the back-office;
 * only the server functions that check Google Play write them (ADR-008, ADR-016).
 */
export const SALES_PAGE_SIZE = 25;

export interface Entitlement {
  scope: 'plus' | 'remove_ads' | 'content';
  ends_at: string | null;
  revoked_at: string | null;
}

interface SaleProduct {
  store_product_id: string;
  name: I18n;
}

export interface Purchase {
  id: string;
  order_id: string | null;
  state: 'pending' | 'purchased' | 'cancelled' | 'refunded' | 'revoked';
  acknowledged: boolean;
  price_micros: number | null;
  currency: string | null;
  purchased_at: string;
  refunded_at: string | null;
  revoked_at: string | null;
  environment: 'production' | 'test' | 'mock';
  product: SaleProduct | null;
  entitlements: Entitlement[];
}

export interface Subscription {
  id: string;
  latest_order_id: string | null;
  state: 'pending' | 'active' | 'grace_period' | 'on_hold' | 'paused' | 'canceled' | 'expired' | 'revoked';
  auto_renewing: boolean;
  started_at: string;
  expires_at: string;
  canceled_at: string | null;
  last_event: string | null;
  environment: Purchase['environment'];
  product: SaleProduct | null;
  entitlements: Entitlement[];
}

export interface SalesParams {
  search: string;
  state: string | null;
  page: number;
}

async function page<T>(table: 'purchases' | 'subscriptions', columns: string, orderId: string, date: string, params: SalesParams) {
  let query = supabase.from(table).select(columns, { count: 'exact' });
  const term = searchTerm(params.search).replace(/ /g, '');
  if (term) query = query.ilike(orderId, `%${term}%`);
  if (params.state) query = query.eq('state', params.state);
  const from = (params.page - 1) * SALES_PAGE_SIZE;
  const { data, error, count } = await query.order(date, { ascending: false }).range(from, from + SALES_PAGE_SIZE - 1);
  if (error) throw error;
  return { rows: data as unknown as T[], total: count ?? 0 };
}

const RIGHTS = 'product:products(store_product_id,name),entitlements(scope,ends_at,revoked_at)';

export const usePurchases = (params: SalesParams) =>
  useQuery({
    queryKey: ['purchases', params],
    placeholderData: keepPreviousData,
    queryFn: () =>
      page<Purchase>(
        'purchases',
        `id,order_id,state,acknowledged,price_micros,currency,purchased_at,refunded_at,revoked_at,environment,${RIGHTS}`,
        'order_id',
        'purchased_at',
        params,
      ),
  });

export const useSubscriptions = (params: SalesParams) =>
  useQuery({
    queryKey: ['subscriptions', params],
    placeholderData: keepPreviousData,
    queryFn: () =>
      page<Subscription>(
        'subscriptions',
        `id,latest_order_id,state,auto_renewing,started_at,expires_at,canceled_at,last_event,environment,${RIGHTS}`,
        'latest_order_id',
        'started_at',
        params,
      ),
  });
