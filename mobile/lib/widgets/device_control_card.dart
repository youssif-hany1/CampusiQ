import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/building_cubit.dart';
import '../models/models.dart';
import '../theme.dart';
import 'common.dart';

/// One controllable device (lighting zone or AC unit) with the
/// pending -> ack -> confirmed flow. Used on Devices screen and
/// inside room details.
class DeviceControlCard extends StatefulWidget {
  const DeviceControlCard({super.key, required this.device, this.showRoom = true});
  final Device device;
  final bool showRoom;

  @override
  State<DeviceControlCard> createState() => _DeviceControlCardState();
}

class _DeviceControlCardState extends State<DeviceControlCard> {
  double? _brightnessDraft;

  Future<void> _send({
    bool? on,
    int? brightness,
    int? setpoint,
    DeviceMode? mode,
    required String what,
  }) async {
    final cubit = context.read<BuildingCubit>();
    final ok = await cubit.sendDeviceCommand(
      widget.device,
      on: on,
      brightness: brightness,
      setpoint: setpoint,
      mode: mode,
    );
    if (mounted) showCommandResult(context, ok, what);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.device;
    final pending = context.select<BuildingCubit, bool>(
        (c) => c.state.pendingDeviceIds.contains(d.id));
    final brightness = _brightnessDraft ?? d.brightness.toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: d.on ? AppColors.mint : const Color(0xFFE8EEF3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    d.isLight
                        ? Icons.lightbulb_outline_rounded
                        : Icons.ac_unit_rounded,
                    color: d.on ? AppColors.emeraldDark : AppColors.muted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.showRoom
                            ? '${d.roomName} · ${d.roomCode}'
                            : d.kindLabel,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 15),
                      ),
                      Text(
                        '${d.id} · ${d.kindLabel} · ${d.mode.name[0].toUpperCase()}${d.mode.name.substring(1)} mode',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                if (!d.online)
                  const StatusPill(
                      label: 'Offline',
                      color: AppColors.red,
                      background: AppColors.redSoft)
                else if (pending)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  )
                else
                  Switch(
                    value: d.on,
                    activeThumbColor: AppColors.emerald,
                    onChanged: (v) => _send(
                      on: v,
                      what: '${d.kindLabel} ${d.roomCode}',
                    ),
                  ),
              ],
            ),
            if (d.online && d.isLight) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.brightness_6_outlined,
                      size: 18, color: AppColors.muted),
                  Expanded(
                    child: Slider(
                      value: brightness.clamp(0, 100),
                      min: 0,
                      max: 100,
                      divisions: 20,
                      activeColor: AppColors.emerald,
                      label: '${brightness.round()}%',
                      onChanged: pending
                          ? null
                          : (v) => setState(() => _brightnessDraft = v),
                      onChangeEnd: pending
                          ? null
                          : (v) {
                              setState(() => _brightnessDraft = null);
                              _send(
                                on: v > 0,
                                brightness: v.round(),
                                what: 'Brightness ${d.roomCode}',
                              );
                            },
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text('${brightness.round()}%',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink)),
                  ),
                ],
              ),
            ],
            if (d.online && !d.isLight) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.thermostat_rounded,
                      size: 18, color: AppColors.muted),
                  const SizedBox(width: 8),
                  const Text('Setpoint',
                      style: TextStyle(color: AppColors.muted, fontSize: 13)),
                  const Spacer(),
                  IconButton.filledTonal(
                    onPressed: pending || d.setpoint <= 16
                        ? null
                        : () => _send(
                              setpoint: d.setpoint - 1,
                              what: 'AC setpoint ${d.roomCode}',
                            ),
                    icon: const Icon(Icons.remove_rounded, size: 18),
                  ),
                  SizedBox(
                    width: 58,
                    child: Text('${d.setpoint}°C',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                  ),
                  IconButton.filledTonal(
                    onPressed: pending || d.setpoint >= 30
                        ? null
                        : () => _send(
                              setpoint: d.setpoint + 1,
                              what: 'AC setpoint ${d.roomCode}',
                            ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
