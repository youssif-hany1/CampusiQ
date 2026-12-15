import 'package:dio/dio.dart';

import '../config.dart';
import '../models/models.dart';

/// REST client for api mode (Flutter course requirement: Dio).
/// Implements docs/API-CONTRACT.md from the web project:
/// JWT bearer auth via interceptor, same JSON shapes as demo/live.
/// The backend does not exist yet — every call fails gracefully
/// and the UI shows an "unreachable" banner instead of crashing.
class ApiService {
  ApiService({String? Function()? tokenProvider})
      : _dio = Dio(BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 8),
          headers: {'Content-Type': 'application/json'},
        )) {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = tokenProvider?.call();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
  }

  final Dio _dio;

  /// Point the client at a new backend (Settings drawer, api mode).
  void setBaseUrl(String baseUrl) {
    if (baseUrl.trim().isNotEmpty) _dio.options.baseUrl = baseUrl.trim();
  }

  /// POST /auth/login -> { token, user: { name, role } }
  Future<({String token, String name, String role})> login(
      String email, String password) async {
    final res = await _dio
        .post('/auth/login', data: {'email': email, 'password': password});
    final data = Map<String, dynamic>.from(res.data as Map);
    final user = Map<String, dynamic>.from(data['user'] as Map? ?? {});
    return (
      token: data['token']?.toString() ?? '',
      name: user['name']?.toString() ?? 'Administrator',
      role: user['role']?.toString() ?? 'System Administrator',
    );
  }

  Future<List<Room>> fetchRooms() async {
    final res = await _dio.get('/rooms');
    return _list(res.data).map(Room.fromJson).toList();
  }

  Future<List<Sensor>> fetchSensors() async {
    final res = await _dio.get('/sensors');
    return _list(res.data).map(Sensor.fromJson).toList();
  }

  Future<List<Device>> fetchDevices() async {
    final res = await _dio.get('/devices');
    return _list(res.data).map(Device.fromJson).toList();
  }

  Future<EnergyData> fetchEnergy() async {
    final res = await _dio.get('/energy/summary');
    return EnergyData.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  Future<List<AlertItem>> fetchAlerts() async {
    final res = await _dio.get('/alerts');
    return _list(res.data).map(AlertItem.fromJson).toList();
  }

  Future<void> markAlertRead(String id) => _dio.post('/alerts/$id/read');

  Future<List<ScheduleItem>> fetchSchedules() async {
    final res = await _dio.get('/schedules');
    return _list(res.data).map(ScheduleItem.fromJson).toList();
  }

  Future<ScheduleItem> createSchedule(ScheduleItem s) async {
    final res = await _dio.post('/schedules', data: s.toJson());
    return ScheduleItem.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  Future<ScheduleItem> updateSchedule(ScheduleItem s) async {
    final res = await _dio.put('/schedules/${s.id}', data: s.toJson());
    return ScheduleItem.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  Future<void> deleteSchedule(String id) => _dio.delete('/schedules/$id');

  /// POST /rooms/{roomId}/commands — backend publishes to MQTT,
  /// waits for the ESP32 ack, returns { cmdId, ok, state }.
  Future<bool> sendCommand(String roomId, Map<String, dynamic> command) async {
    final res = await _dio.post('/rooms/$roomId/commands', data: command);
    final data = Map<String, dynamic>.from(res.data as Map);
    return data['ok'] == true;
  }

  List<Map<String, dynamic>> _list(Object? data) =>
      ((data as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
}
