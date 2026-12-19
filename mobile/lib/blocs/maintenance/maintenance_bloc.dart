import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';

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
      emit(MaintenanceLoadedState(reports: reports, savedIds: _savedIds));
    } catch (_) {
      // No internet: show the last reports cached in SQLite.
      final cached = await _database.readAllReports();
      if (cached.isNotEmpty) {
        emit(MaintenanceLoadedState(
          reports: cached,
          savedIds: _savedIds,
          fromCache: true,
        ));
      } else {
        emit(const MaintenanceErrorState(
          'Could not load reports. Check your connection and try again.',
        ));
      }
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
