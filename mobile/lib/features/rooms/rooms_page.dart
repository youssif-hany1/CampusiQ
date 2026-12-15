import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/building_cubit.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/device_control_card.dart';

/// Rooms screen (design page 3): summary counts, search, status
/// filters, room cards grouped by floor. Tap a room for details.
class RoomsPage extends StatefulWidget {
  const RoomsPage({super.key, required this.onBell});
  final VoidCallback onBell;

  @override
  State<RoomsPage> createState() => _RoomsPageState();
}

class _RoomsPageState extends State<RoomsPage> {
  String _query = '';
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    final rooms = state.rooms.where((r) {
      final matchesFilter = switch (_filter) {
        'Occupied' => r.isOccupied,
        'Available' => r.status == RoomStatus.available,
        'Offline' => r.isOffline,
        'Classrooms' => r.type == 'Classroom',
        'Labs' => r.type == 'Laboratory',
        'Offices' => r.type == 'Office',
        _ => true,
      };
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          r.code.toLowerCase().contains(q) ||
          r.name.toLowerCase().contains(q) ||
          r.type.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return Column(
      children: [
        CampusHeader(
          title: 'Rooms',
          subtitle:
              '${state.rooms.length} rooms · ${state.occupiedRooms} occupied now',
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
                    _miniStat('Total', '${state.rooms.length}', AppColors.ink),
                    const SizedBox(width: 12),
                    _miniStat('Occupied', '${state.occupiedRooms}',
                        AppColors.emeraldDark),
                    const SizedBox(width: 12),
                    _miniStat('Available', '${state.availableRooms}',
                        AppColors.navySoft),
                    const SizedBox(width: 12),
                    _miniStat(
                        'Offline', '${state.offlineRooms}', AppColors.red),
                  ],
                ),
                const SizedBox(height: 16),
                SearchField(
                  hint: 'Search room code or name',
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 14),
                FilterChips(
                  options: const [
                    'All',
                    'Occupied',
                    'Available',
                    'Offline',
                    'Classrooms',
                    'Labs',
                    'Offices',
                  ],
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                const SizedBox(height: 8),
                if (rooms.isEmpty)
                  const EmptyState(
                    icon: Icons.search_off_rounded,
                    message: 'No rooms match your search.',
                  )
                else
                  for (final floor in [1, 2, 3])
                    if (rooms.any((r) => r.floor == floor)) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 16, 0, 10),
                        child: Text('Floor $floor',
                            style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ),
                      for (final room in rooms.where((r) => r.floor == floor))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _RoomCard(room: room),
                        ),
                    ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Text(label,
                  style:
                      const TextStyle(color: AppColors.muted, fontSize: 11.5)),
              const SizedBox(height: 4),
              Text(value,
                  style: TextStyle(
                      color: color, fontSize: 21, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.room});
  final Room room;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RoomDetailPage(roomCode: room.code),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('${room.name} · ${room.code}',
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700)),
                  ),
                  if (room.isLive) ...[
                    StatusPill.live,
                    const SizedBox(width: 6),
                  ],
                  StatusPill.room(room.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                  '${room.type} · Floor ${room.floor} · Capacity ${room.capacity}',
                  style:
                      const TextStyle(color: AppColors.muted, fontSize: 12.5)),
              const SizedBox(height: 12),
              if (room.isOffline)
                const Row(
                  children: [
                    Icon(Icons.sensors_off_rounded,
                        size: 17, color: AppColors.red),
                    SizedBox(width: 6),
                    Text('No signal from this room',
                        style: TextStyle(color: AppColors.red, fontSize: 13)),
                  ],
                )
              else
                Row(
                  children: [
                    _metric(
                        Icons.thermostat_rounded,
                        room.temperature == null
                            ? '--'
                            : '${room.temperature!.toStringAsFixed(1)}°C'),
                    _metric(Icons.people_outline_rounded,
                        '${room.occupancy}/${room.capacity}'),
                    _metric(Icons.water_drop_outlined,
                        room.humidity == null ? '--' : '${room.humidity}%'),
                    _metric(Icons.bolt_rounded, '${room.powerW} W'),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metric(IconData icon, String value) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.emeraldDark),
          const SizedBox(width: 5),
          Flexible(
            child: Text(value,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// Room details: live readings, its 3 sensors, and device controls.
class RoomDetailPage extends StatelessWidget {
  const RoomDetailPage({super.key, required this.roomCode});
  final String roomCode;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    final room = state.roomByCode(roomCode);
    if (room == null) {
      return const Scaffold(
        body: EmptyState(
            icon: Icons.meeting_room_outlined, message: 'Room not found.'),
      );
    }
    final sensors = state.sensorsOf(room.id);
    final devices = state.devicesOf(room.id);

    return Scaffold(
      appBar: AppBar(
        title: Text('${room.name} · ${room.code}'),
        actions: [
          if (room.isLive)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(child: StatusPill.live),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            children: [
              StatusPill.room(room.status),
              const SizedBox(width: 8),
              Text('${room.type} · Floor ${room.floor}',
                  style: const TextStyle(color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Temperature',
                  value: room.temperature == null
                      ? '--'
                      : '${room.temperature!.toStringAsFixed(1)}°C',
                  caption: room.isOffline ? 'Offline' : 'Comfort range 21–24°C',
                  icon: Icons.thermostat_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: 'Occupancy',
                  value: '${room.occupancy}/${room.capacity}',
                  caption: room.motion ? 'Motion detected' : 'No motion',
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
                  label: 'Humidity',
                  value: room.humidity == null ? '--' : '${room.humidity}%',
                  caption: 'Relative humidity',
                  icon: Icons.water_drop_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: 'Power',
                  value: '${room.powerW} W',
                  caption: 'Current draw',
                  icon: Icons.bolt_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const SectionTitle('Sensors in this room'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < sensors.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 68),
                  ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: sensors[i].online
                            ? AppColors.mint
                            : AppColors.redSoft,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        switch (sensors[i].type) {
                          SensorType.temperature => Icons.thermostat_rounded,
                          SensorType.motion => Icons.directions_walk_rounded,
                          SensorType.occupancy => Icons.people_outline_rounded,
                        },
                        color: sensors[i].online
                            ? AppColors.emeraldDark
                            : AppColors.red,
                        size: 21,
                      ),
                    ),
                    title: Text('${sensors[i].id} · ${sensors[i].typeLabel}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(sensors[i].online
                        ? 'Online · Battery ${sensors[i].battery ?? '--'}%'
                        : 'Offline'),
                    trailing: Icon(
                      sensors[i].online
                          ? Icons.check_circle_rounded
                          : Icons.error_rounded,
                      color:
                          sensors[i].online ? AppColors.emerald : AppColors.red,
                      size: 20,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('Device control'),
          const SizedBox(height: 12),
          for (final device in devices)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DeviceControlCard(device: device, showRoom: false),
            ),
        ],
      ),
    );
  }
}
