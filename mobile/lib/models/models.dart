/// Data models — shapes are identical to the web app
/// (`src/data/seed.js`) and docs/API-CONTRACT.md, so the same
/// JSON works in demo, live (MQTT) and api (REST) modes.
library;

enum RoomStatus { occupied, available, offline }

enum SensorType { temperature, motion, occupancy }

enum DeviceKind { light, ac }

enum DeviceMode { auto, manual, eco }

enum AlertSeverity { info, warning, critical }

RoomStatus roomStatusFrom(String? s) => switch (s) {
      'occupied' => RoomStatus.occupied,
      'offline' => RoomStatus.offline,
      _ => RoomStatus.available,
    };

DeviceMode deviceModeFrom(String? s) => switch (s) {
      'manual' => DeviceMode.manual,
      'eco' => DeviceMode.eco,
      _ => DeviceMode.auto,
    };

class Room {
  const Room({
    required this.id,
    required this.code,
    required this.name,
    required this.type,
    required this.floor,
    required this.capacity,
    required this.occupancy,
    required this.temperature,
    required this.humidity,
    required this.motion,
    required this.powerW,
    required this.status,
    this.isLive = false,
    this.deviceId,
    required this.lastSeen,
    this.flame = false,
  });

  final String id;
  final String code; // e.g. C-101
  final String name; // e.g. Lecture Hall
  final String type; // Classroom | Laboratory | Office
  final int floor;
  final int capacity;
  final int occupancy;
  final double? temperature;
  final int? humidity;
  final bool motion;
  final int powerW;
  final RoomStatus status;

  /// True for the 4 prototype rooms in live mode.
  final bool isLive;
  final String? deviceId; // esp32-room1 .. esp32-room4
  final DateTime lastSeen;
  final bool flame;

  bool get isOccupied => status == RoomStatus.occupied;
  bool get isOffline => status == RoomStatus.offline;

  Room copyWith({
    int? occupancy,
    double? temperature,
    bool clearTemperature = false,
    int? humidity,
    bool? motion,
    int? powerW,
    RoomStatus? status,
    bool? isLive,
    String? deviceId,
    DateTime? lastSeen,
    bool? flame,
  }) {
    return Room(
      id: id,
      code: code,
      name: name,
      type: type,
      floor: floor,
      capacity: capacity,
      occupancy: occupancy ?? this.occupancy,
      temperature: clearTemperature ? null : (temperature ?? this.temperature),
      humidity: humidity ?? this.humidity,
      motion: motion ?? this.motion,
      powerW: powerW ?? this.powerW,
      status: status ?? this.status,
      isLive: isLive ?? this.isLive,
      deviceId: deviceId ?? this.deviceId,
      lastSeen: lastSeen ?? this.lastSeen,
      flame: flame ?? this.flame,
    );
  }

  factory Room.fromJson(Map<String, dynamic> j) => Room(
        id: j['id'] as String,
        code: j['code'] as String,
        name: j['name'] as String,
        type: j['type'] as String,
        floor: (j['floor'] as num).toInt(),
        capacity: (j['capacity'] as num).toInt(),
        occupancy: (j['occupancy'] as num?)?.toInt() ?? 0,
        temperature: (j['temperature'] as num?)?.toDouble(),
        humidity: (j['humidity'] as num?)?.toInt(),
        motion: j['motion'] == true,
        powerW: (j['powerW'] as num?)?.toInt() ?? 0,
        status: roomStatusFrom(j['status'] as String?),
        isLive: j['isLive'] == true,
        deviceId: j['deviceId'] as String?,
        lastSeen: DateTime.fromMillisecondsSinceEpoch(
            (j['lastSeen'] as num?)?.toInt() ??
                DateTime.now().millisecondsSinceEpoch),
        flame: j['flame'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'type': type,
        'floor': floor,
        'capacity': capacity,
        'occupancy': occupancy,
        'temperature': temperature,
        'humidity': humidity,
        'motion': motion,
        'powerW': powerW,
        'status': status.name,
        'isLive': isLive,
        'deviceId': deviceId,
        'lastSeen': lastSeen.millisecondsSinceEpoch,
        'flame': flame,
      };
}

class Sensor {
  const Sensor({
    required this.id,
    required this.type,
    required this.roomId,
    required this.roomCode,
    required this.roomName,
    required this.online,
    required this.battery,
    required this.lastUpdated,
  });

  final String id; // TMP-101 / MOT-101 / OCC-101
  final SensorType type;
  final String roomId;
  final String roomCode;
  final String roomName;
  final bool online;
  final int? battery; // percent, null when offline
  final DateTime lastUpdated;

  String get typeLabel => switch (type) {
        SensorType.temperature => 'Temperature',
        SensorType.motion => 'Motion',
        SensorType.occupancy => 'Occupancy',
      };

