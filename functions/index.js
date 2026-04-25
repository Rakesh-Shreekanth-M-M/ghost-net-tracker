const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

// HTTP Endpoint: receiveTelemetry
exports.receiveTelemetry = functions.https.onRequest(async (req, res) => {
  // CORS setup
  res.set('Access-Control-Allow-Origin', '*');
  if (req.method === 'OPTIONS') {
    res.set('Access-Control-Allow-Methods', 'POST');
    res.set('Access-Control-Allow-Headers', 'Content-Type');
    res.status(204).send('');
    return;
  }

  if (req.method !== 'POST') {
    res.status(405).send('Method Not Allowed');
    return;
  }

  try {
    const data = req.body;
    if (!data.deviceId) {
      res.status(400).send('Missing deviceId');
      return;
    }

    const payload = {
      deviceId: data.deviceId,
      status: data.status || 'SAFE',
      ax: data.ax || 0,
      ay: data.ay || 0,
      az: data.az || 0,
      lastSeen: admin.firestore.FieldValue.serverTimestamp(),
      isLive: true
    };

    // Update /telemetry/{deviceId}
    await admin.firestore().collection('telemetry').doc(data.deviceId).set(payload, { merge: true });

    // Update /nets where deviceId matches
    const netsSnap = await admin.firestore().collection('nets').where('deviceId', '==', data.deviceId).get();
    const batch = admin.firestore().batch();
    netsSnap.forEach((doc) => {
      batch.update(doc.ref, {
        lastStatus: payload.status,
        lastSeen: admin.firestore.FieldValue.serverTimestamp()
      });
    });
    if (!netsSnap.empty) {
      await batch.commit();
    }

    res.status(200).send({ success: true, message: 'Telemetry received' });
  } catch (error) {
    console.error('Error processing telemetry:', error);
    res.status(500).send('Internal Server Error');
  }
});

// HTTP Endpoint: receiveAlert
exports.receiveAlert = functions.https.onRequest(async (req, res) => {
  // CORS setup
  res.set('Access-Control-Allow-Origin', '*');
  if (req.method === 'OPTIONS') {
    res.set('Access-Control-Allow-Methods', 'POST');
    res.set('Access-Control-Allow-Headers', 'Content-Type');
    res.status(204).send('');
    return;
  }

  if (req.method !== 'POST') {
    res.status(405).send('Method Not Allowed');
    return;
  }

  try {
    const data = req.body;
    if (!data.deviceId) {
      res.status(400).send('Missing deviceId');
      return;
    }

    const alertPayload = {
      deviceId: data.deviceId,
      type: "NET_SNAP",
      severity: "CRITICAL",
      jerkForce: data.jerkForce || 0,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      acknowledged: false
    };

    // Add to /alerts collection
    await admin.firestore().collection('alerts').add(alertPayload);

    // Merge update to /telemetry/{deviceId}
    await admin.firestore().collection('telemetry').doc(data.deviceId).set({
      status: "CRITICAL_SNAG",
      jerkForce: data.jerkForce || 0,
      lastSeen: admin.firestore.FieldValue.serverTimestamp()
    }, { merge: true });

    res.status(200).send({ success: true, message: 'Alert received' });
  } catch (error) {
    console.error('Error processing alert:', error);
    res.status(500).send('Internal Server Error');
  }
});
