import 'package:hive/hive.dart';

part 'maintenance_report.g.dart';

/// One maintenance report. The data comes from the JSONPlaceholder
/// posts API (same example as the Flutter sections), and the same
/// model is saved locally in SQLite and in Hive.
@HiveType(typeId: 1)
class MaintenanceReport implements Comparable<MaintenanceReport> {
  @HiveField(0)
  final int id;

  @HiveField(1)
  final int userId;

  @HiveField(2)
  final String title;

  @HiveField(3)
  final String body;

  const MaintenanceReport({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
  });

  // Convert JSON (from Dio) to a MaintenanceReport object.
  factory MaintenanceReport.fromJson(Map<String, dynamic> json) {
    return MaintenanceReport(
      id: json['id'] as int,
      userId: json['userId'] as int,
      title: json['title'] as String,
      body: json['body'] as String,
    );
  }

  // Convert a MaintenanceReport object to a Map (for SQLite).
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'body': body,
    };
  }

  // implements Comparable: reports can be sorted by id.
  @override
  int compareTo(MaintenanceReport other) => id.compareTo(other.id);

  // Convert a Map (from SQLite) to a MaintenanceReport object.
  factory MaintenanceReport.fromMap(Map<String, dynamic> map) {
    return MaintenanceReport(
      id: map['id'] as int,
      userId: map['userId'] as int,
      title: map['title'] as String,
      body: map['body'] as String,
    );
  }
}

/// Small mixin (sections topic): shared label formatting.
mixin ReportLabel {
  String reportLabel(int id) => 'Report #$id';
}
