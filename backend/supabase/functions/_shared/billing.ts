// What the billing functions share: the store that issued a token, and the recording of a
// subscription's state as the store gives it (ADR-043, ADR-048, ADR-049).
import { importPrivateKey, publicKeyOf, sha256Hex } from './crypto.ts';
import { MOCK_TOKEN_PREFIX, type MockMemory, mockPlay } from './mock-play.ts';
import { googlePlay, type PlayStore, readSubscription, type SubscriptionRecord } from './play.ts';
import { MOCKS_ALLOWED, rpc, SERVICE_HEADERS, SUPABASE_URL } from './server.ts';

export const PACKAGE_NAME = Deno.env.get('GOOGLE_PLAY_PACKAGE') ?? 'com.keyzavia.app';
const SERVICE_ACCOUNT = Deno.env.get('GOOGLE_PLAY_SERVICE_ACCOUNT') ?? '';
const real = SERVICE_ACCOUNT ? googlePlay(PACKAGE_NAME, SERVICE_ACCOUNT) : null;

const MOCK_BUCKET = 'mock-play';
const mockObject = (key: string) => `${SUPABASE_URL}/storage/v1/object/${MOCK_BUCKET}/subscriptions/${key}.json`;
let mockBucket: Promise<void> | undefined;

/** The simulation's memory of subscriptions, "on Google's side": a private folder of the storage,
 * created by the simulation itself, so that it never exists in production (ADR-049). */
export const mockMemory: MockMemory = {
  async read(key) {
    const res = await fetch(mockObject(key), { headers: SERVICE_HEADERS });
    if (res.status === 400 || res.status === 404) {
      await res.body?.cancel();
      return null;
    }
    if (!res.ok) throw new Error(`mock memory ${res.status}`);
    return await res.json();
  },
  async write(key, subscription) {
    // Answers 400 or 409 once the bucket exists.
    mockBucket ??= fetch(`${SUPABASE_URL}/storage/v1/bucket`, {
      method: 'POST',
      headers: { ...SERVICE_HEADERS, 'Content-Type': 'application/json' },
      body: JSON.stringify({ id: MOCK_BUCKET, name: MOCK_BUCKET, public: false }),
    }).then((res) => res.body?.cancel());
    await mockBucket;
    const res = await fetch(mockObject(key), {
      method: 'POST',
      headers: { ...SERVICE_HEADERS, 'Content-Type': 'application/json', 'x-upsert': 'true' },
      body: JSON.stringify(subscription),
    });
    await res.body?.cancel();
    if (!res.ok) throw new Error(`mock memory ${res.status}`);
  },
};

const simulated = MOCKS_ALLOWED
  ? importPrivateKey(Deno.env.get('MOCK_SIGNING_KEY')!).then(publicKeyOf).then((key) => mockPlay(key, mockMemory))
  : null;

/** The store that issued [token]: simulated tokens are only read where simulations are allowed. */
export async function storeFor(token: string): Promise<PlayStore | null> {
  if (token.startsWith(MOCK_TOKEN_PREFIX) && simulated) return await simulated;
  return real;
}

/** States in which a subscription gives access to Keyzavia Plus (ADR-048). */
export const ACCESS_STATES = ['active', 'grace_period', 'canceled'];

/**
 * Reads the subscription behind [token] from [store] and records it with its right (ADR-048).
 * [userId] is the caller who has it checked, null for a notification; [event] is the notification's.
 * Returns what was recorded, or null when the store does not know this token for [productId] or
 * nobody is known to own it yet.
 */
export async function syncSubscription(
  store: PlayStore,
  productId: string,
  token: string,
  { userId, event = null, notificationId = null }: { userId: string | null; event?: string | null; notificationId?: string | null },
): Promise<SubscriptionRecord | null> {
  const subscription = await store.subscription(token);
  const record = subscription && readSubscription(subscription, Date.now());
  if (!record || record.productId !== productId) return null;
  // Google Play shows a revoked subscription as expired: only its notification says so.
  const state = event === 'revoked' ? 'revoked' : record.state;
  const id = await rpc<string | null>('billing_record_subscription', {
    p_user: userId,
    p_product: productId,
    p_token_hash: await sha256Hex(token),
    p_linked_token_hash: record.linkedToken ? await sha256Hex(record.linkedToken) : null,
    p_order_id: record.orderId,
    p_state: state,
    p_auto_renewing: record.autoRenewing,
    p_started_at: record.startedAt,
    p_expires_at: record.expiresAt,
    p_event: event,
    p_notification_id: notificationId,
    p_environment: store.environment(subscription),
  });
  if (!id) return null;
  // Google refunds a subscription left unacknowledged for 3 days. A failure here is retried by the
  // next check of the same subscription (the app's restore at start-up, or a notification).
  if (!record.acknowledged && ACCESS_STATES.includes(state)) {
    try {
      await store.acknowledgeSubscription(productId, token);
    } catch (error) {
      console.error('subscription acknowledge failed', String(error));
    }
  }
  return { ...record, state };
}
