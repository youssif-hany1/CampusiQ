import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/building_cubit.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/device_control_card.dart';
import '../schedules/schedules_page.dart';

/// Devices Control screen (design page 5): summary, building
/// actions, schedules entry, searchable device list with
/// toggles / brightness / setpoint (pending -> ack flow).
class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key, required this.onBell});
  final VoidCallback onBell;

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  String _query = '';
  String _filter = 'All';
  bool _busy = false;

  Future<void> _buildingAction(String action, String label) async {
    setState(() => _busy = true);
    await context.read<BuildingCubit>().buildingAction(action);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$label applied to the building'),
      backgroundColor: AppColors.emeraldDark,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    final devices = state.devices.where((d) {
      final matchesFilter = switch (_filter) {
        'Lighting' => d.isLight,
        'AC' => !d.isLight,
        'On' => d.on,
        'Off' => !d.on && d.online,
        'Offline' => !d.online,
        _ => true,
      };
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          d.id.toLowerCase().contains(q) ||
          d.roomCode.toLowerCase().contains(q) ||
          d.roomName.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return Column(
      children: [
        CampusHeader(
          title: 'Devices Control',
          subtitle: 'Comfort and control, room by room',
          onBell: widget.onBell,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => context.read<BuildingCubit>().refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'Devices online',
                        value: '${state.onlineDevices}/${state.devices.length}',
                        caption: 'Lighting + AC units',
                        icon: Icons.tune_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: 'Running now',
                        value: '${state.lightsOn + state.acOn}',
                        caption: '${state.lightsOn} lights · ${state.acOn} AC',
                        icon: Icons.power_settings_new_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const SectionTitle('Building actions'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _actionButton(Icons.lightbulb_outline_rounded,
                        'All lights off', 'lightsOff', 'All lights off'),
                    _actionButton(
                        Icons.ac_unit_rounded,
                        'AC off in empty rooms',
                        'acOffEmpty',
                        'Empty-room AC off'),
                    _actionButton(
                        Icons.eco_outlined, 'Eco mode', 'eco', 'Eco mode'),
                    _actionButton(Icons.auto_mode_rounded, 'Auto mode', 'auto',
                        'Auto mode'),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.mint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.schedule_rounded,
                          color: AppColors.emeraldDark),
                    ),
                    title: const Text('Schedules',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${state.schedules.where((s) => s.enabled).length} active · saved on this device'),
                    trailing: const Icon(Icons.chevron_right_rounded,
                        color: AppColors.muted),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SchedulesPage()),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SearchField(
                  hint: 'Search device ID or room',
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 14),
                FilterChips(
                  options: const [
                    'All',
                    'Lighting',
                    'AC',
                    'On',
                    'Off',
                    'Offline'
                  ],
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                const SizedBox(height: 16),
                if (devices.isEmpty)
                  const EmptyState(
                    icon: Icons.search_off_rounded,
                    message: 'No devices match your search.',
                  )
                else
                  for (final device in devices)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DeviceControlCard(device: device),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionButton(
      IconData icon, String label, String action, String doneLabel) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : () => _buildingAction(action, doneLabel),
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.emeraldDark,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
