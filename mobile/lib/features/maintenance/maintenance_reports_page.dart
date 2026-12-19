import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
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

class _MaintenanceReportsView extends StatefulWidget {
  const _MaintenanceReportsView();

  @override
  State<_MaintenanceReportsView> createState() =>
      _MaintenanceReportsViewState();
}

class _MaintenanceReportsViewState extends State<_MaintenanceReportsView> {
  // Radio choice: show all reports, or only the saved ones.
  String _filter = 'all';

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
                    Text(context.t(state.message), textAlign: TextAlign.center),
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
          final reports = _filter == 'saved'
              ? loaded.reports
                  .where((r) => loaded.savedIds.contains(r.id))
                  .toList()
              : loaded.reports;
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<String>(
                      title: Text(context.t('All reports')),
                      value: 'all',
                      groupValue: _filter,
                      dense: true,
                      onChanged: (v) => setState(() => _filter = v!),
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<String>(
                      title: Text(context.t('Saved only')),
                      value: 'saved',
                      groupValue: _filter,
                      dense: true,
                      onChanged: (v) => setState(() => _filter = v!),
                    ),
                  ),
                ],
              ),
              if (loaded.fromCache)
                Container(
                  width: double.infinity,
                  color: AppColors.amberSoft,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    context.t('Offline: showing reports cached in SQLite.'),
                    style:
                        const TextStyle(fontSize: 12.5, color: AppColors.ink),
                  ),
                ),
              Expanded(
                // ListView.separated: a divider between reports.
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: reports.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    final saved = loaded.savedIds.contains(report.id);
                    return _ReportCard(
                      report: report,
                      saved: saved,
                      photoPath: loaded.photoPaths[report.id],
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

class _ReportCard extends StatelessWidget with ReportLabel {
  const _ReportCard(
      {required this.report, required this.saved, this.photoPath});

  final MaintenanceReport report;
  final bool saved;
  final String? photoPath;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // AnimatedContainer: colour animates when saved.
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: saved ? AppColors.emerald : AppColors.mint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.build_rounded,
                  color: saved ? Colors.white : AppColors.emeraldDark,
                  size: 21),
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
                  if (photoPath != null && File(photoPath!).existsSync()) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(File(photoPath!),
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover),
                    ),
                  ],
                  const SizedBox(height: 7),
                  Text(
                    reportLabel(report.id) +
                        (saved ? ' · ${context.t('Saved locally')}' : ''),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.emeraldDark,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  tooltip: context.t('Attach photo'),
                  icon: const Icon(Icons.add_a_photo_outlined,
                      color: AppColors.muted),
                  onPressed: () => _attachPhoto(context),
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
          ],
        ),
      ),
    );
  }

  /// image_picker: choose a photo from the gallery, copy it into
  /// the app documents folder (path_provider) and store its path.
  /// Cancelling or an error just shows a message, nothing breaks.
  Future<void> _attachPhoto(BuildContext context) async {
    final bloc = context.read<MaintenanceBloc>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return; // user cancelled
      final docs = await getApplicationDocumentsDirectory();
      final folder = Directory(p.join(docs.path, 'report_photos'));
      await folder.create(recursive: true);
      final target =
          p.join(folder.path, 'report_${report.id}${p.extension(picked.path)}');
      await File(picked.path).copy(target);
      bloc.add(AttachPhotoEvent(report.id, target));
    } catch (_) {
      messenger.showSnackBar(SnackBar(
        content: Text(context.t('Could not attach the photo.')),
      ));
    }
  }
}
