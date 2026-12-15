import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_cubit.dart';
import '../../blocs/building_cubit.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Home screen (design page 2): greeting, 4 stat cards, energy
/// consumption chart with Today/Week/Month, quick links, recent
/// alerts, gateway status.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onNavigate, required this.onBell});

  /// Jump to a bottom-nav tab (1 Rooms, 2 Sensors, 3 Devices, 4 Energy).
  final ValueChanged<int> onNavigate;
  final VoidCallback onBell;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _range = 'Today';

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    final user = context.watch<AuthCubit>().state;
    final now = DateTime.now();
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final dateLabel =
        '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year} · Facilities overview';

    return Column(
      children: [
        CampusHeader(
          title: '$_greeting, ${user.name.split(' ').first}',
          subtitle: dateLabel,
          onBell: widget.onBell,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => context.read<BuildingCubit>().refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const ConnectionStrip(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'Total Rooms',
                        value: '${state.rooms.length}',
                        caption: 'Across 3 floors',
                        icon: Icons.meeting_room_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: 'Occupied Rooms',
                        value:
                            '${state.occupiedRooms}/${state.rooms.length}',
                        caption:
                            '${(state.occupiedRooms / state.rooms.length * 100).round()}% currently in use',
                        icon: Icons.people_outline_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'Average Temperature',
                        value:
                            '${state.averageTemperature.toStringAsFixed(1)}°C',
                        caption: 'Within comfort range',
                        icon: Icons.thermostat_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: 'Energy Demand',
                        value:
                            '${state.energy.liveDemandKw.toStringAsFixed(1)} kW',
                        caption: 'Live building load',
                        icon: Icons.bolt_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _energyCard(state),
                const SizedBox(height: 22),
                const SectionTitle('Your campus, in control'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _quickLink(
                      icon: Icons.meeting_room_outlined,
                      label: 'Rooms',
                      caption: '${state.rooms.length} rooms',
                      tab: 1,
                    ),
                    const SizedBox(width: 12),
                    _quickLink(
                      icon: Icons.sensors_rounded,
                      label: 'Sensors',
                      caption: '${state.onlineSensors} online',
                      tab: 2,
                    ),
                    const SizedBox(width: 12),
                    _quickLink(
                      icon: Icons.tune_rounded,
                      label: 'Devices',
                      caption: 'Manage',
                      tab: 3,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SectionTitle(
                  'Recent alerts',
                  actionLabel: state.unreadAlerts > 0
                      ? '${state.unreadAlerts} need attention'
                      : null,
                  onAction: widget.onBell,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      for (var i = 0;
                          i < state.alerts.take(3).length;
                          i++) ...[
                        if (i > 0) const Divider(height: 1, indent: 68),
                        _alertRow(state.alerts[i]),
                      ],
                      if (state.alerts.isEmpty)
                        const EmptyState(
                          icon: Icons.check_circle_outline_rounded,
                          message: 'No alerts. The building is healthy.',
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _gatewayCard(state),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _energyCard(BuildingState state) {
    final (value, caption) = switch (_range) {
      'Week' => (
          '${state.energy.weeklyTotal.toStringAsFixed(1)} kWh',
          'This week so far'
        ),
      'Month' => (
          '${state.energy.monthKwh.toStringAsFixed(1)} kWh',
          'This month so far'
        ),
      _ => (
          '${state.energy.todayKwh.toStringAsFixed(1)} kWh',
          'Today so far · demand in kW below'
        ),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'Energy consumption',
              actionLabel: 'Analytics ↗',
              onAction: () => widget.onNavigate(4),
            ),
            const SizedBox(height: 12),
            FilterChips(
              options: const ['Today', 'Week', 'Month'],
              selected: _range,
              onSelected: (v) => setState(() => _range = v),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(value,
                          style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 27,
                              fontWeight: FontWeight.w700)),
                      Text(caption,
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                StatusPill(
                  label:
                      '● ${state.energy.vsYesterdayPct.abs().toStringAsFixed(1)}% less',
                  color: AppColors.emeraldDark,
                  background: AppColors.mint,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_range == 'Today')
              AreaLineChart(values: state.energy.hourlyKw)
            else if (_range == 'Week')
              BarChart(points: state.energy.weekly)
            else
              BarChart(points: state.energy.monthly),
            const SizedBox(height: 8),
            const Row(
              children: [
                SizedBox(
                    width: 18,
                    child: Divider(color: AppColors.emerald, thickness: 2.4)),
                SizedBox(width: 8),
                Text('Load profile',
                    style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickLink({
    required IconData icon,
    required String label,
    required String caption,
    required int tab,
  }) {
    return Expanded(
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => widget.onNavigate(tab),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: AppColors.emeraldDark, size: 24),
                const SizedBox(height: 10),
                Text(label,
                    style: const TextStyle(
                        color: AppColors.ink, fontWeight: FontWeight.w700)),
                Text(caption,
                    style: const TextStyle(
                        color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _alertRow(AlertItem alert) {
    final (icon, color, bg) = switch (alert.severity) {
      AlertSeverity.critical => (
          Icons.sensors_off_rounded,
          AppColors.red,
          AppColors.redSoft
        ),
      AlertSeverity.warning => (
          Icons.thermostat_rounded,
          AppColors.amber,
          AppColors.amberSoft
        ),
      AlertSeverity.info => (
          Icons.info_outline_rounded,
          AppColors.emeraldDark,
          AppColors.mint
        ),
    };
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, color: color, size: 21),
      ),
      title: Text(alert.title,
          style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 14.5)),
      subtitle: Text(alert.detail,
          style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
      trailing: const Icon(Icons.chevron_right_rounded,
          color: AppColors.muted),
      onTap: widget.onBell,
    );
  }

  Widget _gatewayCard(BuildingState state) {
    final pct = state.sensors.isEmpty
        ? 0
        : state.onlineSensors / state.sensors.length * 100;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.router_rounded,
                      color: AppColors.emeraldDark),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Building gateway',
                          style: TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700)),
                      Text('Online · Last heartbeat just now',
                          style: TextStyle(
                              color: AppColors.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                const StatusPill(
                    label: '● Live',
                    color: AppColors.emeraldDark,
                    background: AppColors.mint),
              ],
            ),
            const Divider(height: 26),
            Row(
              children: [
                Text(
                    '${state.onlineSensors} / ${state.sensors.length} sensors connected',
                    style: const TextStyle(
                        color: AppColors.muted, fontSize: 12.5)),
                const Spacer(),
                Text('${pct.toStringAsFixed(1)}% uptime',
                    style: const TextStyle(
                        color: AppColors.emeraldDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
