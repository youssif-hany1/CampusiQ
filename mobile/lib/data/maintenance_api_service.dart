import 'package:dio/dio.dart';

import '../features/maintenance/maintenance_report.dart';

/// Dio service for maintenance reports, same style as the
/// JSONPlaceholder example in the sections: one GET request,
/// then map the JSON list to model objects.
class MaintenanceApiService {
  MaintenanceApiService([Dio? dio]) : _dio = dio ?? Dio();

  final Dio _dio;

  Future<List<MaintenanceReport>> fetchReports() async {
    final response = await _dio.get(
      'https://jsonplaceholder.typicode.com/posts',
      queryParameters: {'_limit': 20},
    );
    final data = response.data as List;
    return data
        .map((json) =>
            MaintenanceReport.fromJson(Map<String, dynamic>.from(json as Map)))
        .toList();
  }
}
