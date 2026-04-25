require('dotenv').config();
const express = require('express');
const cors = require('cors');
const http = require('http');
const { WebSocketServer } = require('ws');
const admin = require('firebase-admin');

// Initialize Firebase Admin (Using application default credentials or mock for now)
// We will try/catch this so the server still boots if credentials aren't set yet.
try {
  admin.initializeApp({
    credential: admin.credential.cert(require('../serviceAccountKey.json')),
    databaseURL: process.env.FIREBASE_DATABASE_URL || "https://ghost-net-tracker-default-rtdb.firebaseio.com"
  });
  console.log('Firebase Admin initialized successfully.');
} catch (e) {
  console.log('Firebase Admin initialization failed. Ensure serviceAccountKey.json exists:', e.message);
}

const app = express();
app.use(cors({
  origin: '*',
  methods: ['GET', 'POST', 'PUT', 'DELETE'],
  allowedHeaders: ['Content-Type', 'Authorization']
}));
app.use(express.json());

const server = http.createServer(app);
const wss = new WebSocketServer({ server });

wss.on('connection', (ws) => {
  console.log('Client connected to WebSocket Tracker Server');
  ws.send(JSON.stringify({ message: 'Connected' }));
});

// Broadcast helper
function broadcastData(data) {
  wss.clients.forEach((client) => {
    if (client.readyState === 1) {
      client.send(JSON.stringify(data));
    }
  });
}

// 1. POST /api/location
app.post('/api/location', async (req, res) => {
  const data = req.body;
  
  if (!data.deviceId) {
    return res.status(400).json({ error: 'Missing deviceId' });
  }

  // Handle immediate alert (like rope_snap)
  if (data.status === 'alert' && data.alertType === 'rope_snap') {
    console.log(`\n*** EMERGENCY ALERT: ${data.deviceId} ROPE SNAP! ***\n`);
    const alertId = `alert_${Date.now()}`;
    const alertData = {
      deviceId: data.deviceId,
      type: "rope_snap",
      message: `Net ${data.deviceId} rope may have snapped!`,
      timestamp: Date.now(),
      acknowledged: false
    };

    try {
      if (admin.apps.length) {
        await admin.firestore().collection('alerts').doc(alertId).set({
          ...alertData,
          timestamp: admin.firestore.FieldValue.serverTimestamp()
        });
      }
      broadcastData({ type: 'alert', data: alertData });
    } catch (e) {
      console.error('Failed to write alert to Firebase', e);
    }
    return res.status(200).json({ success: true, message: 'Alert processed' });
  }

  // Handle normal telemetry
  if (!data.timestamp) data.timestamp = Date.now();

  try {
    console.log(`Received location update for ${data.deviceId}`);
    
    // Check minimal geofence (Example: Hardcoded box around Chennai)
    // If outside, generate geofence alert
    if (data.latitude > 13.5 || data.latitude < 12.5 || data.longitude > 81.0 || data.longitude < 79.0) {
      const alertId = `alert_geo_${Date.now()}`;
      if (admin.apps.length) {
        await admin.firestore().collection('alerts').doc(alertId).set({
          deviceId: data.deviceId,
          type: "geofence_breach",
          message: "Net drifting outside safe zone!",
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
          acknowledged: false
        });
      }
      data.status = 'drifting';
    }

    const payload = {
      name: data.netName || data.deviceId,
      latitude: data.latitude,
      longitude: data.longitude,
      batteryLevel: data.batteryLevel,
      status: data.status,
      lastUpdated: data.timestamp
    };

    // Write to Firestore telemetry collection
    if (admin.apps.length) {
      await admin.firestore().collection('telemetry').doc(data.deviceId).set({
        ...payload,
        lastUpdated: admin.firestore.FieldValue.serverTimestamp()
      });
    }
    
    // Broadcast via WS for live map features
    broadcastData({ type: 'location', deviceId: data.deviceId, ...payload });

    res.status(200).json({ success: true });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Failed to process location' });
  }
});

// 2. GET /api/devices
app.get('/api/devices', async (req, res) => {
  if (!admin.apps.length) return res.status(500).json({ error: 'Firebase not initialized' });
  
  try {
    const snap = await admin.firestore().collection('telemetry').get();
    if (snap.empty) return res.json({});
    const map = {};
    snap.forEach(doc => map[doc.id] = doc.data());
    res.json(map);
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// 3. GET /api/alerts
app.get('/api/alerts', async (req, res) => {
  if (!admin.apps.length) return res.status(500).json({ error: 'Firebase not initialized' });
  
  try {
    const snap = await admin.firestore().collection('alerts').orderBy('timestamp', 'desc').get();
    if (snap.empty) return res.json({});
    const map = {};
    snap.forEach(doc => map[doc.id] = doc.data());
    res.json(map);
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

app.get('/health', (req, res) => {
  res.json({ status: 'TRACE Backend Running', timestamp: Date.now() });
});

const PORT = process.env.PORT || 3000;
server.listen(PORT, () => {
  console.log(`TRACE Intergation Server running on port ${PORT}`);
});
