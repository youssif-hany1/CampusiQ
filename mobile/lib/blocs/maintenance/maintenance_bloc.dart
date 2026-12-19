import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:convert';

import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/maintenance_api_service.dart';
import '../../data/maintenance_db_helper.dart';
import '../../features/maintenance/maintenance_report.dart';
import 'maintenance_event.dart';
import 'maintenance_state.dart';

/// Bloc with events and states (like the sections examples):
/// the screen adds events, the bloc answers with states.
///
/// - FetchReportsEvent: Dio GET from JSONPlaceholder, cache in
///   SQLite, fall back to the SQLite cache when offline.
/// - SaveReportEvent: save the report object in the Hive
///   'savedReports' box (TypeAdapter) and in SQLite.
/// - DeleteSavedReportEvent: delete it from both.
class MaintenanceBloc extends Bloc<MaintenanceEvent, MaintenanceState> {
  MaintenanceBloc({
    MaintenanceApiService? apiService,
    MaintenanceDatabase? database,
    Box<MaintenanceReport>? savedBox,
  })  : _apiService = apiService ?? MaintenanceApiService(),
        _database = database ?? MaintenanceDatabase.instance,
        _savedBox = savedBox ?? Hive.box<MaintenanceReport>('savedReports'),
        super(MaintenanceInitialState()) {
    // add all events and fire the appropriate state
    on<FetchReportsEvent>(_onFetchReports);
    on<SaveReportEvent>(_onSaveReport);
    on<DeleteSavedReportEvent>(_onDeleteSavedReport);
    on<AttachPhotoEvent>(_onAttachPhoto);
  }

  final MaintenanceApiService _apiService;
  final MaintenanceDatabase _database;
  final Box<MaintenanceReport> _savedBox;

  Set<int> get _savedIds => _savedBox.keys.cast<int>().toSet();

  Future<void> _onFetchReports(
    FetchReportsEvent event,
    Emitter<MaintenanceState> emit,
  ) async {
    emit(MaintenanceLoadingState());
    try {
      final reports = await _apiService.fetchReports();
      await _database.cacheReports(reports);
      emit(MaintenanceLoadedState(
          reports: reports,
          savedIds: _savedIds,
          photoPaths: await _readPhotoPaths()));
    } catch (_) {
      // No internet: show the last reports cached in SQLite.
      final cached = await _database.readAllReports();
      if (cached.isNotEmpty) {
        emit(MaintenanceLoadedState(
          reports: cached,
          savedIds: _savedIds,
          fromCache: true,
          photoPaths: await _readPhotoPaths(),
        ));
      } else {
        emit(const MaintenanceErrorState(
          'Could not load reports. Check your connection and try again.',
        ));
      }
    }
  }

  // Photo paths are tiny key-value data: SharedPreferences.
  Future<Map<int, String>> _readPhotoPaths() async {
    try {
      return await _readPhotoPathsOrThrow();
    } catch (_) {
      return {};
    }
  }

  Future<Map<int, String>> _readPhotoPathsOrThrow() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('report_photos');
    if (raw == null) return {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return map.map((k, v) => MapEntry(int.parse(k), v as String));
  }

  Future<void> _onAttachPhoto(
    AttachPhotoEvent event,
    Emitter<MaintenanceState> emit,
  ) async {
    final paths = await _readPhotoPaths();
    paths[event.id] = event.path;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'report_photos',
      jsonEncode(paths.map((k, v) => MapEntry('$k', v))),
    );
    final current = state;
    if (current is MaintenanceLoadedState) {
      emit(current.copyWith(photoPaths: paths));
    }
  }

  Future<void> _onSaveReport(
    SaveReportEvent event,
    Emitter<MaintenanceState> emit,
  ) async {
    await _savedBox.put(event.report.id, event.report);
    await _database.insertReport(event.report);
    final current = state;
    if (current is MaintenanceLoadedState) {
      emit(current.copyWith(savedIds: _savedIds));
    }
  }

  Future<void> _onDeleteSavedReport(
    DeleteSavedReportEvent event,
    Emitter<MaintenanceState> emit,
  ) async {
    await _savedBox.delete(event.id);
    await _database.deleteReport(event.id);
    final current = state;
    if (current is MaintenanceLoadedState) {
      emit(current.copyWith(savedIds: _savedIds));
    }
  }
}
