import 'dart:io';

import 'package:campusiq_mobile/blocs/maintenance/maintenance_bloc.dart';
import 'package:campusiq_mobile/blocs/maintenance/maintenance_event.dart';
import 'package:campusiq_mobile/blocs/maintenance/maintenance_state.dart';
import 'package:campusiq_mobile/data/maintenance_api_service.dart';
import 'package:campusiq_mobile/data/maintenance_db_helper.dart';
import 'package:campusiq_mobile/features/maintenance/maintenance_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:sqflite/sqflite.dart';

const sample = MaintenanceReport(
  id: 1,
  userId: 1,
  title: 'sunt aut facere',
  body: 'quia et suscipit',
);

class FakeApiService extends MaintenanceApiService {
  @override
  Future<List<MaintenanceReport>> fetchReports() async => [sample];
}

class FailingApiService extends MaintenanceApiService {
  @override
  Future<List<MaintenanceReport>> fetchReports() async =>
      throw Exception('offline');
}

/// In-memory stand-in for the SQLite helper (same methods).
class FakeDatabase implements MaintenanceDatabase {
  final Map<int, MaintenanceReport> rows = {};

  @override
  Future<Database> get database => throw UnimplementedError();

  @override
  Future<int> insertReport(MaintenanceReport report) async {
    rows[report.id] = report;
    return report.id;
  }

  @override
  Future<void> cacheReports(List<MaintenanceReport> reports) async {
    for (final report in reports) {
      rows[report.id] = report;
    }
  }

  @override
  Future<List<MaintenanceReport>> readAllReports() async =>
      rows.values.toList();

  @override
  Future<int> deleteReport(int id) async => rows.remove(id) == null ? 0 : 1;

  @override
  Future<void> close() async {}
}

void main() {
  group('MaintenanceReport model', () {
    test('fromJson reads a JSONPlaceholder post', () {
      final report = MaintenanceReport.fromJson(const {
        'userId': 1,
        'id': 1,
        'title': 'sunt aut facere',
        'body': 'quia et suscipit',
      });
      expect(report.id, 1);
      expect(report.title, 'sunt aut facere');
    });

    test('toMap/fromMap round-trip for SQLite', () {
      final restored = MaintenanceReport.fromMap(sample.toMap());
      expect(restored.id, sample.id);
      expect(restored.userId, sample.userId);
      expect(restored.title, sample.title);
      expect(restored.body, sample.body);
    });
  });

  group('Hive TypeAdapter', () {
    test('report object saves and loads through the adapter', () async {
      final dir = await Directory.systemTemp.createTemp('hive_test');
      Hive.init(dir.path);
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(MaintenanceReportAdapter());
      }
      final box = await Hive.openBox<MaintenanceReport>('savedReportsTest');
      await box.put(sample.id, sample);
      final loaded = box.get(1);
      expect(loaded?.title, sample.title);
      expect(loaded?.body, sample.body);
      await Hive.close();
      await dir.delete(recursive: true);
    });
  });

  group('MaintenanceBloc events and states', () {
    late Directory dir;
    late Box<MaintenanceReport> box;
    late FakeDatabase db;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('bloc_test');
      Hive.init(dir.path);
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(MaintenanceReportAdapter());
      }
      box = await Hive.openBox<MaintenanceReport>(
          'savedReports${DateTime.now().microsecondsSinceEpoch}');
      db = FakeDatabase();
    });

    tearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    test('FetchReportsEvent emits loading then loaded and caches',
        () async {
      final bloc = MaintenanceBloc(
        apiService: FakeApiService(),
        database: db,
        savedBox: box,
      );
      final states = <MaintenanceState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(FetchReportsEvent());
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(states.first, isA<MaintenanceLoadingState>());
      final loaded = states.last as MaintenanceLoadedState;
      expect(loaded.reports, hasLength(1));
      expect(loaded.fromCache, isFalse);
      expect(db.rows, contains(1)); // cached in SQLite
      await sub.cancel();
      await bloc.close();
    });

    test('offline fetch falls back to the SQLite cache', () async {
      db.rows[1] = sample;
      final bloc = MaintenanceBloc(
        apiService: FailingApiService(),
        database: db,
        savedBox: box,
      );
      bloc.add(FetchReportsEvent());
      final loaded = await bloc.stream
          .firstWhere((s) => s is MaintenanceLoadedState)
          as MaintenanceLoadedState;
      expect(loaded.fromCache, isTrue);
      expect(loaded.reports.single.id, 1);
      await bloc.close();
    });

    test('save and delete events update Hive and SQLite', () async {
      final bloc = MaintenanceBloc(
        apiService: FakeApiService(),
        database: db,
        savedBox: box,
      );
      bloc.add(FetchReportsEvent());
      await bloc.stream.firstWhere((s) => s is MaintenanceLoadedState);

      bloc.add(const SaveReportEvent(sample));
      final loaded = await bloc.stream
          .firstWhere((s) =>
              s is MaintenanceLoadedState && s.savedIds.contains(1))
          as MaintenanceLoadedState;
      expect(loaded.savedIds, contains(1));
      expect(box.get(1)?.title, sample.title);
      expect(db.rows, contains(1));

      bloc.add(const DeleteSavedReportEvent(1));
      await bloc.stream.firstWhere(
          (s) => s is MaintenanceLoadedState && s.savedIds.isEmpty);
      expect(box.get(1), isNull);
      expect(db.rows, isNot(contains(1)));
      await bloc.close();
    });
  });
}
