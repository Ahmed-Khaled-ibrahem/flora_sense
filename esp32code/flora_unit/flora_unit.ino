#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <PubSubClient.h>
#include <Preferences.h>
#include <ArduinoJson.h>
#include <DHT.h>
#include "config.h"

WiFiClientSecure net;
PubSubClient mqtt(net);
Preferences prefs;
DHT dht(PIN_DHT, DHT11);

// ---------- identity ----------
String unitId, macText, topicState, topicOnline, topicCmd;

// ---------- saved settings (Preferences) ----------
String plantName, mode;
bool fanOn = false, pumpOn = false;
int soilLow, soilHigh, tankLow;
float tempLow, tempHigh;

// ---------- live readings ----------
float airTemp = NAN, airHum = NAN;
int soilRaw = 0, waterRaw = 0;
int soilPct = 0, waterPct = 0;

unsigned long lastSensor = 0, lastPublish = 0, lastWifiTry = 0, lastMqttTry = 0;
bool publishNow = false;

// =====================================================================
//  Small helpers
// =====================================================================
void setRelay(int pin, bool on) {
  digitalWrite(pin, (on ^ RELAY_ACTIVE_LOW) ? HIGH : LOW);
}

void applyOutputs() {
  setRelay(PIN_PUMP, pumpOn);
  setRelay(PIN_FAN, fanOn);
  bool tankLowNow = waterPct <= tankLow;
  digitalWrite(PIN_LED_RED, tankLowNow ? HIGH : LOW);
  digitalWrite(PIN_LED_GREEN, tankLowNow ? LOW : HIGH);
}

int readAverage(int pin) {
  long sum = 0;
  for (int i = 0; i < 10; i++) {
    sum += analogRead(pin);
    delay(2);
  }
  return sum / 10;
}

int rawToPercent(int raw, int raw0, int raw100) {
  return constrain(map(raw, raw0, raw100, 0, 100), 0, 100);
}

float round1(float v) {
  return roundf(v * 10) / 10.0;
}

// Factory MAC burned into the chip. WiFi.macAddress() can return
// 00:00:00:00:00:00 before WiFi has started (ESP32 core 3.x); this never does.
String readMac() {
  uint64_t mac = ESP.getEfuseMac();
  char buf[18];
  snprintf(buf, sizeof(buf), "%02X:%02X:%02X:%02X:%02X:%02X",
           (uint8_t)(mac), (uint8_t)(mac >> 8), (uint8_t)(mac >> 16),
           (uint8_t)(mac >> 24), (uint8_t)(mac >> 32), (uint8_t)(mac >> 40));
  return String(buf);
}

// =====================================================================
//  Preferences (survive restarts)
// =====================================================================
void loadSettings() {
  prefs.begin("flora", true);
  plantName = prefs.getString("name", DEF_NAME);
  mode = prefs.getString("mode", DEF_MODE);
  fanOn = prefs.getBool("fan", false);
  pumpOn = prefs.getBool("pump", false);
  soilLow = prefs.getInt("soilLow", DEF_SOIL_LOW);
  soilHigh = prefs.getInt("soilHigh", DEF_SOIL_HIGH);
  tempLow = prefs.getFloat("tempLow", DEF_TEMP_LOW);
  tempHigh = prefs.getFloat("tempHigh", DEF_TEMP_HIGH);
  tankLow = prefs.getInt("tankLow", DEF_TANK_LOW);
  prefs.end();
}

void saveSettings() {
  prefs.begin("flora", false);
  prefs.putString("name", plantName);
  prefs.putString("mode", mode);
  prefs.putBool("fan", fanOn);
  prefs.putBool("pump", pumpOn);
  prefs.putInt("soilLow", soilLow);
  prefs.putInt("soilHigh", soilHigh);
  prefs.putFloat("tempLow", tempLow);
  prefs.putFloat("tempHigh", tempHigh);
  prefs.putInt("tankLow", tankLow);
  prefs.end();
}

// =====================================================================
//  Sensors + auto mode
// =====================================================================
void readSensors() {
  // float t = dht.readTemperature();
  // float h = dht.readHumidity();
    float t = 23;
  float h = 39;
  if (!isnan(t)) airTemp = t;  // keep the last good value if one read fails
  if (!isnan(h)) airHum = h;

  soilRaw = readAverage(PIN_SOIL);
  waterRaw = readAverage(PIN_WATER);
  soilPct = rawToPercent(soilRaw, SOIL_RAW_DRY, SOIL_RAW_WET);
  waterPct = rawToPercent(waterRaw, WATER_RAW_EMPTY, WATER_RAW_FULL);
}

// =====================================================================
//  Serial log
// =====================================================================
const char* onOff(bool v) { return v ? "ON " : "OFF"; }