  Sensor copyWith({bool? online, int? battery, DateTime? lastUpdated}) =>
      Sensor(
        id: id,
        type: type,
        roomId: roomId,
        roomCode: roomCode,
        roomName: roomName,
        online: online ?? this.online,
        battery: battery ?? this.battery,
        lastUpdated: lastUpdated ?? this.lastUpdated,
      );

  factory Sensor.fromJson(Map<String, dynamic> j) => Sensor(
        id: j['id'] as String,
        type: switch (j['type']) {
          'Motion' => SensorType.motion,
          'Occupancy' => SensorType.occupancy,
          _ => SensorType.temperature,
        },
        roomId: j['roomId'] as String,
        roomCode: j['roomCode'] as String,
        roomName: j['roomName'] as String,
        online: j['status'] != 'offline',
        battery: (j['battery'] as num?)?.toInt(),
        lastUpdated: DateTime.fromMillisecondsSinceEpoch(
            (j['lastUpdated'] as num?)?.toInt() ??
                DateTime.now().millisecondsSinceEpoch),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': typeLabel,
        'roomId': roomId,
        'roomCode': roomCode,
        'roomName': roomName,
        'status': online ? 'online' : 'offline',
        'battery': battery,
        'lastUpdated': lastUpdated.millisecondsSinceEpoch,
      };
}

class Device {
  const Device({
    required this.id,
    required this.kind,
    required this.roomId,
    required this.roomCode,
    required this.roomName,
    required this.on,
    this.brightness = 0,
    this.setpoint = 22,
    required this.online,
    required this.mode,
    required this.lastUpdated,
  });

  final String id; // LT-101 / AC-101
  final DeviceKind kind;
  final String roomId;
  final String roomCode;
  final String roomName;
  final bool on;

  /// Lighting only, 0-100.
  final int brightness;

  /// AC only, 16-30 °C.
  final int setpoint;
  final bool online;
  final DeviceMode mode;
  final DateTime lastUpdated;

  bool get isLight => kind == DeviceKind.light;
  String get kindLabel => isLight ? 'Lighting' : 'Air-conditioning';

  Device copyWith({
    bool? on,
    int? brightness,
    int? setpoint,
    bool? online,
    DeviceMode? mode,
    DateTime? lastUpdated,
  }) =>
      Device(
        id: id,
        kind: kind,
        roomId: roomId,
        roomCode: roomCode,
        roomName: roomName,
        on: on ?? this.on,
        brightness: brightness ?? this.brightness,
        setpoint: setpoint ?? this.setpoint,
        online: online ?? this.online,
        mode: mode ?? this.mode,
        lastUpdated: lastUpdated ?? this.lastUpdated,
      );

  factory Device.fromJson(Map<String, dynamic> j) => Device(
        id: j['id'] as String,
        kind: j['kind'] == 'ac' ? DeviceKind.ac : DeviceKind.light,
        roomId: j['roomId'] as String,
        roomCode: j['roomCode'] as String,
        roomName: j['roomName'] as String,
        on: j['on'] == true,
        brightness: (j['brightness'] as num?)?.toInt() ?? 0,
        setpoint: (j['setpoint'] as num?)?.toInt() ?? 22,
        online: j['status'] != 'offline',
        mode: deviceModeFrom(j['mode'] as String?),
        lastUpdated: DateTime.fromMillisecondsSinceEpoch(
            (j['lastUpdated'] as num?)?.toInt() ??
                DateTime.now().millisecondsSinceEpoch),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'roomId': roomId,
        'roomCode': roomCode,
        'roomName': roomName,
        'on': on,
        'brightness': brightness,
        'setpoint': setpoint,
        'status': online ? 'online' : 'offline',
        'mode': mode.name,
        'lastUpdated': lastUpdated.millisecondsSinceEpoch,
      };
}

class EnergyPoint {
  const EnergyPoint(this.label, this.kwh);
  final String label;
  final double kwh;
}

class EnergyBreakdown {
  const EnergyBreakdown(this.label, this.kwh, this.pct);
  final String label;
  final double kwh;
  final int pct;
}

class EnergyData {
  const EnergyData({
    required this.todayKwh,
    required this.monthKwh,
    required this.liveDemandKw,
    required this.peakKw,
    required this.peakAt,
    required this.vsYesterdayPct,
    required this.vsLastMonthPct,
    required this.hourlyKw,
    required this.weekly,
    required this.weeklyTotal,
    required this.monthly,
    required this.breakdown,
  });

  final double todayKwh;
  final double monthKwh;
  final double liveDemandKw;
  final double peakKw;
  final String peakAt;
  final double vsYesterdayPct;
  final double vsLastMonthPct;

  /// Demand profile, kW per hour (24 values).
  final List<double> hourlyKw;
  final List<EnergyPoint> weekly;
  final double weeklyTotal;
  final List<EnergyPoint> monthly;
  final List<EnergyBreakdown> breakdown;

