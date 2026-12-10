import { createClient } from '@supabase/supabase-js';

declare global {
  interface Window {
    /** Set by /config.js: the API address and its public (anon) key. Never a secret. */
    __KEYZAVIA__?: { supabaseUrl: string; anonKey: string };
  }
}

const config = window.__KEYZAVIA__;
if (!config?.supabaseUrl || !config.anonKey) throw new Error('Missing /config.js (API address and public key).');

/**
 * Every read and write goes through the API with the administrator's session: the database rules
 * (RLS) decide, and every write needs the second factor (aal2). The session stays in this browser.
 */
export const supabase = createClient(config.supabaseUrl, config.anonKey, {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true, flowType: 'implicit' },
});

export type Bucket = 'catalog' | 'content';

/** Address of a file of the public bucket (catalog pictures). */
export const publicUrl = (path: string) => supabase.storage.from('catalog').getPublicUrl(path).data.publicUrl;

export async function upload(bucket: Bucket, path: string, file: Blob, contentType: string): Promise<void> {
  const { error } = await supabase.storage.from(bucket).upload(path, file, { contentType, upsert: true, cacheControl: '3600' });
  if (error) throw error;
}

/** Removes files that nothing points to any more; a failure only leaves an unused file behind. */
export async function removeFiles(bucket: Bucket, paths: string[]): Promise<void> {
  if (paths.length) await supabase.storage.from(bucket).remove(paths);
}

/** A private file (backgrounds, fonts, stickers), readable by administrators only. */
export async function download(path: string): Promise<Blob> {
  const { data, error } = await supabase.storage.from('content').download(path);
  if (error) throw error;
  return data;
}

/** Short-lived addresses of private files, to show them in the back-office. */
export async function signedUrls(paths: string[]): Promise<Record<string, string>> {
  if (!paths.length) return {};
  const { data, error } = await supabase.storage.from('content').createSignedUrls(paths, 3600);
  if (error) throw error;
  return Object.fromEntries(data.filter((d) => d.signedUrl).map((d) => [d.path, d.signedUrl]));
}

/** Throws the error of a database call, returns its data otherwise. */
export function must<T>(result: { data: T | null; error: unknown }): T {
  if (result.error) throw result.error;
  return result.data as T;
}
