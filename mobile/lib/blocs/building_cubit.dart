import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config.dart';
import '../data/api_service.dart';
import '../data/mqtt_service.dart';
import '../data/seed.dart';
import '../data/simulation.dart';
import '../data/storage_service.dart';
import '../models/app_settings.dart';
import '../models/models.dart';

/// Immutable building snapshot rendered by every screen.
class BuildingState extends Equatable {
  const BuildingState({
    required this.rooms,
    required this.sensors,
    required this.devices,
    required this.energy,
    required this.alerts,
    required this.schedules,
    this.pendingDeviceIds = const {},
    this.connectionLabel = 'Demo mode',
    this.banner,
    required this.lastSync,
  });

  final List<Room> rooms;
  final List<Sensor> sensors;
  final List<Device> devices;
  final EnergyData energy;
  final List<AlertItem> alerts;
  final List<ScheduleItem> schedules;

  /// Devices waiting for an ack — UI shows a spinner on these.
  final Set<String> pendingDeviceIds;
  final String connectionLabel;

  /// Non-fatal warning shown as a banner (e.g. broker not configured).
  final String? banner;
  final DateTime lastSync;

  int get occupiedRooms => rooms.where((r) => r.isOccupied).length;
  int get availableRooms =>
      rooms.where((r) => r.status == RoomStatus.available).length;
  int get offlineRooms => rooms.where((r) => r.isOffline).length;
  int get onlineSensors => sensors.where((s) => s.online).length;
  int get offlineSensors => sensors.length - onlineSensors;
  int get onlineDevices => devices.where((d) => d.online).length;
  int get lightsOn => devices.where((d) => d.isLight && d.on).length;
  int get acOn => devices.where((d) => !d.isLight && d.on).length;
  int get unreadAlerts => alerts.where((a) => !a.read).length;

  double get averageTemperature {
    final temps = rooms
        .where((r) => r.temperature != null)
        .map((r) => r.temperature!)
        .toList();
    if (temps.isEmpty) return 0;
    return temps.reduce((a, b) => a + b) / temps.length;
  }

  Room? roomByCode(String code) {
    for (final r in rooms) {
      if (r.code == code) return r;
    }
    return null;
  }

  List<Sensor> sensorsOf(String roomId) =>
      sensors.where((s) => s.roomId == roomId).toList();
  List<Device> devicesOf(String roomId) =>
      devices.where((d) => d.roomId == roomId).toList();

  BuildingState copyWith({
    List<Room>? rooms,
    List<Sensor>? sensors,
    List<Device>? devices,
    EnergyData? energy,
    List<AlertItem>? alerts,
    List<ScheduleItem>? schedules,
    Set<String>? pendingDeviceIds,
    String? connectionLabel,
    String? banner,
    bool clearBanner = false,
    DateTime? lastSync,
  }) =>
      BuildingState(
        rooms: rooms ?? this.rooms,
        sensors: sensors ?? this.sensors,
        devices: devices ?? this.devices,
        energy: energy ?? this.energy,
        alerts: alerts ?? this.alerts,
        schedules: schedules ?? this.schedules,
        pendingDeviceIds: pendingDeviceIds ?? this.pendingDeviceIds,
        connectionLabel: connectionLabel ?? this.connectionLabel,
        banner: clearBanner ? null : (banner ?? this.banner),
        lastSync: lastSync ?? this.lastSync,
      );

  @override
  List<Object?> get props => [
        rooms,
        sensors,
        devices,
        energy,
        alerts,
        schedules,
        pendingDeviceIds,
        connectionLabel,
        banner,
        lastSync,
      ];
}

/// Building Cubit — owns the data source for the active mode:
///  demo: simulation timer only.
///  live: simulation for 44 rooms + MQTT for the 4 prototype rooms.
///  api : Dio polling of the REST contract every 2 s.
/// Screens only read [BuildingState]; all logic lives here.
class BuildingCubit extends Cubit<BuildingState> {
  BuildingCubit(this._storage, this._api, this._mqtt, this._settings)
      : super(_initialState(_storage, _settings));