// One line every sensor cycle: readings (with raw ADC for calibration) + outputs.
void logStatus() {
  Serial.printf("[STATE] mode=%-6s fan=%s pump=%s tank=%s | T=%.1fC H=%.0f%% "
                "soil=%d%% (raw %d) water=%d%% (raw %d) | wifi=%s mqtt=%s\n",
                mode.c_str(), onOff(fanOn), onOff(pumpOn),
                waterPct <= tankLow ? "LOW" : "OK ", airTemp, airHum,
                soilPct, soilRaw, waterPct, waterRaw,
                WiFi.status() == WL_CONNECTED ? "ok" : "--",
                mqtt.connected() ? "ok" : "--");
}

// Printed whenever the fan or pump actually switches, with the reason.
void logChanges(bool oldFan, bool oldPump, const char* reason) {
  if (oldFan != fanOn)
    Serial.printf("[CHANGE] fan  %s -> %s (%s, temp %.1fC, low %.1f / high %.1f)\n",
                  onOff(oldFan), onOff(fanOn), reason, airTemp, tempLow, tempHigh);
  if (oldPump != pumpOn)
    Serial.printf("[CHANGE] pump %s -> %s (%s, soil %d%%, low %d / high %d)\n",
                  onOff(oldPump), onOff(pumpOn), reason, soilPct, soilLow, soilHigh);
}

// Two thresholds per output (hysteresis) so relays don't flicker around one value.
void runAuto() {
  if (mode != "auto") return;
  if (soilPct <= soilLow) pumpOn = true;
  else if (soilPct >= soilHigh) pumpOn = false;

  if (!isnan(airTemp)) {
    if (airTemp >= tempHigh) fanOn = true;
    else if (airTemp <= tempLow) fanOn = false;
  }
}

// =====================================================================
//  WiFi + MQTT (non-blocking reconnect; plant care keeps running offline)
// =====================================================================
void ensureWifi() {
  if (WiFi.status() == WL_CONNECTED) return;
  if (millis() - lastWifiTry < WIFI_RETRY_MS && lastWifiTry != 0) return;
  lastWifiTry = millis();
  Serial.println("WiFi: connecting...");
  WiFi.disconnect();
  WiFi.begin(WIFI_SSID, WIFI_PASS);
}

void ensureMqtt() {
  if (WiFi.status() != WL_CONNECTED || mqtt.connected()) return;
  if (millis() - lastMqttTry < MQTT_RETRY_MS && lastMqttTry != 0) return;
  lastMqttTry = millis();

  Serial.print("MQTT: connecting... ");
  String clientId = "flora-" + unitId;  // same id every time = same session
  // last will: broker publishes "0" retained if this board drops off
  if (mqtt.connect(clientId.c_str(), MQTT_USER, MQTT_PASS,
                   topicOnline.c_str(), 1, true, "0")) {
    Serial.println("ok");
    mqtt.publish(topicOnline.c_str(), "1", true);
    mqtt.subscribe(topicCmd.c_str(), 1);
    publishNow = true;
  } else {
    Serial.printf("failed, rc=%d\n", mqtt.state());
  }
}

void publishState() {
  if (!mqtt.connected()) return;
  JsonDocument doc;
  doc["id"] = unitId;
  doc["mac"] = macText;
  doc["name"] = plantName;
  if (isnan(airTemp)) doc["temp"] = nullptr;
  else doc["temp"] = round1(airTemp);
  if (isnan(airHum)) doc["hum"] = nullptr;
  else doc["hum"] = round1(airHum);
  doc["soil"] = soilPct;
  doc["water"] = waterPct;
  doc["fan"] = fanOn;
  doc["pump"] = pumpOn;
  doc["mode"] = mode;
  doc["soilLow"] = soilLow;
  doc["soilHigh"] = soilHigh;
  doc["tempLow"] = round1(tempLow);
  doc["tempHigh"] = round1(tempHigh);
  doc["tankLow"] = tankLow;
  doc["rssi"] = WiFi.RSSI();
  doc["uptime"] = millis() / 1000;

  char buf[512];
  size_t n = serializeJson(doc, buf, sizeof(buf));
  mqtt.publish(topicState.c_str(), (const uint8_t*)buf, n, true);
  lastPublish = millis();
}

// =====================================================================
//  Commands from the dashboard
// =====================================================================
bool has(JsonDocument& doc, const char* key) {
  return !doc[key].isNull();
}

