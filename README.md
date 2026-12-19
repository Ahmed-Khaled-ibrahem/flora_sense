# 🌱 FloraSense

<p align="center"><img src="screens_store/00_cover.png" alt="FloraSense — smart care for every plant" width="100%"></p>
to build
[//]: # (./scripts/build_web.sh)

**Smart care for every plant.**
ESP32 plant-care units that water and cool each plant by themselves, plus a live, animated web dashboard (Flutter) that monitors and controls all of them over MQTT (HiveMQ Cloud).

> One ESP32 = one plant. Add as many units as you like: every board runs the same firmware and appears on the dashboard automatically.

---

## 📸 Screenshots

### Desktop
<p align="center">
  <img src="screens_store/desktop_1.png" alt="Garden overview" width="49%">
  <img src="screens_store/desktop_2.png" alt="Details and control" width="49%">
</p>
<p align="center">
  <img src="screens_store/desktop_3.png" alt="Light theme" width="49%">
  <img src="screens_store/desktop_4.png" alt="Auto or manual mode" width="49%">
</p>

### Mobile
<p align="center">
  <img src="screens_store/mobile_1.png" alt="Mobile home" width="24%">
  <img src="screens_store/mobile_2.png" alt="Mobile details" width="24%">
  <img src="screens_store/mobile_3.png" alt="Arabic RTL layout" width="24%">
  <img src="screens_store/mobile_4.png" alt="Auto mode" width="24%">
</p>

---

## Contents

- [Screenshots](#-screenshots)
- [Features](#-features)
- [How it works](#-how-it-works)
- [Hardware](#-hardware)
- [Wiring](#-wiring)
- [ESP32 firmware](#-esp32-firmware)
- [MQTT protocol](#-mqtt-protocol)
- [HiveMQ Cloud setup](#-hivemq-cloud-setup)
- [Web dashboard](#-web-dashboard)
- [Project structure](#-project-structure)
- [Troubleshooting](#-troubleshooting)
- [Security notes](#-security-notes)
- [Roadmap](#-roadmap)

---

## ✨ Features

### Plant unit (ESP32)
- Reads **air temperature & humidity** (DHT11), **soil moisture** (capacitive) and **water tank level**
- **Auto mode** with double thresholds (no relay flicker):
  - Pump ON when soil ≤ *low*, OFF when soil ≥ *high*
  - Fan ON when temp ≥ *high*, OFF when temp ≤ *low*
- **Manual mode**: fan and pump switched from the dashboard
- **Red LED** = tank low · **Green LED** = tank OK
- Everything saved in flash (**Preferences**): name, mode, fan/pump state, thresholds → survives restarts
- Keeps caring for the plant **while offline**; WiFi + MQTT reconnect automatically
- Identified by its **factory MAC** → no per-board configuration

### Web dashboard (Flutter Web)
- No login — open and see your garden
- **Hero section** (animated logo, live connection status, garden summary)
- **Responsive**: hero on the left + grid on the right (PC), stacked and scrolling (phone)
- **Plant cards**: live animated plant that reacts to soil moisture, pump and fan; status, values, last update
- **Details dialog**: gauges, animated water tank, fan/pump control, creative Auto/Manual switch, LED mirror
- **Plant settings**: rename, soil & temperature ranges, low-tank alarm — saved on the ESP
- **Offline detection** (MQTT last will + stale data) and **remove unit**
- **Dark / light** theme and **English / Arabic** (RTL), remembered in the browser

---

## 🧭 How it works

```mermaid
flowchart LR
    subgraph Unit["ESP32 unit (one per plant)"]
        S[Sensors<br/>DHT11 · soil · water] --> L[Control logic<br/>auto / manual]
        L --> R[Relays<br/>pump · fan]
        L --> LED[LEDs<br/>green · red]
        L <--> P[(Preferences)]
    end
    Unit <-- "MQTT over TLS :8883" --> B[(HiveMQ Cloud)]
    B <-- "MQTT over WSS :8884" --> D[Flutter Web dashboard]
```

- The ESP publishes its **state** every **5 s** and **instantly** on any change (relay, command, tank alarm).
- State is **retained** on the broker, so the dashboard shows every plant as soon as it opens.
- The dashboard sends **commands**; the ESP applies them, saves them, and publishes its new state.

---

## 🔧 Hardware

Per plant unit:

| Part | Notes |
|---|---|
| ESP32 DevKit (WROOM-32) | Any ESP32 with ADC1 pins 32–39 |
| Capacitive soil moisture sensor (v1.2/v2.0) | Analog output |
| Water level sensor (analog strip) | Analog output, mounted in the tank |
| DHT11 | Module with pull-up resistor |
| 2-channel relay module (5V) | Pump + fan |
| Mini water pump (5V) | Tank → pot |
| 5V fan | Air circulation / cooling |
| Green LED + Red LED | With 220 Ω resistors |
| 5V power supply | Enough current for pump + fan (≥ 2 A recommended) |

---

## 🔌 Wiring

Default pins (change them in `esp32code/flora_unit/config.h`):

| Component | Pin on component | ESP32 |
|---|---|---|
| Soil moisture sensor | AOUT | **GPIO 34** |
| Water level sensor | S / AOUT | **GPIO 35** |
| DHT11 | DATA | **GPIO 4** |
| Relay — pump | IN1 | **GPIO 26** |
| Relay — fan | IN2 | **GPIO 27** |
| Green LED | + (via 220 Ω) | **GPIO 18** |
| Red LED | + (via 220 Ω) | **GPIO 19** |

Power:
- Soil sensor, water sensor, DHT11 → **3.3V** and GND (keeps analog outputs ≤ 3.3V)
- Relay module VCC → **5V / VIN**, GND → GND
- Pump and fan: **5V supply → relay COM**, **relay NO → motor +**, motor − → supply GND
- **All grounds connected together**

Notes:
- Analog sensors must stay on **ADC1 (GPIO 32–39)** — ADC2 doesn't work while WiFi is on.
- Most relay boards are **active LOW** (`RELAY_ACTIVE_LOW true`). If yours is reversed, set it to `false`.
- Don't power the pump from the ESP32's 3.3V pin.

---

## 📟 ESP32 firmware

Location: `esp32code/flora_unit/`

| File | Purpose |
|---|---|
| `config.h` | Pins, calibration, timing, defaults |
| `secrets.h` | WiFi + MQTT credentials — **not committed** (copy from `secrets.example.h`) |
| `flora_unit.ino` | Firmware — plain reusable functions, no classes |

### Libraries (Arduino Library Manager)
- **PubSubClient** — Nick O'Leary
- **ArduinoJson** — Benoit Blanchon (**v7**)
- **DHT sensor library** — Adafruit (+ **Adafruit Unified Sensor**)

Board: **ESP32 Dev Module** (ESP32 Arduino core 2.x or 3.x).

### Setup
1. Open `flora_unit.ino` in Arduino IDE.
2. Copy `secrets.example.h` → `secrets.h` and fill it in:
   ```cpp
   #define WIFI_SSID  "..."
   #define WIFI_PASS  "..."
   #define MQTT_HOST  "<cluster-id>.s1.eu.hivemq.cloud"   // host only, no port
   #define MQTT_USER  "esp_unit"
   #define MQTT_PASS  "..."
   ```
3. Upload, then open **Serial Monitor @ 115200**.
4. Note the printed **Unit id** (MAC without colons).

### Calibration
Raw ADC values are printed every 2 s:

| Value | How to measure |
|---|---|
| `SOIL_RAW_DRY` | Soil sensor in **air** |
| `SOIL_RAW_WET` | Soil sensor in **a glass of water** |
| `WATER_RAW_EMPTY` | Water sensor **dry** |
| `WATER_RAW_FULL` | Water sensor **fully submerged** |

### Defaults on first boot
| Setting | Default | Changed from |
|---|---|---|
| Name | `My Plant` | Dashboard |
| Mode | `auto` | Dashboard |
| Soil low / high | 30 % / 60 % | Dashboard |
| Temp low / high | 26 °C / 30 °C | Dashboard |
| Tank alarm | 20 % | Dashboard |

### Timing
| Setting | Value |
|---|---|
| Sensor read + auto logic | every 2 s |
| State publish | every 5 s + instantly on change |
| WiFi retry | every 10 s |
| MQTT retry | every 5 s |

---

## 📡 MQTT protocol

`<id>` = unit MAC without colons, e.g. `A1B2C3D4E5F6`.

| Topic | Direction | Retained | Payload |
|---|---|---|---|
| `florasense/units/<id>/state` | ESP → dashboard | ✅ | State JSON |
| `florasense/units/<id>/online` | ESP → dashboard | ✅ | `"1"` online · `"0"` last will |
| `florasense/units/<id>/cmd` | dashboard → ESP | ❌ | Command JSON |

### State
```json
{
  "id": "A1B2C3D4E5F6",
  "mac": "A1:B2:C3:D4:E5:F6",
  "name": "Basil",
  "temp": 24.5,
  "hum": 55,
  "soil": 42,
  "water": 70,
  "fan": false,
  "pump": false,
  "mode": "auto",
  "soilLow": 30,
  "soilHigh": 60,
  "tempLow": 26,
  "tempHigh": 30,
  "tankLow": 20,
  "rssi": -58,
  "uptime": 1234
}
```
`temp` / `hum` are `null` until the DHT11 gives a valid reading.

### Commands (any combination in one message)
```json
{ "mode": "manual" }
{ "fan": true }
{ "pump": false }
{ "name": "Basil" }
{ "soilLow": 30, "soilHigh": 60, "tempLow": 26, "tempHigh": 30, "tankLow": 20 }
```
- `fan` / `pump` are applied **only in manual mode**.
- Thresholds are accepted only if `low < high`.

---

## ☁️ HiveMQ Cloud setup

1. Create a free **Serverless** cluster at [console.hivemq.cloud](https://console.hivemq.cloud).
2. **Overview** → copy the **host** (`<cluster-id>.s1.eu.hivemq.cloud`).
3. **Access Management** → create two credentials:
   | Username | Used by | Permission |
   |---|---|---|
   | `esp_unit` | ESP32 units | Publish & subscribe |
   | `dashboard` | Web dashboard | Publish & subscribe on `florasense/#` |

| Client | Protocol | Port |
|---|---|---|
| ESP32 | MQTT + TLS | **8883** |
| Dashboard | WebSocket + TLS (`wss://host:8884/mqtt`) | **8884** |

---

## 🖥️ Web dashboard

Flutter **web-only** app · `go_router` · `flutter_riverpod` 3 · `mqtt_client` · `shared_preferences`

### Configure
Broker settings live in a **`.env`** file at the project root (git-ignored):

```sh
cp .env.example .env    # then fill in the values
```
```env
MQTT_HOST=<cluster-id>.s1.eu.hivemq.cloud
MQTT_WS_PORT=8884
MQTT_USER=dashboard
MQTT_PASS=<password>
```
They are passed to the app with `--dart-define-from-file=.env` (Flutter 3.19+).

| Key | Default | Meaning |
|---|---|---|
| `MQTT_HOST` | cluster host | Broker host (no port, no `wss://`) |
| `MQTT_WS_PORT` | `8884` | WebSocket TLS port |
| `MQTT_USER` | `dashboard` | Dashboard username |
| `MQTT_PASS` | — | Dashboard password |

### Run
```sh
flutter pub get
flutter run -d chrome --dart-define-from-file=.env
```

### Check
```sh
flutter analyze
flutter test
dart format lib test
```

### Deploy to GitHub Pages
Every push to `main` builds and publishes the dashboard with GitHub Actions (`.github/workflows/deploy-pages.yml`, created from the GitHub UI):
**https://ahmed-khaled-ibrahem.github.io/flora_sense/**

One-time setup:
1. **Settings → Pages → Source:** GitHub Actions
2. **Settings → Secrets and variables → Actions:** add `MQTT_HOST`, `MQTT_USER`, `MQTT_PASS`

### Build & deploy (Hostinger)
```sh
./scripts/build_web.sh        # reads .env -> build/florasense_web.zip
```
1. hPanel → **Websites → Manage → File Manager → `public_html`**
2. Delete the old app files (first deploy: delete Hostinger's `default.php`)
3. **Upload** `florasense_web.zip` → right-click → **Extract** into `public_html`
4. Check `.htaccess` is there (File Manager → *Show hidden files*)
5. If Hostinger **CDN / Cache Manager** is on → **Purge all**

`web/.htaccess` (copied into every build) makes the server:
- send app code (`html/js/json/wasm`) with **no-store** → every visit loads the newest build
- make the browser re-check images/fonts on every visit (`no-cache`)
- force **HTTPS** and send every path to `index.html` (clean URLs)

Updating later = run the script again and repeat steps 2–5. No cache clearing needed for visitors.

### Using the dashboard
| Action | How |
|---|---|
| See all plants | Open the site — units appear automatically |
| Full data & control | Tap a card or **Details & control** |
| Auto ↔ Manual | Big switch in the details dialog |
| Fan / pump | Switches (manual mode, unit online) |
| Rename / thresholds | **Plant settings** in the details dialog |
| Remove a dead unit | Details → **Remove unit** (offline units only) |
| Theme / language | Buttons at the top of the hero |

Card states:
- **Online** — live data in the last 20 s
- **Offline** — last will received or no data for 20 s (card greyed, plant still)
- **Waiting for live data** — only the broker's saved copy seen since the page loaded

---

## 🗂️ Project structure

```
flora_sense/
├── esp32code/
│   └── flora_unit/
│       ├── config.h                 # pins, calibration, timing, defaults
│       ├── secrets.example.h        # template -> copy to secrets.h (git-ignored)
│       └── flora_unit.ino           # firmware
├── lib/
│   ├── main.dart
│   ├── app.dart                     # MaterialApp, theme mode, language + RTL
│   ├── core/
│   │   ├── config/mqtt_config.dart  # broker settings + topic names
│   │   ├── i18n/strings.dart        # English / Arabic text (context.s)
│   │   ├── router/                  # go_router, splash redirect, 404
│   │   ├── settings/                # theme + language (shared_preferences)
│   │   ├── startup/                 # one-time startup (splash)
│   │   ├── theme/app_theme.dart     # FloraPalette + ThemeData
│   │   └── widgets/                 # animated backdrop, fade-in, pulse dot
│   └── features/
│       ├── splash/                  # splash page
│       ├── home/presentation/       # home layout, hero, animated logo
│       └── units/
│           ├── data/                # PlantUnit model, MQTT bus (web + stub)
│           ├── application/         # UnitsController, clock
│           └── presentation/        # card, details dialog, live plant,
│                                    # gauges, tank, mode switch, settings
├── .env.example                     # template -> copy to .env (git-ignored)
├── test/
└── web/
```

## 🔐 Security notes

- Credentials live only in **`.env`** (dashboard) and **`esp32code/flora_unit/secrets.h`** (ESP32). Both are git-ignored; the repo only holds the `*.example` templates.
- Anything in a web app can be read by visitors: give the **dashboard** its **own credential** with access only to `florasense/#`, and change it if it leaks.
- The ESP uses TLS but skips certificate checking (`net.setInsecure()`). For production, load the broker's root CA with `net.setCACert(...)`.

---
