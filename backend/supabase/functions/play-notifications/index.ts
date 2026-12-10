// Google Play's real-time developer notifications (RTDN), pushed by Pub/Sub (ADR-049). A
// notification is only a signal: the subscription's state is read again from Google Play before
// anything is written, so a forged notification cannot grant anything.
//
// POST /functions/v1/play-notifications?token=<PLAY_NOTIFICATIONS_TOKEN>  (Pub/Sub push message)
// 200 {handled} handled or nothing to do · 401 wrong token · 500 temporary failure: Pub/Sub retries.
import { PACKAGE_NAME, storeFor, syncSubscription } from '../_shared/billing.ts';
import { sha256Hex } from '../_shared/crypto.ts';
import { SUBSCRIPTION_EVENTS } from '../_shared/play.ts';
import { fail, rpc } from '../_shared/server.ts';

const SECRET = Deno.env.get('PLAY_NOTIFICATIONS_TOKEN') ?? '';

/** Compares digests, so that the time taken says nothing about the secret. */
async function authorized(req: Request): Promise<boolean> {
  const given = new URL(req.url).searchParams.get('token') ?? '';
  return SECRET.length >= 32 && await sha256Hex(given) === await sha256Hex(SECRET);
}

type Notification = {
  packageName?: string;
  subscriptionNotification?: { notificationType: number; purchaseToken: string; subscriptionId: string };
  voidedPurchaseNotification?: { purchaseToken: string };
  testNotification?: unknown;
};

const handled = (done: boolean) => Response.json({ handled: done });

Deno.serve(async (req) => {
  if (req.method !== 'POST') return fail(405, 'method_not_allowed');
  if (!await authorized(req)) return fail(401, 'unauthorized');
  const message = (await req.json().catch(() => null))?.message;
  const messageId: unknown = message?.messageId;
  let notification: Notification;
  try {
    notification = JSON.parse(atob(message.data));
  } catch {
    // Acknowledged all the same: a message that cannot be read would be sent again for days.
    console.error('play-notifications: unreadable message');
    return handled(false);
  }
  if (typeof messageId !== 'string' || notification.packageName !== PACKAGE_NAME) return handled(false);
  try {
    const subscription = notification.subscriptionNotification;
    if (subscription) {
      const store = await storeFor(subscription.purchaseToken);
      if (!store) return handled(false);
      const record = await syncSubscription(store, subscription.subscriptionId, subscription.purchaseToken, {
        userId: null,
        event: SUBSCRIPTION_EVENTS[subscription.notificationType] ?? null,
        notificationId: messageId,
      });
      return handled(record !== null);
    }
    if (notification.voidedPurchaseNotification) {
      const voided = await rpc<string | null>('billing_record_voided', {
        p_token_hash: await sha256Hex(notification.voidedPurchaseNotification.purchaseToken),
        p_notification_id: messageId,
      });
      return handled(voided !== null);
    }
    if (notification.testNotification) console.log('play-notifications: test notification received');
    return handled(false);
  } catch (error) {
    // No token in the logs: only which step failed.
    console.error('play-notifications failed', String(error));
    return fail(500, 'internal_error');
  }
});
