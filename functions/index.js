// Hisab Cloud Functions
// Deploy:  firebase deploy --only functions   (requires the Blaze plan)
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

// Firestore is in eur3, so triggers run in the matching region.
const REGION = 'europe-west1';

/**
 * A shop owner wrote in the support chat → push notification to every admin
 * phone registered by the Hisab Admin app (collection admin_devices/{fcmToken}).
 */
exports.notifyAdminsOfSupportMessage = onDocumentCreated(
  { document: 'support_chats/{uid}/messages/{msgId}', region: REGION },
  async (event) => {
    const msg = event.data && event.data.data();
    if (!msg || msg.sender !== 'user') return;

    const db = getFirestore();
    const uid = event.params.uid;
    const [chatSnap, devices] = await Promise.all([
      db.doc(`support_chats/${uid}`).get(),
      db.collection('admin_devices').get(),
    ]);
    const tokens = devices.docs.map((d) => d.id);
    if (tokens.length === 0) return;

    const chat = chatSnap.data() || {};
    const who = chat.shopName || chat.name || chat.email || 'A shop owner';
    const icon = msg.category === 'payment' ? '💳' : '💬';

    const res = await getMessaging().sendEachForMulticast({
      tokens,
      notification: { title: `${icon} ${who}`, body: String(msg.text || '').slice(0, 180) },
      data: { type: 'support_message', uid },
      android: {
        priority: 'high',
        // one notification per conversation, replaced by newer messages
        notification: { channelId: 'support_messages', tag: uid },
      },
    });

    // Forget phones that uninstalled the app or whose token expired
    const dead = [];
    res.responses.forEach((r, i) => {
      const code = (r.error && r.error.code) || '';
      if (!r.success && (code.includes('registration-token-not-registered') || code.includes('invalid-registration-token'))) {
        dead.push(tokens[i]);
      }
    });
    await Promise.all(dead.map((t) => db.collection('admin_devices').doc(t).delete()));
  },
);