  final StorageService _storage;
  final ApiService _api;
  final MqttService _mqtt;

  /// Active settings from the side drawer. [applySettings] swaps
  /// them at runtime (mode, broker, API URL, refresh interval)
  /// without restarting the app.
  AppSettings _settings;
  AppSettings get settings => _settings;
  final Simulation _simulation = Simulation();

  Timer? _timer;
  StreamSubscription<MqttEvent>? _mqttSub;
  final Map<String, Completer<bool>> _ackWaiters = {};
  final Set<String> _appliedSchedules = {};
  int _cmdSeq = 0;
  int _tickCount = 0;

  static BuildingState _initialState(
      StorageService storage, AppSettings settings) {
    final building = Seed.buildBuilding();
    return BuildingState(
      rooms: building.rooms,
      sensors: building.sensors,
      devices: building.devices,
      energy: Seed.buildEnergy(),
      alerts: Seed.buildAlerts(),
      schedules: storage.loadSchedules() ?? Seed.buildSchedules(),
      connectionLabel: switch (settings.mode) {
        DataMode.demo => 'Demo mode · simulated data',
        DataMode.live => 'Live mode · connecting to broker…',
        DataMode.api => 'API mode · connecting to backend…',
      },
      lastSync: DateTime.now(),
    );
  }

  Future<void> start() => applySettings(_settings);

  /// (Re)configure the data source from [settings]: stops the old
  /// timer / MQTT connection, then starts the selected mode.
  /// Called on launch and whenever the drawer settings change.
  Future<void> applySettings(AppSettings settings) async {
    _settings = settings;
    _timer?.cancel();
    await _mqttSub?.cancel();
    _mqttSub = null;
    _mqtt.disconnect();
    _api.setBaseUrl(settings.apiBaseUrl);

    switch (settings.mode) {
      case DataMode.demo:
        emit(state.copyWith(
          connectionLabel: 'Demo mode · simulated data',
          clearBanner: true,
        ));
        _startSimulationTimer();
      case DataMode.live:
        _startSimulationTimer();
        if (!settings.brokerConfigured) {
          emit(state.copyWith(
            connectionLabel: 'Live mode · broker not configured',
            banner:
                'Live mode: enter your HiveMQ broker URL and credentials in the side menu settings to connect the prototype. Showing simulated data meanwhile.',
          ));
        } else {
          emit(state.copyWith(
            connectionLabel: 'Live mode · connecting to broker…',
            clearBanner: true,
          ));
          _mqttSub = _mqtt.events.listen(_onMqttEvent);
          final ok = await _mqtt.connect(
            brokerUrl: settings.brokerUrl,
            username: settings.brokerUsername,
            password: settings.brokerPassword,
          );
          if (isClosed) return;
          emit(state.copyWith(
            connectionLabel:
                ok ? 'Live · broker connected' : 'Live · broker unreachable',
            banner: ok
                ? null
                : 'Could not connect to the MQTT broker. Simulated rooms keep running.',
            clearBanner: ok,
          ));
        }
      case DataMode.api:
        emit(state.copyWith(
          connectionLabel: 'API mode · connecting to backend…',
          clearBanner: true,
        ));
        await _pollApi();
        _timer = Timer.periodic(settings.refreshInterval, (_) => _pollApi());
    }
  }

