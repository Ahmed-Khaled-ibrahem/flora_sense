#pragma once

// ---------- WiFi + HiveMQ credentials ----------
// WIFI_SSID, WIFI_PASS, MQTT_HOST, MQTT_USER, MQTT_PASS live in secrets.h (not committed).
#include "secrets.h"

// HiveMQ Cloud (MQTT over TLS)
#define MQTT_PORT 8883

// Topic root. Must match MqttConfig.topicRoot in the Flutter app.
#define TOPIC_ROOT "florasense/units/"

// ---------- Pins (change freely) ----------
// Analog sensors MUST be on ADC1 pins (32-39) because ADC2 stops working with WiFi on.
#define PIN_SOIL 34       // capacitive soil moisture sensor  AOUT
#define PIN_WATER 35      // water level sensor               S / AOUT
#define PIN_DHT 4         // DHT11 data
#define PIN_PUMP 26       // relay IN for the water pump
#define PIN_FAN 27        // relay IN for the 5V fan
#define PIN_LED_GREEN 18  // green LED (+ 220 ohm resistor)
#define PIN_LED_RED 19    // red LED   (+ 220 ohm resistor)

// Most cheap relay boards switch ON when the input is LOW. Set false if yours is active HIGH.
#define RELAY_ACTIVE_LOW true

// ---------- Sensor calibration (raw ADC 0..4095) ----------
// Open Serial Monitor (115200): raw values are printed every 2 s.
// Soil: put the sensor in air -> DRY value, in a glass of water -> WET value.
#define SOIL_RAW_DRY 3200
#define SOIL_RAW_WET 1300
// Water: sensor dry -> EMPTY value, sensor fully in water -> FULL value.
#define WATER_RAW_EMPTY 0
#define WATER_RAW_FULL 2000

// ---------- Timing ----------
#define SENSOR_EVERY_MS 2000   // read sensors + run auto logic
#define PUBLISH_EVERY_MS 5000  // heartbeat publish (also publishes instantly on any change)
#define WIFI_RETRY_MS 10000
#define MQTT_RETRY_MS 5000

// ---------- Defaults on the very first boot (later changed from the dashboard) ----------
#define DEF_NAME "My Plant"
#define DEF_MODE "auto"
#define DEF_SOIL_LOW 30     // pump ON  when soil % <= this
#define DEF_SOIL_HIGH 60    // pump OFF when soil % >= this
#define DEF_TEMP_LOW 26.0   // fan  OFF when temp <= this
#define DEF_TEMP_HIGH 30.0  // fan  ON  when temp >= this
#define DEF_TANK_LOW 20     // red LED ON when tank % <= this
