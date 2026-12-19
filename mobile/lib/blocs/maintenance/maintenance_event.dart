import 'package:equatable/equatable.dart';

import '../../features/maintenance/maintenance_report.dart';

// Events
abstract class MaintenanceEvent extends Equatable {
  const MaintenanceEvent();

  @override
  List<Object?> get props => [];
}

/// Load reports from the API (Dio), then cache them in SQLite.
class FetchReportsEvent extends MaintenanceEvent {}

/// Save one report locally (Hive box + SQLite table).
class SaveReportEvent extends MaintenanceEvent {
  const SaveReportEvent(this.report);

  final MaintenanceReport report;

  @override
  List<Object?> get props => [report.id];
}

/// Remove one saved report from Hive and SQLite.
class DeleteSavedReportEvent extends MaintenanceEvent {
  const DeleteSavedReportEvent(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

/// Attach a photo (picked with image_picker) to one report.
/// Only the file path is stored, in SharedPreferences.
class AttachPhotoEvent extends MaintenanceEvent {
  const AttachPhotoEvent(this.id, this.path);

  final int id;
  final String path;

  @override
  List<Object?> get props => [id, path];
}
