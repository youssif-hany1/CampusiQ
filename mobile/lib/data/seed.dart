import 'dart:math';

import '../models/models.dart';

/// Seed data — the whole simulated building, ported 1:1 from the
/// web app (`src/data/seed.js`) so both apps show the same numbers:
/// 48 rooms (28 classrooms, 12 labs, 8 offices, 3 floors),
/// 144 sensors (temperature / motion / occupancy per room),
/// 96 devices (lighting zone + AC unit per room).
/// Deterministic: same building every launch, like the design.
class Seed {
  Seed._();

  static final _rand = Random(20261215);

  static double _between(double min, double max) =>
      min + _rand.nextDouble() * (max - min);
  static double _round1(double n) => (n * 10).round() / 10;
  static T _pick<T>(List<T> xs) => xs[_rand.nextInt(xs.length)];

  // The first rooms match the design PDF exactly.
  static const _named = <Map<String, Object?>>[
    {
      'code': 'C-101',
      'name': 'Lecture Hall',
      'type': 'Classroom',
      'floor': 1,
      'capacity': 40,
      'occupancy': 32,
      'temp': 23.4
    },
    {
      'code': 'C-102',
      'name': 'Seminar Room',
      'type': 'Classroom',
      'floor': 1,
      'capacity': 24,
      'occupancy': 0,
      'temp': 22.1
    },
    {
      'code': 'L-201',
      'name': 'Computer Lab',
      'type': 'Laboratory',
      'floor': 2,
      'capacity': 30,
      'occupancy': 24,
      'temp': 24.8
    },
    {
      'code': 'L-202',
      'name': 'Physics Lab',
      'type': 'Laboratory',
      'floor': 2,
      'capacity': 24,
      'occupancy': 0,
      'temp': null,
      'offline': true
    },
    {
      'code': 'O-301',
      'name': 'Faculty Office',
      'type': 'Office',
      'floor': 3,
      'capacity': 8,
      'occupancy': 4,
      'temp': 22.6
    },
    {
      'code': 'O-302',
      'name': 'Admin Office',
      'type': 'Office',
      'floor': 3,
      'capacity': 4,
      'occupancy': 0,
      'temp': 22.0
    },
  ];

  static const _classroomNames = [
    'Lecture Hall',
    'Seminar Room',
    'Tutorial Room',
    'Classroom',
    'Lecture Room'
  ];
  static const _labNames = [
    'Computer Lab',
    'Electronics Lab',
    'Networks Lab',
    'Physics Lab',
    'Chemistry Lab',
    'AI Lab',
    'Embedded Systems Lab'
  ];
  static const _officeNames = [
    'Faculty Office',
    'Admin Office',
    'Staff Office',
    'Department Office',
    'IT Office'
  ];

