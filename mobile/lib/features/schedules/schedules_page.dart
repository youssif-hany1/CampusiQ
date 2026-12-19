import 'package:flutter/material.dart';
import '../../l10n.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_cubit.dart';
import '../../blocs/building_cubit.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Schedules screen: full CRUD persisted in Hive (course
/// requirement), applied automatically when their time hits.
class SchedulesPage extends StatelessWidget {
  const SchedulesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Schedules'))),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.emerald,
        foregroundColor: Colors.white,
        onPressed: () => _edit(context, null),
        icon: Icon(Icons.add_rounded),
        label: Text(context.t('New schedule')),
      ),
      body: state.schedules.isEmpty
          ? const EmptyState(
              icon: Icons.schedule_rounded,
              message: 'No schedules yet. Tap “New schedule” to add one.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
              children: [
                for (final s in state.schedules)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: s.enabled
                                ? AppColors.mint
                                : const Color(0xFFE8EEF3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.schedule_rounded,
                              color: s.enabled
                                  ? AppColors.emeraldDark
                                  : AppColors.muted),
                        ),
                        title: Text(s.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${s.days} · ${s.time}\n${s.action}',
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: s.enabled,
                              activeThumbColor: AppColors.emerald,
                              onChanged: (v) => context
                                  .read<BuildingCubit>()
                                  .upsertSchedule(s.copyWith(enabled: v)),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (choice) {
                                if (choice == 'edit') _edit(context, s);
                                if (choice == 'delete') {
                                  _confirmDelete(context, s);
                                }
                              },
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                    value: 'edit',
                                    child: Text(context.t('Edit'))),
                                PopupMenuItem(
                                    value: 'delete',
                                    child: Text(context.t('Delete'))),
                              ],
                            ),
                          ],
                        ),
                        onTap: () => _edit(context, s),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, ScheduleItem s) async {
    final cubit = context.read<BuildingCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.t('Delete schedule?')),
        content: Text('“${s.name}” will be removed from this device.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.t('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.t('Delete'))),
        ],
      ),
    );
    if (ok == true) await cubit.deleteSchedule(s.id);
  }

  void _edit(BuildContext context, ScheduleItem? existing) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: context.read<BuildingCubit>(),
        child: _ScheduleForm(existing: existing),
      ),
    );
  }
}

class _ScheduleForm extends StatefulWidget {
  const _ScheduleForm({this.existing});
  final ScheduleItem? existing;

  @override
  State<_ScheduleForm> createState() => _ScheduleFormState();
}

class _ScheduleFormState extends State<_ScheduleForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late String _days = widget.existing?.days ?? 'Mon–Fri';
  late String _action = widget.existing?.action ?? 'Lights off · AC off';
  late TimeOfDay _time = _parseTime(widget.existing?.time ?? '18:00');
  late bool _enabled = widget.existing?.enabled ?? true;

  static TimeOfDay _parseTime(String hhmm) {
    final parts = hhmm.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.first) ?? 18,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cubit = context.read<BuildingCubit>();
    final hhmm =
        '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';
    await cubit.upsertSchedule(ScheduleItem(
      id: widget.existing?.id ?? 'sch-${DateTime.now().millisecondsSinceEpoch}',
      name: _name.text.trim(),
      days: _days,
      time: hhmm,
      action: _action,
      enabled: _enabled,
    ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null ? 'New schedule' : 'Edit schedule',
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _name,
              validator: (v) => Validators.required(v, 'Name'),
              decoration: InputDecoration(
                labelText: context.t('Name'),
                hintText: context.t('e.g. After-hours shutdown'),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _days,
              decoration: InputDecoration(labelText: context.t('Days')),
              items: [
                'Mon–Fri',
                'Every day',
                'Weekends',
                'Mon, Wed, Fri',
              ]
                  .map((d) =>
                      DropdownMenuItem(value: d, child: Text(context.t(d))))
                  .toList(),
              onChanged: (v) => setState(() => _days = v ?? _days),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _action,
              decoration: InputDecoration(labelText: context.t('Action')),
              items: [
                'Lights 75% · AC 22°C',
                'Lights off · AC off',
                'Lighting dims · unoccupied AC off',
                'Eco mode',
                'Auto mode',
              ]
                  .map((a) =>
                      DropdownMenuItem(value: a, child: Text(context.t(a))))
                  .toList(),
              onChanged: (v) => setState(() => _action = v ?? _action),
            ),
            SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading:
                  Icon(Icons.access_time_rounded, color: AppColors.emeraldDark),
              title: Text(context.t('Time')),
              trailing: Text(
                _time.format(context),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              onTap: () async {
                final picked =
                    await showTimePicker(context: context, initialTime: _time);
                if (picked != null) setState(() => _time = picked);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.t('Enabled')),
              value: _enabled,
              activeThumbColor: AppColors.emerald,
              onChanged: (v) => setState(() => _enabled = v),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _save,
              child: Text(
                  widget.existing == null ? 'Add schedule' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}