  void _startSimulationTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_settings.refreshInterval, (_) => _tick());
  }

  void _tick() {
    _tickCount++;
    final rooms = _simulation.tickRooms(state.rooms, state.devices);
    final demand = _simulation.tickDemand(state.energy.liveDemandKw, rooms);
    emit(state.copyWith(
      rooms: rooms,
      energy: state.energy.copyWith(
        liveDemandKw: demand,
        todayKwh:
            state.energy.todayKwh + demand * _settings.refreshSeconds / 3600,
      ),
      lastSync: DateTime.now(),
    ));
    _applyDueSchedules();
    // Cache readings every ~30 s for instant launch next time.
    if (_tickCount % 15 == 0) _storage.cacheRooms(state.rooms);
  }

  Future<void> _pollApi() async {
    try {
      final results = await Future.wait([
        _api.fetchRooms(),
        _api.fetchSensors(),
        _api.fetchDevices(),
        _api.fetchEnergy(),
        _api.fetchAlerts(),
      ]);
      emit(state.copyWith(
        rooms: results[0] as List<Room>,
        sensors: results[1] as List<Sensor>,
        devices: results[2] as List<Device>,
        energy: results[3] as EnergyData,
        alerts: results[4] as List<AlertItem>,
        connectionLabel: 'API · backend connected',
        clearBanner: true,
        lastSync: DateTime.now(),
      ));
    } catch (_) {
      emit(state.copyWith(
        connectionLabel: 'API · backend unreachable',
        banner:
            'API mode: backend unreachable at ${_settings.apiBaseUrl}. Showing last known data.',
      ));
    }
  }

  Future<void> refresh() async {
    if (_settings.mode == DataMode.api) {
      await _pollApi();
    } else {
      _tick();
    }
  }

  // ------------------------------------------------------------
  // Live mode: telemetry / availability / ack from ESP32 nodes
  // ------------------------------------------------------------
  void _onMqttEvent(MqttEvent event) {
    final roomCode = AppConfig.prototypeRooms[event.deviceId];
    if (roomCode == null) return;
    switch (event.kind) {
      case 'telemetry':
      case 'status':
        _applyTelemetry(event.deviceId, roomCode, event.payload);
      case 'availability':
        _applyAvailability(roomCode, event.payload['value'] == 'online');
      case 'ack':
        final cmdId = event.payload['cmdId']?.toString();
        final waiter = _ackWaiters.remove(cmdId);
        waiter?.complete(event.payload['ok'] == true);
        final confirmed = event.payload['state'];
        if (confirmed is Map) {
          _applyTelemetry(
              event.deviceId, roomCode, Map<String, dynamic>.from(confirmed));
        }
    }
  }

  void _applyTelemetry(
      String deviceId, String roomCode, Map<String, dynamic> p) {
    final now = DateTime.now();
    final rooms = [
      for (final r in state.rooms)
        if (r.code == roomCode)
          r.copyWith(
            occupancy: (p['occupancy'] as num?)?.toInt() ?? r.occupancy,
            temperature:
                (p['temperature'] as num?)?.toDouble() ?? r.temperature,
            humidity: (p['humidity'] as num?)?.toInt() ?? r.humidity,
            motion: p['motion'] == true,
            powerW: (p['powerW'] as num?)?.toInt() ?? r.powerW,
            status: ((p['occupancy'] as num?)?.toInt() ?? r.occupancy) > 0
                ? RoomStatus.occupied
                : RoomStatus.available,
            isLive: true,
            deviceId: deviceId,
            lastSeen: now,
            flame: p['flame'] == true,
          )
        else
          r,
    ];
    final light =
        p['light'] is Map ? Map<String, dynamic>.from(p['light'] as Map) : null;
    final ac =
        p['ac'] is Map ? Map<String, dynamic>.from(p['ac'] as Map) : null;
    final devices = [
      for (final d in state.devices)
        if (d.roomCode == roomCode && d.isLight && light != null)
          d.copyWith(
            on: light['on'] == true,
            brightness: (light['brightness'] as num?)?.toInt() ?? d.brightness,
            online: true,
            lastUpdated: now,
          )
        else if (d.roomCode == roomCode && !d.isLight && ac != null)
          d.copyWith(
            on: ac['on'] == true,
            setpoint: (ac['setpoint'] as num?)?.toInt() ?? d.setpoint,
            online: true,
            lastUpdated: now,
          )
        else
          d,
    ];
    final sensors = [
      for (final s in state.sensors)
        if (s.roomCode == roomCode)
          s.copyWith(online: true, lastUpdated: now)
        else
          s,
    ];
    emit(state.copyWith(
      rooms: rooms,
      devices: devices,
      sensors: sensors,
      lastSync: now,
    ));
    if (p['flame'] == true) {
      _addAlert(AlertItem(
        id: 'flame-$roomCode-${now.millisecondsSinceEpoch}',
        severity: AlertSeverity.critical,
        title: 'Flame detected',
        detail: 'Room $roomCode reported a flame sensor alarm.',
        roomCode: roomCode,
        ts: now,
      ));
    }
  }

  void _applyAvailability(String roomCode, bool online) {
    final now = DateTime.now();
    emit(state.copyWith(
      rooms: [
        for (final r in state.rooms)
          if (r.code == roomCode)
            r.copyWith(
              status: online
                  ? (r.occupancy > 0
                      ? RoomStatus.occupied
                      : RoomStatus.available)
                  : RoomStatus.offline,
              isLive: true,
              lastSeen: now,
            )
          else
            r,
      ],
      devices: [
        for (final d in state.devices)
          if (d.roomCode == roomCode)
            d.copyWith(online: online, lastUpdated: now)
          else
            d,
      ],
      sensors: [
        for (final s in state.sensors)
          if (s.roomCode == roomCode)
            s.copyWith(online: online, lastUpdated: now)
          else
            s,
      ],
      lastSync: now,
    ));
    if (!online) {
      _addAlert(AlertItem(
        id: 'offline-$roomCode-${now.millisecondsSinceEpoch}',
        severity: AlertSeverity.critical,
        title: 'Prototype room disconnected',
        detail: 'Room $roomCode stopped reporting (Last Will).',
        roomCode: roomCode,
        ts: now,
      ));
    }
  }

  // ------------------------------------------------------------
  // Commands: pending -> ack -> confirmed (never optimistic lies)
  // ------------------------------------------------------------
  Future<bool> sendDeviceCommand(
    Device device, {
    bool? on,
    int? brightness,
    int? setpoint,
    DeviceMode? mode,
  }) async {
    if (!device.online) return false;
    final room = state.roomByCode(device.roomCode);
    emit(state
        .copyWith(pendingDeviceIds: {...state.pendingDeviceIds, device.id}));

    var confirmed = false;
    try {
      final command = <String, dynamic>{
        'cmdId': 'cmd-${DateTime.now().millisecondsSinceEpoch}-${_cmdSeq++}',
        'target': device.isLight ? 'light' : 'ac',
        'action': 'set',
        if (on != null) 'on': on,
        if (brightness != null) 'brightness': brightness,
        if (setpoint != null) 'setpoint': setpoint,
        'mode': (mode ?? DeviceMode.manual).name,
      };

      if (_settings.mode == DataMode.api) {
        confirmed = await _api
            .sendCommand(device.roomId, command)
            .timeout(AppConfig.commandTimeout, onTimeout: () => false);
      } else if (_settings.mode == DataMode.live &&
          room != null &&
          room.isLive &&
          room.deviceId != null) {
        final waiter = Completer<bool>();
        _ackWaiters[command['cmdId'] as String] = waiter;
        final published = _mqtt.publishCommand(room.deviceId!, command);
        confirmed = published &&
            await waiter.future.timeout(AppConfig.commandTimeout,
                onTimeout: () {
              _ackWaiters.remove(command['cmdId']);
              return false;
            });
      } else {
        // Demo (or simulated room in live mode): simulated ack.
        await Future<void>.delayed(const Duration(milliseconds: 600));
        confirmed = true;
      }
    } catch (_) {
      confirmed = false;
    }

    final pending = {...state.pendingDeviceIds}..remove(device.id);
    if (confirmed) {
      emit(state.copyWith(
        pendingDeviceIds: pending,
        devices: [
          for (final d in state.devices)
            if (d.id == device.id)
              d.copyWith(
                on: on ?? d.on,
                brightness: brightness ??
                    (on == true && d.isLight && d.brightness == 0
                        ? 80
                        : on == false && d.isLight
                            ? 0
                            : d.brightness),
                setpoint: setpoint ?? d.setpoint,
                mode: mode ?? DeviceMode.manual,
                lastUpdated: DateTime.now(),
              )
            else
              d,
        ],
        lastSync: DateTime.now(),
      ));
    } else {
      emit(state.copyWith(pendingDeviceIds: pending));
    }
    return confirmed;
  }

  /// Building-wide actions from the Devices screen.
  Future<void> buildingAction(String action) async {
    final targets = state.devices.where((d) => d.online).where((d) {
      return switch (action) {
        'lightsOff' => d.isLight && d.on,
        'acOffEmpty' => !d.isLight &&
            d.on &&
            !(state.roomByCode(d.roomCode)?.isOccupied ?? false),
        _ => true, // eco / auto touch everything online
      };
    }).toList();
    for (final d in targets) {
      await sendDeviceCommand(
        d,
        on: action == 'lightsOff' || action == 'acOffEmpty' ? false : null,
        brightness: action == 'eco' && d.isLight && d.on ? 50 : null,
        setpoint: action == 'eco' && !d.isLight && d.on ? 24 : null,
        mode: action == 'eco'
            ? DeviceMode.eco
            : action == 'auto'
                ? DeviceMode.auto
                : DeviceMode.manual,
      );
    }
  }

  // ------------------------------------------------------------
  // Alerts
  // ------------------------------------------------------------
  void _addAlert(AlertItem alert) {
    // Avoid spamming duplicates for the same room/title.
    final duplicate = state.alerts.any((a) =>
        !a.read && a.title == alert.title && a.roomCode == alert.roomCode);
    if (duplicate) return;
    emit(state.copyWith(alerts: [alert, ...state.alerts]));
  }

  void markAlertRead(String id) {
    emit(state.copyWith(alerts: [
      for (final a in state.alerts) a.id == id ? a.copyWith(read: true) : a,
    ]));
    if (_settings.mode == DataMode.api) {
      _api.markAlertRead(id).catchError((_) {});
    }
  }

  void markAllAlertsRead() {
    emit(state.copyWith(
        alerts: [for (final a in state.alerts) a.copyWith(read: true)]));
  }

  // ------------------------------------------------------------
  // Schedules: Hive-persisted CRUD, applied when their time hits
  // ------------------------------------------------------------
  Future<void> upsertSchedule(ScheduleItem item) async {
    final exists = state.schedules.any((s) => s.id == item.id);
    final items = exists
        ? [for (final s in state.schedules) s.id == item.id ? item : s]
        : [...state.schedules, item];
    emit(state.copyWith(schedules: items));
    await _storage.saveSchedules(items);
    if (_settings.mode == DataMode.api) {
      try {
        exists
            ? await _api.updateSchedule(item)
            : await _api.createSchedule(item);
      } catch (_) {/* local copy remains the source of truth */}
    }
  }

  Future<void> deleteSchedule(String id) async {
    final items = state.schedules.where((s) => s.id != id).toList();
    emit(state.copyWith(schedules: items));
    await _storage.saveSchedules(items);
    if (_settings.mode == DataMode.api) {
      try {
        await _api.deleteSchedule(id);
      } catch (_) {}
    }
  }

  void _applyDueSchedules() {
    final now = DateTime.now();
    final hhmm =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    for (final s in state.schedules) {
      final key = '${s.id}-${now.year}-${now.month}-${now.day}';
      if (!s.enabled || s.time != hhmm || _appliedSchedules.contains(key)) {
        continue;
      }
      _appliedSchedules.add(key);
      final action = s.action.toLowerCase();
      if (action.contains('lights off') || action.contains('ac off')) {
        buildingAction('lightsOff');
        buildingAction('acOffEmpty');
      } else if (action.contains('eco') || action.contains('dims')) {
        buildingAction('eco');
      } else {
        buildingAction('auto');
      }
      _addAlert(AlertItem(
        id: 'sched-$key',
        severity: AlertSeverity.info,
        title: 'Schedule applied: ${s.name}',
        detail: s.action,
        ts: now,
      ));
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _mqttSub?.cancel();
    _mqtt.dispose();
    return super.close();
  }
}