  static ({List<Room> rooms, List<Sensor> sensors, List<Device> devices})
      buildBuilding() {
    final now = DateTime.now();
    final rooms = <Room>[];
    final used = <String>{};

    void addRoom({
      required String code,
      required String name,
      required String type,
      required int floor,
      required int capacity,
      required int occupancy,
      required double? temp,
      bool offline = false,
    }) {
      final occupied = !offline && occupancy > 0;
      rooms.add(Room(
        id: 'room-${code.toLowerCase()}',
        code: code,
        name: name,
        type: type,
        floor: floor,
        capacity: capacity,
        occupancy: offline ? 0 : occupancy,
        temperature: offline ? null : temp,
        humidity: offline ? null : _between(38, 55).round(),
        motion: occupied,
        powerW: offline
            ? 0
            : (occupied ? _between(650, 1450) : _between(60, 220)).round(),
        status: offline
            ? RoomStatus.offline
            : occupied
                ? RoomStatus.occupied
                : RoomStatus.available,
        lastSeen: offline ? now.subtract(const Duration(minutes: 12)) : now,
      ));
      used.add(code);
    }

    for (final r in _named) {
      addRoom(
        code: r['code'] as String,
        name: r['name'] as String,
        type: r['type'] as String,
        floor: r['floor'] as int,
        capacity: r['capacity'] as int,
        occupancy: r['occupancy'] as int,
        temp: (r['temp'] as num?)?.toDouble(),
        offline: r['offline'] == true,
      );
    }

    // Generate the rest: totals 28 classrooms / 12 labs / 8 offices,
    // exactly 32 occupied / 15 available / 1 offline (design).
    // Named rooms already give 3 occupied, 2 available, 1 offline.
    var occupiedLeft = 32 - 3;
    var availableLeft = 15 - 2;
    final plan = <({
      String type,
      String prefix,
      int count,
      List<String> names,
      int capMin,
      int capMax
    })>[
      (
        type: 'Classroom',
        prefix: 'C',
        count: 26,
        names: _classroomNames,
        capMin: 24,
        capMax: 60
      ),
      (
        type: 'Laboratory',
        prefix: 'L',
        count: 10,
        names: _labNames,
        capMin: 20,
        capMax: 36
      ),
      (
        type: 'Office',
        prefix: 'O',
        count: 6,
        names: _officeNames,
        capMin: 4,
        capMax: 10
      ),
    ];

    for (final group in plan) {
      var made = 0;
      var n = 103;
      while (made < group.count) {
        final floor = 1 + (made % 3);
        final code = '${group.prefix}-$floor${n.toString().substring(1)}';
        n++;
        if (used.contains(code)) continue;
        final capacity =
            _between(group.capMin.toDouble(), group.capMax.toDouble()).round();
        int occupancy;
        if (occupiedLeft > 0 &&
            (availableLeft == 0 || _rand.nextDouble() < 0.72)) {
          occupancy = max(1, (capacity * _between(0.25, 0.95)).round());
          occupiedLeft--;
        } else if (availableLeft > 0) {
          occupancy = 0;
          availableLeft--;
        } else {
          occupancy = max(1, (capacity * 0.5).round());
        }
        addRoom(
          code: code,
          name: _pick(group.names),
          type: group.type,
          floor: floor,
          capacity: capacity,
          occupancy: occupancy,
          temp: _round1(_between(21.2, 25.4)),
        );
        made++;
      }
    }

    // Nudge temperatures so the building average is 23.2 °C (design).
    final withTemp = rooms.where((r) => r.temperature != null).toList();
    final avg = withTemp.fold<double>(0, (s, r) => s + r.temperature!) /
        withTemp.length;
    final shift = 23.2 - avg;
    for (var i = 0; i < rooms.length; i++) {
      final t = rooms[i].temperature;
      if (t != null) {
        rooms[i] = rooms[i].copyWith(temperature: _round1(t + shift));
      }
    }

    // Sensors: 3 per room = 144. Design: 138 online / 6 offline —
    // the offline room's 3 plus 3 scattered single-sensor outages.
    final sensors = <Sensor>[];
    for (final room in rooms) {
      final num = room.code.split('-')[1];
      final offline = room.isOffline;
      for (final (prefix, type) in [
        ('TMP', SensorType.temperature),
        ('MOT', SensorType.motion),
        ('OCC', SensorType.occupancy),
      ]) {
        sensors.add(Sensor(
          id: '$prefix-$num',
          type: type,
          roomId: room.id,
          roomCode: room.code,
          roomName: room.name,
          online: !offline,
          battery: offline ? null : _between(80, 99).round(),
          lastUpdated: room.lastSeen,
        ));
      }
    }
    var extraOffline = 3;
    for (var i = 0; i < sensors.length && extraOffline > 0; i++) {
      final s = sensors[i];
      // One outage per type, away from the named design rooms.
      if (s.online &&
          !['101', '102', '201', '202', '301', '302']
              .contains(s.id.split('-')[1]) &&
          s.type.index == 2 - extraOffline + 1) {
        sensors[i] = s.copyWith(
          online: false,
          lastUpdated: now.subtract(const Duration(minutes: 8)),
        );
        // copyWith keeps battery; rebuild to clear it.
        sensors[i] = Sensor(
          id: s.id,
          type: s.type,
          roomId: s.roomId,
          roomCode: s.roomCode,
          roomName: s.roomName,
          online: false,
          battery: null,
          lastUpdated: now.subtract(const Duration(minutes: 8)),
        );
        extraOffline--;
      }
    }

    // Devices: lighting + AC per room = 96 (94 online).
    var devices = <Device>[];
    for (final room in rooms) {
      final num = room.code.split('-')[1];
      final offline = room.isOffline;
      final occupied = room.isOccupied;
      devices.add(Device(
        id: 'LT-$num',
        kind: DeviceKind.light,
        roomId: room.id,
        roomCode: room.code,
        roomName: room.name,
        on: !offline && (occupied || _rand.nextDouble() < 0.35),
        brightness: occupied ? _between(60, 100).round() : 0,
        online: !offline,
        mode: _pick(const [
          DeviceMode.auto,
          DeviceMode.auto,
          DeviceMode.manual,
          DeviceMode.eco
        ]),
        lastUpdated: room.lastSeen,
      ));
      devices.add(Device(
        id: 'AC-$num',
        kind: DeviceKind.ac,
        roomId: room.id,
        roomCode: room.code,
        roomName: room.name,
        on: !offline && (occupied || _rand.nextDouble() < 0.3),
        setpoint: _pick(const [22, 22, 23, 23, 24]),
        online: !offline,
        mode: _pick(const [
          DeviceMode.auto,
          DeviceMode.auto,
          DeviceMode.manual,
          DeviceMode.eco
        ]),
        lastUpdated: room.lastSeen,
      ));
    }
    // Design numbers: 36 lighting zones on, 28 AC units running.
    devices = _tuneOnCount(devices, DeviceKind.light, 36);
    devices = _tuneOnCount(devices, DeviceKind.ac, 28);
    devices = [
      for (final d in devices)
        if (d.isLight && d.on && d.brightness == 0)
          d.copyWith(brightness: 80)
        else if (d.isLight && !d.on)
          d.copyWith(brightness: 0)
        else
          d,
    ];

    return (rooms: rooms, sensors: sensors, devices: devices);
  }

