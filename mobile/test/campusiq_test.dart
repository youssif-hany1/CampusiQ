import 'dart:io';

import 'package:campusiq_mobile/blocs/auth_cubit.dart';
import 'package:campusiq_mobile/data/seed.dart';
import 'package:campusiq_mobile/data/simulation.dart';
import 'package:campusiq_mobile/config.dart';
import 'package:campusiq_mobile/data/storage_service.dart';
import 'package:campusiq_mobile/models/app_settings.dart';
import 'package:campusiq_mobile/models/models.dart';
import 'package:hive/hive.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Seed building (design numbers)', () {
    final building = Seed.buildBuilding();

    test('48 rooms: 28 classrooms, 12 labs, 8 offices', () {
      expect(building.rooms.length, 48);
      expect(building.rooms.where((r) => r.type == 'Classroom').length, 28);
      expect(building.rooms.where((r) => r.type == 'Laboratory').length, 12);
      expect(building.rooms.where((r) => r.type == 'Office').length, 8);
    });

    test('32 occupied / 15 available / 1 offline', () {
      expect(building.rooms.where((r) => r.isOccupied).length, 32);
      expect(
          building.rooms.where((r) => r.status == RoomStatus.available).length,
          15);
      expect(building.rooms.where((r) => r.isOffline).length, 1);
    });

    test('144 sensors, 138 online / 6 offline', () {
      expect(building.sensors.length, 144);
      expect(building.sensors.where((s) => s.online).length, 138);
      expect(building.sensors.where((s) => !s.online).length, 6);
      for (final type in SensorType.values) {
        expect(building.sensors.where((s) => s.type == type).length, 48);
      }
    });

    test('96 devices, 94 online, 36 lights on, 28 AC on', () {
      expect(building.devices.length, 96);
      expect(building.devices.where((d) => d.online).length, 94);
      expect(building.devices.where((d) => d.isLight && d.on).length, 36);
      expect(building.devices.where((d) => !d.isLight && d.on).length, 28);
    });

    test('average temperature is about 23.2 °C', () {
      final temps = building.rooms
          .where((r) => r.temperature != null)
          .map((r) => r.temperature!)
          .toList();
      final avg = temps.reduce((a, b) => a + b) / temps.length;
      expect(avg, closeTo(23.2, 0.15));
    });

    test('energy matches the design', () {
      final e = Seed.buildEnergy();
      expect(e.todayKwh, 326.4);
      expect(e.liveDemandKw, 42.8);
      expect(e.breakdown.map((b) => b.pct).toList(), [58, 27, 15]);
    });
  });

  group('Simulation', () {
    test('tick keeps counts and never touches live/offline rooms', () {
      final building = Seed.buildBuilding();
      final rooms = [
        for (final r in building.rooms)
          r.code == 'C-101' ? r.copyWith(isLive: true) : r,
      ];
      final ticked = Simulation().tickRooms(rooms, building.devices);
      expect(ticked.length, 48);
      final live = ticked.firstWhere((r) => r.code == 'C-101');
      expect(live.temperature,
          rooms.firstWhere((r) => r.code == 'C-101').temperature);
      final offline = ticked.firstWhere((r) => r.isOffline);
      expect(offline.temperature, isNull);
    });
  });

  group('Validators', () {
    test('email validation', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('admin@banha.edu.eg'), isNull);
    });

    test('password validation', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });
  });

  group('JSON round-trip (API/MQTT shapes)', () {
    test('room, sensor, device, schedule survive toJson/fromJson', () {
      final building = Seed.buildBuilding();
      final room = Room.fromJson(building.rooms.first.toJson());
      expect(room.code, building.rooms.first.code);
      final sensor = Sensor.fromJson(building.sensors.first.toJson());
      expect(sensor.id, building.sensors.first.id);
      final device = Device.fromJson(building.devices.first.toJson());
      expect(device.id, building.devices.first.id);
      final schedule =
          ScheduleItem.fromJson(Seed.buildSchedules().first.toJson());
      expect(schedule.name, Seed.buildSchedules().first.name);
    });
  });

  group('App settings (side drawer)', () {
    test('defaults mirror the config file', () {
      const settings = AppSettings();
      expect(settings.mode, AppConfig.mode);
      expect(settings.refreshSeconds, 2);
      expect(settings.notifications, isTrue);
      expect(settings.brokerConfigured, isFalse);
    });

    test('JSON round-trip keeps every field', () {
      const original = AppSettings(
        mode: DataMode.live,
        brokerUrl: 'wss://cluster.example:8884/mqtt',
        brokerUsername: 'campus',
        brokerPassword: 'secret',
        apiBaseUrl: 'http://192.168.1.5:5000/api',
        refreshSeconds: 5,
        notifications: false,
        compactDensity: true,
        reduceMotion: true,
      );
      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.mode, DataMode.live);
      expect(restored.brokerUrl, original.brokerUrl);
      expect(restored.brokerUsername, original.brokerUsername);
      expect(restored.apiBaseUrl, original.apiBaseUrl);
      expect(restored.refreshSeconds, 5);
      expect(restored.notifications, isFalse);
      expect(restored.compactDensity, isTrue);
      expect(restored.brokerConfigured, isTrue);
    });

    test('invalid refresh interval falls back to 2s', () {
      final restored = AppSettings.fromJson({'refreshSeconds': 99});
      expect(restored.refreshSeconds, 2);
    });

    test('settings persist in Hive through StorageService', () async {
      final dir = await Directory.systemTemp.createTemp('campusiq_hive');
      Hive.init(dir.path);
      await Hive.openBox('session');
      await Hive.openBox('settings');
      await Hive.openBox('schedules');
      await Hive.openBox('cache');
      final storage = StorageService();
      await storage.saveSettings(const AppSettings(
        mode: DataMode.api,
        refreshSeconds: 1,
        compactDensity: true,
      ));
      final loaded = storage.loadSettings();
      expect(loaded.mode, DataMode.api);
      expect(loaded.refreshSeconds, 1);
      expect(loaded.compactDensity, isTrue);
      await Hive.close();
      await dir.delete(recursive: true);
    });
  });
}
