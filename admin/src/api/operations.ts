import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { must, supabase } from '../lib/supabase';
import type { AppNotification, I18n } from '../lib/types';

// Dashboard (§15.2) ----------------------------------------------------------------------------

export interface Dashboard {
  since: string;
  installations: number;
  activeToday: number;
  activeMonth: number;
  activeInPeriod: number;
  keyboardsEnabled: number;
  activationRate: number;
  /** Installations first seen N days ago or more in the period, and the share seen again N days later. */
  retention: Record<'d1' | 'd7' | 'd30', { cohort: number; rate: number }>;
  liveThemes: number;
  downloads: number;
  /** From the statistics of adults who said yes only (ADR-053). */
  themesViewed: number;
  themesApplied: number;
  statisticsInstallations: number;
  purchases: number;
  activeSubscriptions: number;
  churnRate: number;
  buyers: number;
  conversionRate: number;
  daily: { day: string; installations: number; downloads: number; purchases: number }[];
  popularThemes: { id: string; slug: string; name: I18n; downloads: number }[];
}

export const useDashboard = (days: number) =>
  useQuery({
    queryKey: ['dashboard', days],
    placeholderData: keepPreviousData,
    queryFn: async () => must(await supabase.rpc('admin_dashboard', { days })) as Dashboard,
  });

// Configuration (§15.6) ------------------------------------------------------------------------

export type Settings = Record<string, Record<string, unknown>>;

export const useSettings = () =>
  useQuery({
    queryKey: ['settings'],
    queryFn: async () => {
      const rows = must(await supabase.from('app_settings').select('key,value')) as { key: string; value: Record<string, unknown> }[];
      return Object.fromEntries(rows.map((r) => [r.key, r.value])) as Settings;
    },
  });

/** Replaces the edited keys of a setting; keys unknown to this form are kept. */
export async function saveSetting(key: string, current: Record<string, unknown> | undefined, edited: Record<string, unknown>) {
  // Every setting exists: the default settings are installed in every environment (00_settings.sql).
  must(await supabase.from('app_settings').update({ value: { ...current, ...edited } }).eq('key', key).select('key').single());
}

export interface Collection {
  id: string;
  slug: string;
  kind: 'featured' | 'seasonal' | 'editorial';
  name: I18n;
  description: I18n | null;
  starts_at: string | null;
  ends_at: string | null;
  position: number;
  is_active: boolean;
  collection_items: { theme_id: string | null; position: number }[];
}

export const useCollections = () =>
  useQuery({
    queryKey: ['collections'],
    queryFn: async () =>
      must(await supabase.from('collections').select('*,collection_items(theme_id,position)').order('position')) as Collection[],
  });

export interface CollectionInput {
  slug: string;
  kind: Collection['kind'];
  name: I18n;
  starts_at: string | null;
  ends_at: string | null;
  is_active: boolean;
  themeIds: string[];
}

/** A collection and its themes, in the order chosen. */
export async function saveCollection(existing: Collection | null, input: CollectionInput): Promise<void> {
  const { themeIds, ...row } = input;
  const id = existing?.id ??
    (must(await supabase.from('collections').insert(row).select('id').single()) as { id: string }).id;
  if (existing) must(await supabase.from('collections').update(row).eq('id', id).select('id').single());
  const before = (existing?.collection_items ?? []).filter((i) => i.theme_id)
    .sort((a, b) => a.position - b.position).map((i) => i.theme_id);
  if (before.join() === themeIds.join()) return;
  must(await supabase.from('collection_items').delete().eq('collection_id', id));
  if (themeIds.length) {
    must(await supabase.from('collection_items').insert(themeIds.map((theme_id, position) => ({ collection_id: id, theme_id, position }))));
  }
}

/** Every theme, for the pickers (name and status only). */
export const useThemeChoices = () =>
  useQuery({
    queryKey: ['theme-choices'],
    queryFn: async () =>
      must(await supabase.from('themes').select('id,slug,name,status,access_type').order('slug')) as {
        id: string;
        slug: string;
        name: I18n;
        status: string;
        access_type: string;
      }[],
  });

// Audit log --------------------------------------------------------------------------------------

export const AUDIT_PAGE_SIZE = 30;

export interface AuditEntry {
  id: number;
  actor_id: string | null;
  action: 'insert' | 'update' | 'delete';
  entity: string;
  entity_id: string;
  before: Record<string, unknown> | null;
  after: Record<string, unknown> | null;
  created_at: string;
}

export const useAudit = (params: { entity: string | null; page: number }) =>
  useQuery({
    queryKey: ['audit', params],
    placeholderData: keepPreviousData,
    queryFn: async () => {
      let query = supabase.from('audit_logs').select('*', { count: 'exact' });
      if (params.entity) query = query.eq('entity', params.entity);
      const from = (params.page - 1) * AUDIT_PAGE_SIZE;
      const { data, error, count } = await query.order('created_at', { ascending: false }).range(from, from + AUDIT_PAGE_SIZE - 1);
      if (error) throw error;
      return { rows: data as AuditEntry[], total: count ?? 0 };
    },
  });

export const useAdministrators = () =>
  useQuery({
    queryKey: ['administrators'],
    queryFn: async () => {
      const rows = must(await supabase.from('administrators').select('user_id,display_name')) as { user_id: string; display_name: string }[];
      return new Map(rows.map((r) => [r.user_id, r.display_name]));
    },
  });

/** The fields an audited change modified (all of them for an addition or a removal). */
export function changedFields(entry: Pick<AuditEntry, 'before' | 'after'>): { field: string; before: unknown; after: unknown }[] {
  const keys = new Set([...Object.keys(entry.before ?? {}), ...Object.keys(entry.after ?? {})]);
  keys.delete('updated_at');
  return [...keys]
    .filter((k) => JSON.stringify(entry.before?.[k]) !== JSON.stringify(entry.after?.[k]))
    .sort()
    .map((field) => ({ field, before: entry.before?.[field], after: entry.after?.[field] }));
}

// Notifications (§11, ADR-056) ----------------------------------------------------------------------

export const useNotifications = () =>
  useQuery({
    queryKey: ['notifications'],
    queryFn: async () =>
      must(
        await supabase
          .from('notifications')
          .select('id,slug,title,body,link,audience,status,published_at,ends_at')
          .order('created_at', { ascending: false }),
      ) as AppNotification[],
  });

export type NotificationInput = Pick<AppNotification, 'slug' | 'title' | 'body' | 'link' | 'audience' | 'ends_at'>;

/** Saves the texts; publication goes through the status buttons. */
export async function saveNotification(id: string | null, input: NotificationInput): Promise<void> {
  const query = id ? supabase.from('notifications').update(input).eq('id', id) : supabase.from('notifications').insert(input);
  must(await query.select('id').single());
}
