// ZamtelDesk server-side notification delivery (FR-06, FR-07, NFR-05).
//
// The app writes a `notifications` document for every event (new complaint,
// assignment, status change, role change). This function delivers each one:
//   * FCM data message to every recipient's device, so the alert appears even
//     when the app is closed (the app shows it with the same id as its own
//     live listener, so it never appears twice);
//   * Africa's Talking SMS to the customer for complaint status updates.
// It also enforces the corporate SLA priority floor on new tickets.
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { defineSecret, defineString } = require('firebase-functions/params');
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();

const AT_API_KEY = defineSecret('AT_API_KEY');
const AT_USERNAME = defineString('AT_USERNAME', { default: 'sandbox' });
const AT_BASE = defineString('AT_BASE_URL', {
  default: 'https://api.sandbox.africastalking.com/version1/messaging',
});

const PRIORITY_FLOOR = { critical: 'CRITICAL', priority: 'HIGH' };
const RANK = { LOW: 0, MEDIUM: 1, HIGH: 2, CRITICAL: 3 };
// Customer-facing status updates that also go out by SMS.
const SMS_KINDS = new Set(['RECEIVED', 'IN_PROGRESS', 'ESCALATED', 'RESOLVED', 'CLOSED']);

async function sendSms(phone, message) {
  if (!phone) return 'SKIPPED';
  try {
    const res = await fetch(AT_BASE.value(), {
      method: 'POST',
      headers: {
        apiKey: AT_API_KEY.value(),
        Accept: 'application/json',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: new URLSearchParams({ username: AT_USERNAME.value(), to: phone, message }),
    });
    return res.ok ? 'SENT' : 'FAILED';
  } catch (e) {
    console.error('SMS failed', e);
    return 'FAILED';
  }
}

/** Users who should receive this notification. */
async function recipients(n) {
  if (n.userID || n.userUid) {
    const snap = await db.collection('users').doc(n.userID || n.userUid).get();
    return snap.exists ? [snap] : [];
  }
  const roles = n.audience === 'admin' ? ['admin'] : n.audience === 'staff' ? ['agent', 'admin'] : [];
  if (!roles.length) return [];
  const q = await db.collection('users').where('role', 'in', roles).get();
  return q.docs;
}

exports.onNotificationCreated = onDocumentCreated(
  { document: 'notifications/{id}', secrets: [AT_API_KEY] },
  async (event) => {
    const snap = event.data;
    if (!snap) return;
    const n = snap.data();
    const users = (await recipients(n)).filter((u) => u.id !== n.senderID);

    const tokens = users.map((u) => u.get('fcmToken')).filter(Boolean);
    let fcm = 'SKIPPED';
    if (tokens.length) {
      const res = await admin.messaging().sendEachForMulticast({
        tokens,
        // Data-only + high priority: the app renders it (see main.dart).
        data: {
          notifId: event.params.id,
          title: String(n.title || 'ZamtelDesk'),
          body: String(n.message || ''),
          ticketDocId: String(n.ticketDocId || ''),
          kind: String(n.kind || ''),
        },
        android: { priority: 'high' },
      });
      fcm = `${res.successCount}/${tokens.length}`;
      res.responses.forEach((r, i) => {
        if (!r.success) console.warn('FCM failed', tokens[i].slice(0, 12), r.error?.code);
      });
    }

    let sms = 'SKIPPED';
    if (n.userID && SMS_KINDS.has(n.kind) && users[0]) {
      const u = users[0].data();
      if (u.role === 'subscriber') {
        sms = await sendSms(u.phoneNumber || u.phone, `Zamtel: ${n.message}`);
      }
    }
    await snap.ref.update({ fcmStatus: fcm, smsStatus: sms, deliveredAt: admin.firestore.FieldValue.serverTimestamp() });
  }
);

// New ticket: enforce the corporate SLA priority floor.
exports.onTicketCreated = onDocumentCreated('tickets/{ticketId}', async (event) => {
  const snap = event.data;
  if (!snap) return;
  const t = snap.data();
  const orgId = t.organisationId || t.orgId;
  if (!orgId) return;
  const org = await db.collection('organisations').doc(orgId).get();
  const floor = PRIORITY_FLOOR[(org.data() || {}).slaTier];
  const current = String(t.priority || '').toUpperCase();
  if (floor && (RANK[current] ?? 0) < RANK[floor]) {
    await snap.ref.update({ priority: floor });
  }
});
