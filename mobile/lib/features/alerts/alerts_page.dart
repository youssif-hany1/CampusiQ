import 'package:flutter/material.dart';
import '../../l10n.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/building_cubit.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../rooms/rooms_page.dart';

/// Alerts screen (bell): severity list, mark read / mark all,
/// tap to open the room. Works without FCM; push is a stub
/// (see services/notification_service.dart).
class AlertsPage extends StatelessWidget {
  const AlertsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('Alerts')),
        actions: [
          if (state.unreadAlerts > 0)
            TextButton(
              onPressed: () =>
                  context.read<BuildingCubit>().markAllAlertsRead(),
              child: Text(context.t('Mark all read'),
                  style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: state.alerts.isEmpty
          ? const EmptyState(
              icon: Icons.check_circle_outline_rounded,
              message: 'No alerts. The building is healthy.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                for (final alert in state.alerts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AlertCard(alert: alert),
                  ),
              ],
            ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alert});
  final AlertItem alert;

  @override
  Widget build(BuildContext context) {
    final (icon, color, bg, label) = switch (alert.severity) {
      AlertSeverity.critical => (
          Icons.warning_amber_rounded,
          AppColors.red,
          AppColors.redSoft,
          'Critical'
        ),
      AlertSeverity.warning => (
          Icons.thermostat_rounded,
          AppColors.amber,
          AppColors.amberSoft,
          'Warning'
        ),
      AlertSeverity.info => (
          Icons.info_outline_rounded,
          AppColors.emeraldDark,
          AppColors.mint,
          'Info'
        ),
    };
    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        leading: Container(
          width: 42,
          height: 42,
          decoration:
              BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(context.t(alert.title),
                  style: TextStyle(
                      fontWeight:
                          alert.read ? FontWeight.w500 : FontWeight.w700,
                      color: AppColors.ink)),
            ),
            if (!alert.read)
              Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                    color: AppColors.emerald, shape: BoxShape.circle),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '$label · ${_ago(alert.ts)}\n${alert.detail}',
            style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
          ),
        ),
        isThreeLine: true,
        onTap: () {
          context.read<BuildingCubit>().markAlertRead(alert.id);
          if (alert.roomCode != null) {
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => RoomDetailPage(roomCode: alert.roomCode!),
            ));
          }
        },
      ),
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    return '${d.inDays} d ago';
  }
}
