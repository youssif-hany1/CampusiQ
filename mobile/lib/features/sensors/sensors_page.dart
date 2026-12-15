import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/building_cubit.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../rooms/rooms_page.dart';

/// Sensors screen (design page 4): 144 total / 138 online /
/// 6 offline, search, type + status filters, sensor list.
class SensorsPage extends StatefulWidget {
  const SensorsPage({super.key, required this.onBell});
  final VoidCallback onBell;

  @override
  State<SensorsPage> createState() => _SensorsPageState();
}

class _SensorsPageState extends State<SensorsPage> {
  String _query = '';
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    final sensors = state.sensors.where((s) {
      final matchesFilter = switch (_filter) {
        'Online' => s.online,
        'Offline' => !s.online,
        'Temperature' => s.type == SensorType.temperature,
        'Motion' => s.type == SensorType.motion,
        'Occupancy' => s.type == SensorType.occupancy,
        _ => true,
      };
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          s.id.toLowerCase().contains(q) ||
          s.roomCode.toLowerCase().contains(q) ||
          s.roomName.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return Column(
      children: [
        CampusHeader(
          title: 'Sensors',
          subtitle: '${state.sensors.length} sensors · One connected campus',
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
                    _miniStat(
                        'Total', '${state.sensors.length}', AppColors.ink),
                    const SizedBox(width: 12),
                    _miniStat('Online', '${state.onlineSensors}',
                        AppColors.emeraldDark),
                    const SizedBox(width: 12),
                    _miniStat(
                        'Offline', '${state.offlineSensors}', AppColors.red),
                  ],
                ),
                const SizedBox(height: 16),
                SearchField(
                  hint: 'Search sensor ID or room',
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 14),
                FilterChips(
                  options: const [
                    'All',
                    'Online',
                    'Offline',
                    'Temperature',
                    'Motion',
                    'Occupancy',
                  ],
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                const SizedBox(height: 16),
                if (sensors.isEmpty)
                  const EmptyState(
                    icon: Icons.sensors_off_rounded,
                    message: 'No sensors match your search.',
                  )
                else
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < sensors.length; i++) ...[
                          if (i > 0) const Divider(height: 1, indent: 68),
                          _sensorTile(context, sensors[i], state),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sensorTile(BuildContext context, Sensor sensor, BuildingState state) {
    final room = state.roomByCode(sensor.roomCode);
    final reading = switch (sensor.type) {
      SensorType.temperature => room?.temperature == null
          ? '--'
          : '${room!.temperature!.toStringAsFixed(1)}°C',
      SensorType.motion => (room?.motion ?? false) ? 'Motion' : 'Still',
      SensorType.occupancy => '${room?.occupancy ?? 0} people',
    };
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: sensor.online ? AppColors.mint : AppColors.redSoft,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(
          switch (sensor.type) {
            SensorType.temperature => Icons.thermostat_rounded,
            SensorType.motion => Icons.directions_walk_rounded,
            SensorType.occupancy => Icons.people_outline_rounded,
          },
          color: sensor.online ? AppColors.emeraldDark : AppColors.red,
          size: 21,
        ),
      ),
      title: Text('${sensor.id} · ${sensor.typeLabel}',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
      subtitle: Text(
        sensor.online
            ? '${sensor.roomName} · ${sensor.roomCode} · Battery ${sensor.battery ?? '--'}%'
            : '${sensor.roomName} · ${sensor.roomCode} · Offline',
        style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
      ),
      trailing: Text(
        sensor.online ? reading : '—',
        style: TextStyle(
          color: sensor.online ? AppColors.ink : AppColors.red,
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
        ),
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RoomDetailPage(roomCode: sensor.roomCode),
        ),
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Text(label,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 4),
              Text(value,
                  style: TextStyle(
                      color: color, fontSize: 24, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