  EnergyData copyWith({double? liveDemandKw, double? todayKwh}) => EnergyData(
        todayKwh: todayKwh ?? this.todayKwh,
        monthKwh: monthKwh,
        liveDemandKw: liveDemandKw ?? this.liveDemandKw,
        peakKw: peakKw,
        peakAt: peakAt,
        vsYesterdayPct: vsYesterdayPct,
        vsLastMonthPct: vsLastMonthPct,
        hourlyKw: hourlyKw,
        weekly: weekly,
        weeklyTotal: weeklyTotal,
        monthly: monthly,
        breakdown: breakdown,
      );

  factory EnergyData.fromJson(Map<String, dynamic> j) {
    List<EnergyPoint> points(String key, String labelKey) =>
        ((j[key] as List?) ?? const [])
            .map((e) => EnergyPoint(
                  (e as Map)[labelKey].toString(),
                  ((e)['kwh'] as num).toDouble(),
                ))
            .toList();
    return EnergyData(
      todayKwh: (j['todayKwh'] as num?)?.toDouble() ?? 0,
      monthKwh: (j['monthKwh'] as num?)?.toDouble() ?? 0,
      liveDemandKw: (j['liveDemandKw'] as num?)?.toDouble() ?? 0,
      peakKw: (j['peakKw'] as num?)?.toDouble() ?? 0,
      peakAt: j['peakAt']?.toString() ?? '--:--',
      vsYesterdayPct: (j['vsYesterdayPct'] as num?)?.toDouble() ?? 0,
      vsLastMonthPct: (j['vsLastMonthPct'] as num?)?.toDouble() ?? 0,
      hourlyKw: ((j['hourly'] as List?) ?? const [])
          .map((e) => ((e as Map)['kw'] as num).toDouble())
          .toList(),
      weekly: points('weekly', 'day'),
      weeklyTotal: (j['weeklyTotal'] as num?)?.toDouble() ?? 0,
      monthly: points('monthly', 'label'),
      breakdown: ((j['breakdown'] as List?) ?? const [])
          .map((e) => EnergyBreakdown(
                (e as Map)['label'].toString(),
                ((e)['kwh'] as num).toDouble(),
                ((e)['pct'] as num).toInt(),
              ))
          .toList(),
    );
  }
}

class AlertItem {
  const AlertItem({
    required this.id,
    required this.severity,
    required this.title,
    required this.detail,
    this.roomCode,
    required this.ts,
    this.read = false,
  });

  final String id;
  final AlertSeverity severity;
  final String title;
  final String detail;
  final String? roomCode;
  final DateTime ts;
  final bool read;

  AlertItem copyWith({bool? read}) => AlertItem(
        id: id,
        severity: severity,
        title: title,
        detail: detail,
        roomCode: roomCode,
        ts: ts,
        read: read ?? this.read,
      );

  factory AlertItem.fromJson(Map<String, dynamic> j) => AlertItem(
        id: j['id'].toString(),
        severity: switch (j['severity']) {
          'critical' => AlertSeverity.critical,
          'warning' => AlertSeverity.warning,
          _ => AlertSeverity.info,
        },
        title: j['title']?.toString() ?? '',
        detail: j['detail']?.toString() ?? '',
        roomCode: j['roomCode'] as String?,
        ts: DateTime.fromMillisecondsSinceEpoch(
            (j['ts'] as num?)?.toInt() ??
                DateTime.now().millisecondsSinceEpoch),
        read: j['read'] == true,
      );
}

/// A building schedule, persisted locally in Hive (course CRUD).
class ScheduleItem {
  const ScheduleItem({
    required this.id,
    required this.name,
    required this.days,
    required this.time,
    required this.action,
    this.scope = 'all',
    this.enabled = true,
  });

  final String id;
  final String name;
  final String days; // e.g. Mon–Fri
  final String time; // HH:mm
  final String action; // e.g. Lights 75% · AC 22°C
  final String scope;
  final bool enabled;

  ScheduleItem copyWith({
    String? name,
    String? days,
    String? time,
    String? action,
    bool? enabled,
  }) =>
      ScheduleItem(
        id: id,
        name: name ?? this.name,
        days: days ?? this.days,
        time: time ?? this.time,
        action: action ?? this.action,
        scope: scope,
        enabled: enabled ?? this.enabled,
      );

  factory ScheduleItem.fromJson(Map<String, dynamic> j) => ScheduleItem(
        id: j['id'].toString(),
        name: j['name']?.toString() ?? '',
        days: j['days']?.toString() ?? 'Every day',
        time: j['time']?.toString() ?? '08:00',
        action: j['action']?.toString() ?? '',
        scope: j['scope']?.toString() ?? 'all',
        enabled: j['enabled'] != false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'days': days,
        'time': time,
        'action': action,
        'scope': scope,
        'enabled': enabled,
      };
}
