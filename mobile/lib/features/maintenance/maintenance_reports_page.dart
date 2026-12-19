import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/maintenance/maintenance_bloc.dart';
import '../../blocs/maintenance/maintenance_event.dart';
import '../../blocs/maintenance/maintenance_state.dart';
import '../../l10n.dart';
import '../../theme.dart';
import 'maintenance_report.dart';

/// Maintenance Reports screen. The list is fetched with Dio from
/// JSONPlaceholder (the API example from the sections) and cached
/// in SQLite; the bookmark button saves a report locally in Hive
/// and SQLite. State is handled with Bloc events and states.
class MaintenanceReportsPage extends StatelessWidget {
  const MaintenanceReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MaintenanceBloc()..add(FetchReportsEvent()),
      child: const _MaintenanceReportsView(),
    );
  }
}

class _MaintenanceReportsView extends StatelessWidget {
  const _MaintenanceReportsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('Maintenance Reports')),
        actions: [
          IconButton(
            tooltip: context.t('Refresh'),
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                context.read<MaintenanceBloc>().add(FetchReportsEvent()),
          ),
        ],
      ),
      body: BlocBuilder<MaintenanceBloc, MaintenanceState>(
        builder: (context, state) {
          if (state is MaintenanceLoadingState ||
              state is MaintenanceInitialState) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is MaintenanceErrorState) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded,
                        size: 44, color: AppColors.muted),
                    const SizedBox(height: 12),
                    Text(context.t(state.message),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context
                          .read<MaintenanceBloc>()
                          .add(FetchReportsEvent()),
                      child: Text(context.t('Try again')),
                    ),
                  ],
                ),
              ),
            );
          }
          final loaded = state as MaintenanceLoadedState;
          return Column(
            children: [
              if (loaded.fromCache)
                Container(
                  width: double.infinity,
                  color: AppColors.amberSoft,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    context.t(
                        'Offline: showing reports cached in SQLite.'),
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.ink),
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  itemCount: loaded.reports.length,
                  itemBuilder: (context, index) {
                    final report = loaded.reports[index];
                    final saved = loaded.savedIds.contains(report.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ReportCard(report: report, saved: saved),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.saved});

  final MaintenanceReport report;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.build_rounded,
                  color: AppColors.emeraldDark, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    report.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.muted, height: 1.35),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${context.t('Report')} #${report.id}'
                    '${saved ? ' · ${context.t('Saved locally')}' : ''}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.emeraldDark,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: saved
                  ? context.t('Delete saved report')
                  : context.t('Save report'),
              icon: Icon(
                saved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: saved ? AppColors.emerald : AppColors.muted,
              ),
              onPressed: () {
                final bloc = context.read<MaintenanceBloc>();
                if (saved) {
                  bloc.add(DeleteSavedReportEvent(report.id));
                } else {
                  bloc.add(SaveReportEvent(report));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
