#include <Wire.h>
#include <WiFi.h>
#include <HTTPClient.h>
#include <WiFiClientSecure.h>
#include <ArduinoJson.h>
#include <TinyGPS++.h>
#include <Adafruit_MPU6050.h>
#include <Adafruit_Sensor.h>

// WiFi & Backend configuration
const char* ssid = "WIFI_NAME";
const char* password = "WIFI_PASSWORD";
const char* telemetryUrl = "https://us-central1-ghost-net-tracker.cloudfunctions.net/receiveTelemetry";
const char* alertUrl = "https://us-central1-ghost-net-tracker.cloudfunctions.net/receiveAlert";
const char* deviceId = "ghost-net-001";
const char* netName = "Net #001";

// Hardware Pins
const int GPS_RX = 16;
const int GPS_TX = 17;
const int I2C_SDA = 21;
const int I2C_SCL = 22;
const int LED_GREEN = 2;
const int LED_RED = 4;
const int BUZZER = 5;

// Global Objects
TinyGPSPlus gps;
Adafruit_MPU6050 mpu;

// Device State Variables
bool mpuFound = false;
bool wireSnapped = false;
unsigned long lastSendTime = 0;
unsigned long lastSerialTime = 0;
const unsigned long sendInterval = 30000;    // 30 seconds
const unsigned long serialInterval = 10000;  // 10 seconds

String lastSendStatus = "NOT SENT YET";
int lastHttpCode = 0;
float lastLat = 13.0827; // Default Fallback demo loc
float lastLng = 80.2707; // Default Fallback demo loc

// Read battery logic (placeholder - to be improved with analogRead)
int readBatteryLevel() {
  return 85; 
}

void scanI2C() {
  Serial.println("Scanning I2C bus...");
  Wire.begin(I2C_SDA, I2C_SCL);
  for (byte address = 1; address < 127; address++) {
    Wire.beginTransmission(address);
    byte error = Wire.endTransmission();
    if (error == 0) {
      Serial.print("[FOUND] I2C device at address 0x");
      if (address < 16) Serial.print("0");
      Serial.println(address, HEX);
    }
  }
  Serial.println("I2C scan complete.");
}

void setup() {
  Serial.begin(115200);
  
  pinMode(LED_GREEN, OUTPUT);
  pinMode(LED_RED, OUTPUT);
  pinMode(BUZZER, OUTPUT);
  
  digitalWrite(LED_GREEN, LOW);
  digitalWrite(LED_RED, LOW);
  digitalWrite(BUZZER, LOW);
  
  Serial.print("\nConnecting to WiFi");
  WiFi.begin(ssid, password);
  
  Serial2.begin(9600, SERIAL_8N1, GPS_RX, GPS_TX);
  Serial.println("\n[OK] GPS Serial Port Open.");
  
  scanI2C();
  
  if (!mpu.begin(0x68, &Wire, 0)) {
    Serial.println("[ERROR] MPU6050 not found! Check I2C wiring (SDA=21, SCL=22).");
    mpuFound = false;
  } else {
    Serial.println("[OK] MPU6050 found.");
    mpuFound = true;
    mpu.setAccelerometerRange(MPU6050_RANGE_16_G);
  }
}

