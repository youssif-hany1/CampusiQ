import 'package:equatable/equatable.dart';

import '../../features/maintenance/maintenance_report.dart';

// States
abstract class MaintenanceState extends Equatable {
  const MaintenanceState();

  @override
  List<Object?> get props => [];
}

class MaintenanceInitialState extends MaintenanceState {}

class MaintenanceLoadingState extends MaintenanceState {}

class MaintenanceLoadedState extends MaintenanceState {
  const MaintenanceLoadedState({
    required this.reports,
    required this.savedIds,
    this.fromCache = false,
  });

  final List<MaintenanceReport> reports;

  /// Ids of the reports saved locally in Hive.
  final Set<int> savedIds;

  /// True when the API could not be reached and the list came
  /// from the SQLite cache instead.
  final bool fromCache;

  MaintenanceLoadedState copyWith({Set<int>? savedIds}) {
    return MaintenanceLoadedState(
      reports: reports,
      savedIds: savedIds ?? this.savedIds,
      fromCache: fromCache,
    );
  }

  @override
  List<Object?> get props => [reports, savedIds, fromCache];
}

class MaintenanceErrorState extends MaintenanceState {
  const MaintenanceErrorState(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
