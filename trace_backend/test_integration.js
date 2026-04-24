const axios = require('axios');

async function sleep(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

async function simulateESP32() {
  console.log("Starting ESP32 Simulator...");
  
  let currentLat = 13.0827;
  let currentLng = 80.2707;

  while(true) {
    // Slight random drift
    currentLat += (Math.random() - 0.5) * 0.0005;
    currentLng += (Math.random() - 0.5) * 0.0005;

    try {
      await axios.post('http://localhost:3000/api/location', {
        deviceId: 'ghost-net-001',
        netName: 'Net #001',
        latitude: currentLat,
        longitude: currentLng,
        batteryLevel: 85,
        waterDetected: true,
        ropeStrength: 95,
        status: 'safe',
        timestamp: Date.now()
      });
      console.log(`Sent location update: ${currentLat.toFixed(4)}, ${currentLng.toFixed(4)}`);
    } catch (e) {
      console.error("Failed to connect to backend:", e.message);
    }
    
    // Simulate interval
    await sleep(5000); // 5 seconds for rapid testing 
  }
}

simulateESP32();