  static List<Device> _tuneOnCount(
      List<Device> devices, DeviceKind kind, int target) {
    final result = [...devices];
    var on = result.where((d) => d.kind == kind && d.on).length;
    for (var i = 0; i < result.length && on != target; i++) {
      final d = result[i];
      if (d.kind != kind || !d.online) continue;
      if (on > target && d.on) {
        result[i] = d.copyWith(on: false);
        on--;
      } else if (on < target && !d.on) {
        result[i] = d.copyWith(on: true);
        on++;
      }
    }
    return result;
  }

  /// Energy series matching the design (today 326.4 kWh on the
  /// mobile Home screen; demand 42.8 kW).
  static EnergyData buildEnergy() {
    const profile = <double>[
      7,
      6.5,
      6,
      6.2,
      7.5,
      11,
      18,
      27,
      36,
      41,
      42.8,
      44.5,
      40,
      38,
      39,
      41,
      37,
      30,
      24,
      18,
      14,
      11,
      9,
      7.5,
    ];
    return const EnergyData(
      todayKwh: 326.4,
      monthKwh: 9826.4,
      liveDemandKw: 42.8,
      peakKw: 48.2,
      peakAt: '08:15',
      vsYesterdayPct: -8.2,
      vsLastMonthPct: -6.4,
      hourlyKw: profile,
      weekly: [
        EnergyPoint('Thu', 540),
        EnergyPoint('Fri', 562),
        EnergyPoint('Sat', 210),
        EnergyPoint('Sun', 184),
        EnergyPoint('Mon', 596),
        EnergyPoint('Tue', 604),
        EnergyPoint('Wed', 326.4),
      ],
      weeklyTotal: 3024.4,
      monthly: [
        EnergyPoint('1–7 Oct', 3200),
        EnergyPoint('8–14 Oct', 3602),
        EnergyPoint('15–21 Oct', 3024.4),
      ],
      breakdown: [
        EnergyBreakdown('Air-conditioning', 5800.3, 58),
        EnergyBreakdown('Lighting', 2653.1, 27),
        EnergyBreakdown('Other equipment', 1474.0, 15),
      ],
    );
  }

  static List<AlertItem> buildAlerts() {
    final now = DateTime.now();
    return [
      AlertItem(
        id: 'al-1',
        severity: AlertSeverity.warning,
        title: 'Temperature above range',
        detail: 'Computer Lab · L-201 — 24.8°C · Recommended below 24°C',
        roomCode: 'L-201',
        ts: now.subtract(const Duration(minutes: 2)),
      ),
      AlertItem(
        id: 'al-2',
        severity: AlertSeverity.critical,
        title: 'Room sensors disconnected',
        detail: 'Physics Lab · L-202 — 3 sensors and 2 devices are offline',
        roomCode: 'L-202',
        ts: now.subtract(const Duration(minutes: 8)),
      ),
      AlertItem(
        id: 'al-3',
        severity: AlertSeverity.info,
        title: 'Evening schedule is ready',
        detail:
            'Main Academic Building — Lighting dims and unoccupied AC turns off at 6:00 PM',
        ts: now.subtract(const Duration(minutes: 25)),
        read: true,
      ),
    ];
  }

  static List<ScheduleItem> buildSchedules() => const [
        ScheduleItem(
          id: 'sch-1',
          name: 'Weekday opening',
          days: 'Mon–Fri',
          time: '07:30',
          action: 'Lights 75% · AC 22°C',
        ),
        ScheduleItem(
          id: 'sch-2',
          name: 'After-hours shutdown',
          days: 'Mon–Fri',
          time: '18:00',
          action: 'Lights off · AC off',
        ),
        ScheduleItem(
          id: 'sch-3',
          name: 'Evening Eco mode',
          days: 'Every day',
          time: '18:00',
          action: 'Lighting dims · unoccupied AC off',
        ),
      ];
}