void sendDataToServer(bool isAlert) {
  if (WiFi.status() != WL_CONNECTED) {
    lastSendStatus = "FAILED (WiFi disconnected)";
    return;
  }

  WiFiClientSecure client;
  client.setInsecure(); // Bypass SSL verification for ease

  HTTPClient http;
  String targetUrl = isAlert ? alertUrl : telemetryUrl;
  http.begin(client, targetUrl);
  http.addHeader("Content-Type", "application/json");

  StaticJsonDocument<512> doc;
  doc["deviceId"] = deviceId;
  
  if (isAlert) {
    doc["status"] = "CRITICAL_SNAG";
    doc["action"] = "DEPLOYING_BUOY";
    doc["jerkForce"] = 3.5; // Example constant or computed
  } else {
    doc["status"] = "SAFE";
    doc["latitude"] = gps.location.isValid() ? gps.location.lat() : lastLat;
    doc["longitude"] = gps.location.isValid() ? gps.location.lng() : lastLng;
    doc["batteryLevel"] = readBatteryLevel();
    doc["ax"] = 1.0; // Placeholders, in reality parse a.acceleration.x
    doc["ay"] = 0.0;
    doc["az"] = 9.8;
  }

  String jsonStr;
  serializeJson(doc, jsonStr);

  int httpCode = http.POST(jsonStr);
  lastHttpCode = httpCode;
  
  if (httpCode > 0) {
    if (httpCode == 200) {
      lastSendStatus = "SUCCESS (200)";
    } else {
      lastSendStatus = "FAILED (" + String(httpCode) + ")";
    }
  } else {
    lastSendStatus = "FAILED (" + http.errorToString(httpCode) + ")";
  }
  
  http.end();
  
  if (!isAlert) {
    lastSendTime = millis();
  }
}

void loop() {
  while (Serial2.available() > 0) {
    gps.encode(Serial2.read());
  }
  
  if (gps.location.isValid()) {
    lastLat = gps.location.lat();
    lastLng = gps.location.lng();
  }

  if (mpuFound && !wireSnapped) {
    sensors_event_t a, g, temp;
    mpu.getEvent(&a, &g, &temp);
    
    float accelMag = sqrt(a.acceleration.x * a.acceleration.x + 
                          a.acceleration.y * a.acceleration.y + 
                          a.acceleration.z * a.acceleration.z);
    
    float gForce = accelMag / 9.81;
    
    if (gForce > 2.5) {
      wireSnapped = true;
      Serial.println("\n*** ALERT: ROPE SNAP DETECTED! ***");
      
      sendDataToServer(true); 
      
      unsigned long alertStart = millis();
      while (millis() - alertStart < 3000) {
        digitalWrite(LED_RED, (millis() % 200) > 100);
        digitalWrite(BUZZER, (millis() % 200) > 100);
        yield(); 
      }
      digitalWrite(BUZZER, LOW);
    }
  }

  if (wireSnapped) {
    digitalWrite(LED_RED, (millis() % 500) > 250); 
    digitalWrite(LED_GREEN, LOW);
  } else {
    digitalWrite(LED_RED, LOW);
    digitalWrite(LED_GREEN, HIGH);
  }

  if (millis() - lastSendTime > sendInterval) {
    sendDataToServer(false);
  }

  if (millis() - lastSerialTime > serialInterval) {
    lastSerialTime = millis();
    
    Serial.println("\n=== TRACE DEVICE " + String(deviceId) + " ===");
    
    Serial.print("WiFi: ");
    if (WiFi.status() == WL_CONNECTED) {
      Serial.println("Connected ✓");
    } else {
      Serial.println("Disconnected ✗");
    }
    
    Serial.print("GPS: ");
    if (gps.location.isValid() || (lastLat != 0.0)) {
      Serial.print(lastLat, 4);
      Serial.print("°N ");
      Serial.print(lastLng, 4);
      Serial.print("°E ");
      Serial.println(gps.location.isValid() ? "✓" : "(Last Known)");
    } else {
      Serial.println("Waiting for fix...");
    }
    
    Serial.print("Battery: ");
    Serial.print(readBatteryLevel());
    Serial.println("%");
    
    Serial.print("Status: ");
    Serial.println(wireSnapped ? "ALERT" : "SAFE");
    
    Serial.print("Last sent: ");
    unsigned long secsAgo = (millis() - lastSendTime) / 1000;
    Serial.print(secsAgo);
    Serial.println("s ago");

    Serial.print("POST: ");
    Serial.println(lastSendStatus);
    
    Serial.println("================================");
  }
}
