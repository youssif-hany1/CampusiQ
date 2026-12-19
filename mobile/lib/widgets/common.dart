import 'package:flutter/material.dart';
import '../l10n.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/building_cubit.dart';
import '../blocs/settings_cubit.dart';
import '../config.dart';
import '../models/models.dart';
import '../theme.dart';

/// Navy header fixed above the swipeable pages in the app shell
/// (design: logo + bell, big title, subtitle, building selector
/// bar). It never slides with the page swipe; only the title and
/// subtitle text change in place (subtle fade) per tab.
class CampusHeader extends StatelessWidget {
  const CampusHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onBell,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onBell;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final unread =
        context.select<BuildingCubit, int>((c) => c.state.unreadAlerts);
    return Container(
      color: AppColors.navy,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  // Hamburger: opens the emerald settings drawer.
                  IconButton(
                    onPressed: () => Scaffold.of(context).openDrawer(),
                    tooltip: context.t('Menu'),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.navySoft,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.menu_rounded, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.emerald,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.apartment_rounded,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 10),
                  const Text('CampusIQ',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w600)),
                  const Spacer(),
                  if (trailing != null) trailing!,
                  if (onBell != null)
                    IconButton(
                      onPressed: onBell,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.navySoft,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: Badge(
                        isLabelVisible: unread > 0,
                        label: Text('$unread'),
                        backgroundColor: AppColors.emerald,
                        child: const Icon(Icons.notifications_none_rounded,
                            color: Colors.white),
                      ),
                    ),
                ],
              ),
            ),
            // Title + subtitle stay in place; text fades when the
            // tab changes instead of sliding with the page.
            AnimatedSwitcher(
              duration: context
                      .select<SettingsCubit, bool>((c) => c.state.reduceMotion)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previous, if (current != null) current],
              ),
              child: Column(
                key: ValueKey(title),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                    child: Text(context.t(title),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w700)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: Text(context.t(subtitle),
                        style: const TextStyle(
                            color: Color(0xFFB9CBD8), fontSize: 13.5)),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: () => showBuildingSheet(context),
              child: Container(
                width: double.infinity,
                color: AppColors.navySoft,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                child: const Row(
                  children: [
                    Icon(Icons.business_rounded,
                        color: Color(0xFF7FD6B4), size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${AppConfig.buildingName} · ${AppConfig.university}',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.keyboard_arrow_down_rounded,
                        color: Colors.white70),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mode / connection strip + optional warning banner.
class ConnectionStrip extends StatelessWidget {
  const ConnectionStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                        color: AppColors.emerald, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(context.t(state.connectionLabel),
                      style: const TextStyle(
                          color: AppColors.emeraldDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const Spacer(),
            Text('Updated ${_ago(state.lastSync)}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
        if (state.banner != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.amberSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF3D9A4)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppColors.amber, size: 19),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(state.banner!,
                        style: const TextStyle(
                            color: Color(0xFF7A5510), fontSize: 12.5))),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static String _ago(DateTime t) {
    final s = DateTime.now().difference(t).inSeconds;
    if (s < 5) return 'just now';
    if (s < 60) return '${s}s ago';
    return '${s ~/ 60}m ago';
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(context.t(label),
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 12.5)),
                ),
                Icon(icon, color: AppColors.emerald, size: 19),
              ],
            ),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    color: valueColor ?? AppColors.ink,
                    fontSize: 26,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(context.t(caption),
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(context.t(title),
              style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!,
                style: const TextStyle(color: AppColors.emerald)),
          ),
      ],
    );
  }
}

/// Small status pill (Occupied / Available / Offline / LIVE...).
class StatusPill extends StatelessWidget {
  const StatusPill(
      {super.key,
      required this.label,
      required this.color,
      required this.background});
  final String label;
  final Color color;
  final Color background;

  factory StatusPill.room(BuildContext context, RoomStatus status) =>
      switch (status) {
        RoomStatus.occupied => StatusPill(
            label: context.t('Occupied'),
            color: AppColors.emeraldDark,
            background: AppColors.mint),
        RoomStatus.available => StatusPill(
            label: context.t('Available'),
            color: AppColors.navySoft,
            background: Color(0xFFE8EEF3)),
        RoomStatus.offline => StatusPill(
            label: context.t('Offline'),
            color: AppColors.red,
            background: AppColors.redSoft),
      };

  static const live = StatusPill(
      label: '● LIVE', color: Colors.white, background: AppColors.emerald);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(999)),
      child: Text(context.t(label),
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.muted),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }
}

class FilterChips extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final option in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(context.t(option)),
                selected: option == selected,
                onSelected: (_) => onSelected(option),
                selectedColor: AppColors.navy,
                labelStyle: TextStyle(
                  color: option == selected ? Colors.white : AppColors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                backgroundColor: Colors.white,
                showCheckmark: false,
              ),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// Show a confirmation / error snackbar after a device command.
void showCommandResult(BuildContext context, bool ok, String what) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(ok
          ? '$what confirmed by device'
          : '$what not confirmed — device did not respond'),
      backgroundColor: ok ? AppColors.emeraldDark : AppColors.red,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// Building selector sheet (header bar + drawer entry).
/// One real building today; the rest are shown as coming soon
/// so the UI matches the 48-room campus story honestly.
void showBuildingSheet(BuildContext context) {
  const buildings = [
    (AppConfig.buildingName, '48 rooms · 144 sensors', true),
    ('Engineering Building', 'Coming soon', false),
    ('Science Building', 'Coming soon', false),
    ('Library & Administration', 'Coming soon', false),
  ];
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('Select building'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('${AppConfig.university} · Team ${AppConfig.teamName}',
              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 14),
          for (final (name, subtitle, selected) in buildings)
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: selected,
              leading: Icon(Icons.business_rounded,
                  color: selected ? AppColors.emeraldDark : AppColors.muted),
              title: Text(context.t(name),
                  style: TextStyle(
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500)),
              subtitle: Text(context.t(subtitle)),
              trailing: selected
                  ? StatusPill(
                      label: context.t('Selected'),
                      color: AppColors.emeraldDark,
                      background: AppColors.mint)
                  : null,
              onTap: selected ? () => Navigator.pop(sheetContext) : null,
            ),
        ],
      ),
    ),
  );
}

/// Live clock built with Stream.periodic + StreamBuilder
/// (Streams topic from the sections): rebuilds every minute.
class LiveClock extends StatelessWidget {
  const LiveClock({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DateTime>(
      stream:
          Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now()),
      initialData: DateTime.now(),
      builder: (context, snapshot) {
        final now = snapshot.data ?? DateTime.now();
        final hh = now.hour.toString().padLeft(2, '0');
        final mm = now.minute.toString().padLeft(2, '0');
        return Text('$hh:$mm',
            style:
                const TextStyle(color: AppColors.sidebarMuted, fontSize: 12));
      },
    );
  }
}
