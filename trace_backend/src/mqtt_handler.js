const mqtt = require('mqtt');

// Example MQTT handler for receiving ESP32 data over MQTT
// Needs an MQTT broker (like Mosquitto)

function setupMqtt() {
  // Connect to public broker for testing, or your own
  const client = mqtt.connect('mqtt://test.mosquitto.org');

  client.on('connect', () => {
    console.log('Connected to MQTT broker');
    client.subscribe('trace/devices/+/location', (err) => {
      if (!err) {
        console.log('Subscribed to device locations');
      }
    });
  });

  client.on('message', (topic, message) => {
    // topic: trace/devices/{deviceId}/location
    const parts = topic.split('/');
    const deviceId = parts[2];
    
    try {
      const data = JSON.parse(message.toString());
      console.log(`MQTT update from ${deviceId}:`, data);
      
      // Here you would proxy this to Firebase or Postgres
      // admin.database().ref(`device_locations/${deviceId}`).set(data);
    } catch (e) {
      console.error('Invalid MQTT payload:', message.toString());
    }
  });

  return client;
}

module.exports = setupMqtt;
