const express = require('express');
const admin = require('firebase-admin');
const cors = require('cors');
const app = express();

app.use(cors());
app.use(express.json());

admin.initializeApp({
    credential: admin.credential.cert(require('./serviceAccountKey.json'))
});

const db = admin.firestore();

app.post('/api/location', async (req, res) => {
    try {
        const { deviceId, status, ax, ay, az } = req.body;
        await db.collection('telemetry').doc(deviceId).set({
            deviceId, status,
            ax: ax || 0, ay: ay || 0, az: az || 0,
            lastSeen: admin.firestore.FieldValue.serverTimestamp(),
            isLive: true
        });
        console.log(`[TELEMETRY] ${deviceId} → ${status}`);
        res.json({ success: true });
    } catch (e) {
        console.error(e);
        res.status(500).json({ error: e.message });
    }
});

app.post('/api/alert', async (req, res) => {
    try {
        const { deviceId, jerkForce, status } = req.body;
        await db.collection('alerts').add({
            deviceId, jerkForce, status,
            type: 'NET_SNAP',
            severity: 'CRITICAL',
            acknowledged: false,
            timestamp: admin.firestore.FieldValue.serverTimestamp()
        });
        await db.collection('telemetry').doc(deviceId).set({
            status: 'CRITICAL_SNAG', jerkForce,
            lastSeen: admin.firestore.FieldValue.serverTimestamp()
        }, { merge: true });
        console.log(`[ALERT] ${deviceId} snapped! Force: ${jerkForce}`);
        res.json({ success: true });
    } catch (e) {
        console.error(e);
        res.status(500).json({ error: e.message });
    }
});

app.listen(3000, '0.0.0.0', () => {
    console.log('✅ TRACE backend running on http://localhost:3000');
});