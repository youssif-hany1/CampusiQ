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
    this.photoPaths = const {},
  });

  final List<MaintenanceReport> reports;

  /// Ids of the reports saved locally in Hive.
  final Set<int> savedIds;

  /// True when the API could not be reached and the list came
  /// from the SQLite cache instead.
  final bool fromCache;

  /// Report id -> attached photo file path (image_picker).
  final Map<int, String> photoPaths;

  MaintenanceLoadedState copyWith(
      {Set<int>? savedIds, Map<int, String>? photoPaths}) {
    return MaintenanceLoadedState(
      reports: reports,
      savedIds: savedIds ?? this.savedIds,
      fromCache: fromCache,
      photoPaths: photoPaths ?? this.photoPaths,
    );
  }

  @override
  List<Object?> get props => [reports, savedIds, fromCache, photoPaths];
}

class MaintenanceErrorState extends MaintenanceState {
  const MaintenanceErrorState(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
