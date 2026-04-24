# 🌊 TRACE - Smart Ghost Net Tracker

> An IoT-based system to prevent ghost nets from destroying marine life.

## 🎯 Problem
Ghost nets kill marine life, cause pollution, and cause economic loss to fishermen.

## 💡 Solution
TRACE is a smart IoT system that tracks fishing nets in real time, 
detects failures, and enables quick recovery.

## 🏗️ Architecture
ESP32 Device → WiFi → Node.js Backend → Firebase → Flutter App → Fisherman

## 📱 Features
- Real-time GPS tracking on map
- Geofence alerts when net drifts
- Rope snap detection using MPU6050
- Battery monitoring
- Push notifications
- Recovery assistance

## 🛠️ Tech Stack
- Frontend: Flutter (Web + Android)
- Backend: Node.js + Express
- Database: Firebase Realtime Database
- Hardware: ESP32 + GPS + MPU6050
- Deploy: Firebase Hosting + Railway

## 🚀 Setup
1. Clone repo
2. Add serviceAccountKey.json to trace_backend/
3. Create .env from .env.example
4. Run: cd trace_backend && npm start
5. Run: cd trace_app && flutter run

## 📡 Hardware
- ESP32 Dev Module
- NEO-6M GPS Module
- MPU6050 IMU
- LEDs + Buzzer

## 👥 Team
Built at SYMBIOT Hackathon 2026