void onMqttMessage(char* topic, byte* payload, unsigned int length) {
  Serial.printf("[CMD] received: %.*s\n", (int)length, (const char*)payload);
  JsonDocument doc;
  if (deserializeJson(doc, payload, length)) {
    Serial.println("[CMD] ignored: not valid JSON");
    return;
  }
  bool oldFan = fanOn, oldPump = pumpOn;
  String oldMode = mode;

  if (has(doc, "mode")) {
    String m = doc["mode"].as<String>();
    if (m == "auto" || m == "manual") mode = m;
  }
  if (has(doc, "name")) {
    String n = doc["name"].as<String>();
    n.trim();
    if (n.length() > 0) plantName = n.substring(0, 40);
  }
  // manual control only counts in manual mode
  if (mode == "manual") {
    if (has(doc, "fan")) fanOn = doc["fan"].as<bool>();
    if (has(doc, "pump")) pumpOn = doc["pump"].as<bool>();
  } else if (has(doc, "fan") || has(doc, "pump")) {
    Serial.println("[CMD] fan/pump ignored: unit is in AUTO mode");
  }
  // thresholds: only accepted if low < high
  int sL = has(doc, "soilLow") ? doc["soilLow"].as<int>() : soilLow;
  int sH = has(doc, "soilHigh") ? doc["soilHigh"].as<int>() : soilHigh;
  float tL = has(doc, "tempLow") ? doc["tempLow"].as<float>() : tempLow;
  float tH = has(doc, "tempHigh") ? doc["tempHigh"].as<float>() : tempHigh;
  if (sL < sH) {
    soilLow = sL;
    soilHigh = sH;
  } else {
    Serial.println("[CMD] soil thresholds rejected: low must be < high");
  }
  if (tL < tH) {
    tempLow = tL;
    tempHigh = tH;
  } else {
    Serial.println("[CMD] temp thresholds rejected: low must be < high");
  }
  if (has(doc, "tankLow")) tankLow = constrain(doc["tankLow"].as<int>(), 0, 100);

  runAuto();
  applyOutputs();
  saveSettings();
  publishNow = true;

  if (oldMode != mode) Serial.printf("[CMD] mode %s -> %s\n", oldMode.c_str(), mode.c_str());
  logChanges(oldFan, oldPump, "command");
  Serial.printf("[CMD] applied: name=\"%s\" mode=%s fan=%s pump=%s | soil %d-%d%% "
                "temp %.1f-%.1fC tankAlarm %d%%\n",
                plantName.c_str(), mode.c_str(), onOff(fanOn), onOff(pumpOn),
                soilLow, soilHigh, tempLow, tempHigh, tankLow);
}

// =====================================================================
//  Setup + loop
// =====================================================================
void setup() {
  Serial.begin(9600);

  pinMode(PIN_PUMP, OUTPUT);
  pinMode(PIN_FAN, OUTPUT);
  pinMode(PIN_LED_GREEN, OUTPUT);
  pinMode(PIN_LED_RED, OUTPUT);
  analogReadResolution(12);
  dht.begin();

  loadSettings();
  setRelay(PIN_PUMP, false);  // safe start until the first reading
  setRelay(PIN_FAN, false);

  WiFi.mode(WIFI_STA);
  WiFi.setAutoReconnect(true);
  macText = readMac();  // "A1:B2:C3:D4:E5:F6"
  unitId = macText;
  unitId.replace(":", "");
  topicState = String(TOPIC_ROOT) + unitId + "/state";
  topicOnline = String(TOPIC_ROOT) + unitId + "/online";
  topicCmd = String(TOPIC_ROOT) + unitId + "/cmd";
  Serial.println("Unit id: " + unitId);
  Serial.printf("[BOOT] name=\"%s\" mode=%s fan=%s pump=%s | soil %d-%d%% temp %.1f-%.1fC tankAlarm %d%%\n",
                plantName.c_str(), mode.c_str(), onOff(fanOn), onOff(pumpOn),
                soilLow, soilHigh, tempLow, tempHigh, tankLow);

  net.setInsecure();  // TLS without certificate check (see report)
  mqtt.setServer(MQTT_HOST, MQTT_PORT);
  mqtt.setCallback(onMqttMessage);
  mqtt.setBufferSize(1024);
  mqtt.setKeepAlive(30);

  readSensors();
  runAuto();
  applyOutputs();
}

void loop() {
  ensureWifi();
  ensureMqtt();
  mqtt.loop();

  if (millis() - lastSensor >= SENSOR_EVERY_MS) {
    lastSensor = millis();
    bool oldFan = fanOn, oldPump = pumpOn;
    int oldTankLow = waterPct <= tankLow;
    readSensors();
    runAuto();
    applyOutputs();
    logChanges(oldFan, oldPump, "auto");
    if (oldTankLow != (waterPct <= tankLow))
      Serial.printf("[CHANGE] tank %s (water %d%%, alarm %d%%) -> %s LED\n",
                    waterPct <= tankLow ? "LOW" : "OK", waterPct, tankLow,
                    waterPct <= tankLow ? "red" : "green");
    logStatus();
    if (oldFan != fanOn || oldPump != pumpOn || oldTankLow != (waterPct <= tankLow)) publishNow = true;
  }

  if (publishNow || millis() - lastPublish >= PUBLISH_EVERY_MS) {
    publishNow = false;
    publishState();
  }
}
