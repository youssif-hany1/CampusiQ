# CampusIQ — API & MQTT Contract

This is the frozen contract between the web front-end (done), the
ASP.NET Core backend (to be built), and the ESP32 prototype nodes.
Implement exactly these shapes and the web app switches modes by
editing one file (`src/config.js`) — no page changes.

## 1. MQTT (prototype ↔ broker ↔ web / backend)

Broker: HiveMQ Cloud (free tier) or any MQTT broker with TLS +
WebSockets. ESP32 nodes connect MQTT/TLS on **8883**; the web app
connects secure WebSockets on **8884** (live mode, until the
backend exists). Later the backend subscribes to the same topics
and the web switches to REST (`api` mode).

| Topic | Direction | QoS | Retained |
|---|---|---|---|
| `college/{deviceId}/telemetry` | ESP32 → web/backend | 0 | no |
| `college/{deviceId}/status` | ESP32 → web/backend | 1 | yes |
| `college/{deviceId}/availability` | ESP32/broker → web/backend | 1 | yes |
| `college/{deviceId}/commands` | web/backend → ESP32 | 1 | no |
| `college/{deviceId}/ack` | ESP32 → web/backend | 1 | no |
| `college/{deviceId}/config` | web/backend → ESP32 | 1 | yes |

`deviceId` values: `esp32-room1` … `esp32-room4`, mapped to rooms
C-101, C-102, L-201, O-301 in `src/config.js` (`prototypeRooms`).

### Telemetry (every 2 s)

```json
{
  "deviceId": "esp32-room1",
  "ts": "2026-12-15T14:00:00Z",
  "temperature": 23.4,
  "humidity": 45,
  "motion": true,
  "occupancy": 24,
  "powerW": 850,
  "flame": false,
  "light": { "on": true, "brightness": 80 },
  "ac": { "on": true, "setpoint": 22 }
}
```

### Availability

Plain text `online` (published retained on connect) / `offline`
(MQTT Last Will, retained, QoS 1, keep-alive 30 s).

### Command (web → ESP32)

```json
{ "cmdId": "cmd-1734-1", "target": "light", "action": "set",
  "on": true, "brightness": 75, "mode": "manual" }
{ "cmdId": "cmd-1734-2", "target": "ac", "action": "set",
  "on": true, "setpoint": 22, "mode": "manual" }
```

`target` is `light` or `ac`; `mode` is `auto` | `manual` | `eco`;
`brightness` 0–100; `setpoint` 16–30.

### Ack (ESP32 → web, after applying)

```json
{ "cmdId": "cmd-1734-1", "deviceId": "esp32-room1", "ok": true,
  "state": { "light": { "on": true, "brightness": 75 },
             "ac": { "on": true, "setpoint": 22 } },
  "ts": "2026-12-15T14:00:01Z" }
```

UI rule: a control stays "pending" until the ack with the same
`cmdId` arrives. On timeout (10 s, `commandTimeoutMs`) the UI
reverts and shows "device did not confirm" — it never lies.

## 2. REST (web ↔ ASP.NET Core backend, `api` mode)

Base URL from `apiBaseUrl` in `src/config.js`, e.g.
`http://localhost:5000/api`. All endpoints except login require
`Authorization: Bearer <JWT>`. The web polls every 2 seconds.

| Method & path | Purpose | Response |
|---|---|---|
| `POST /auth/login` | Sign in | `{ token, user: { name, role } }` |
| `GET /rooms` | All 48 rooms, current state | `Room[]` |
| `GET /sensors` | All 144 sensors | `Sensor[]` |
| `GET /devices` | All 96 devices | `Device[]` |
| `GET /energy/summary` | Energy totals + series | `Energy` |
| `GET /alerts` | Current alerts | `Alert[]` |
| `POST /alerts/{id}/read` | Mark alert read | 204 |
| `GET /schedules` | Schedules | `Schedule[]` |
| `POST /schedules` | Create schedule | `Schedule` |
| `PUT /schedules/{id}` | Update schedule | `Schedule` |
| `DELETE /schedules/{id}` | Delete schedule | 204 |
| `POST /rooms/{roomId}/commands` | Send device command | `{ cmdId, ok, state }` |

`POST /rooms/{roomId}/commands` body is the MQTT command object
above; the backend publishes it to
`college/{deviceId}/commands`, waits for the ack (10 s), and
returns it. `ok:false` or a timeout must not be reported as success.

### Shapes (identical to `src/data/seed.js`)

```jsonc
// Room
{ "id": "room-c-101", "code": "C-101", "name": "Lecture Hall",
  "type": "Classroom", "floor": 1, "capacity": 40, "occupancy": 32,
  "temperature": 23.4, "humidity": 45, "motion": true, "powerW": 1150,
  "status": "occupied",            // occupied | available | offline
  "isLive": true, "deviceId": "esp32-room1",
  "lastSeen": 1765800000000, "flame": false }

// Sensor
{ "id": "TMP-101", "type": "Temperature",   // Temperature|Motion|Occupancy
  "roomId": "room-c-101", "roomCode": "C-101", "roomName": "Lecture Hall",
  "status": "online", "battery": 98, "lastUpdated": 1765800000000 }

// Device
{ "id": "LT-101", "kind": "light",          // light | ac
  "roomId": "room-c-101", "roomCode": "C-101", "roomName": "Lecture Hall",
  "on": true, "brightness": 80,             // light only
  "setpoint": 22,                           // ac only
  "status": "online", "mode": "auto",       // auto | manual | eco
  "lastUpdated": 1765800000000 }

// Energy
{ "todayKwh": 284.6, "monthKwh": 9826.4, "liveDemandKw": 42.8,
  "peakKw": 48.2, "peakAt": "08:15",
  "vsYesterdayPct": -12.4, "vsLastMonthPct": -6.4,
  "hourly":  [{ "hour": 0, "kw": 7, "yesterdayKw": 8.3 }],
  "weekly":  [{ "day": "Thu", "kwh": 540 }],
  "weeklyTotal": 3024.4,
  "monthly": [{ "label": "1–7 Oct", "kwh": 3200 }],
  "breakdown": [{ "label": "Air-conditioning", "kwh": 5800.3, "pct": 58 }] }

// Alert
{ "id": "al-1", "severity": "warning",      // info | warning | critical
  "title": "Temperature above comfort range",
  "detail": "Computer Lab · L-201 — 24.8°C",
  "roomCode": "L-201", "ts": 1765800000000, "read": false }

// Schedule
{ "id": "sch-1", "name": "After-hours shutdown", "days": "Mon–Fri",
  "time": "18:00", "action": "Lights off · AC off",
  "scope": "all", "enabled": true }
```

### Auth notes

JWT access token 15 min + rotating refresh token 7 days (per
project documentation). The web stores the access token in
localStorage (`campusiq.jwt`) and sends it on every request.
Roles: Administrator (full control), Staff (view + control),
Viewer (view only) — enforce on the backend; the UI assumes
Administrator until roles are wired.

## 3. Acceptance tests (before defense day)

1. Unplug one ESP32 → its room shows offline in the web within
   ~30 s (Last Will), everything else keeps working.
2. Turn off a prototype room's light from the web → ack returns,
   UI confirms, the physical light actually turns off.
3. Send a command to a disconnected room → UI says "did not
   confirm" after the timeout, never "done".
4. Demo mode with no internet/backend → 48 rooms update every 2 s.
5. Warm the temperature sensor by hand → web reading rises within
   a few seconds in live mode.
