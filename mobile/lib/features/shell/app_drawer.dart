import 'package:flutter/material.dart';
import '../../l10n.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_cubit.dart';
import '../../blocs/building_cubit.dart';
import '../../blocs/settings_cubit.dart';
import '../../config.dart';
import '../../models/app_settings.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../alerts/alerts_page.dart';
import '../maintenance/maintenance_reports_page.dart';
import '../schedules/schedules_page.dart';

/// Emerald side drawer, matched to the web sidebar. Opened by the
/// hamburger button in [CampusHeader]; slides in with the Material
/// drawer animation (instant when Reduce motion is on, via
/// MediaQuery.disableAnimations in the app root).
///
/// Contains navigation, app settings (persisted in Hive through
/// [SettingsCubit] and applied at runtime), and useful entries:
/// building, alerts, schedules, help, about, sign out.
class AppDrawer extends StatefulWidget {
  const AppDrawer({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
  });

  final int selectedIndex;
  final ValueChanged<int> onNavigate;

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  // Text controllers for the broker / API fields. Seeded from the
  // saved settings once; saved back with the Apply button so a
  // half-typed URL never reconfigures the data layer.
  late final TextEditingController _brokerUrl;
  late final TextEditingController _brokerUser;
  late final TextEditingController _brokerPass;
  late final TextEditingController _apiUrl;
  bool _showPassword = false;

  @override
  void initState() {
    super.initState();
    final s = context.read<SettingsCubit>().state;
    _brokerUrl = TextEditingController(text: s.brokerUrl);
    _brokerUser = TextEditingController(text: s.brokerUsername);
    _brokerPass = TextEditingController(text: s.brokerPassword);
    _apiUrl = TextEditingController(text: s.apiBaseUrl);
  }

  @override
  void dispose() {
    _brokerUrl.dispose();
    _brokerUser.dispose();
    _brokerPass.dispose();
    _apiUrl.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop();

  void _goTab(int index) {
    _close();
    widget.onNavigate(index);
  }

  void _pushPage(Widget page) {
    final navigator = Navigator.of(context);
    _close();
    navigator.push(MaterialPageRoute(builder: (_) => page));
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: AppColors.emeraldDark,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final connection =
        context.select<BuildingCubit, String>((c) => c.state.connectionLabel);
    final unread =
        context.select<BuildingCubit, int>((c) => c.state.unreadAlerts);
    final user = context.watch<AuthCubit>().state;

    return Drawer(
      width: 330,
      backgroundColor: AppColors.sidebarDeep,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.sidebar, AppColors.sidebarDeep],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            children: [
              _header(user.name, user.role, connection, settings.mode),
              const SizedBox(height: 20),
              _sectionLabel('Navigate'),
              _navTile(0, Icons.grid_view_rounded, 'Home'),
              _navTile(1, Icons.meeting_room_outlined, 'Rooms'),
              _navTile(2, Icons.sensors_rounded, 'Sensors'),
              _navTile(3, Icons.tune_rounded, 'Devices'),
              _navTile(4, Icons.show_chart_rounded, 'Energy'),
              SizedBox(height: 18),
              _sectionLabel('Settings'),
              _settingsCard(settings),
              SizedBox(height: 18),
              _sectionLabel('Campus'),
              _entryTile(
                Icons.business_rounded,
                AppConfig.buildingName,
                subtitle: context.t('Select building'),
                onTap: () {
                  _close();
                  showBuildingSheet(context);
                },
              ),
              _entryTile(
                Icons.notifications_none_rounded,
                'Alerts',
                badge: unread,
                onTap: () => _pushPage(const AlertsPage()),
              ),
              _entryTile(
                Icons.schedule_rounded,
                'Schedules',
                onTap: () => _pushPage(const SchedulesPage()),
              ),
              _entryTile(
                Icons.build_rounded,
                'Maintenance Reports',
                onTap: () => _pushPage(const MaintenanceReportsPage()),
              ),
              _entryTile(
                Icons.help_outline_rounded,
                'Help',
                onTap: () {
                  _close();
                  _showHelp(context);
                },
              ),
              _entryTile(
                Icons.info_outline_rounded,
                'About CampusIQ',
                onTap: () {
                  _close();
                  _showAbout(context);
                },
              ),
              const SizedBox(height: 14),
              _entryTile(
                Icons.logout_rounded,
                'Sign out',
                danger: true,
                onTap: () {
                  _close();
                  context.read<AuthCubit>().logout();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // Header: branding, user, live connection/mode status
  // ------------------------------------------------------------
  Widget _header(String name, String role, String connection, DataMode mode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.emerald,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.apartment_rounded,
                  color: Colors.white, size: 24),
            ),
            const SizedBox(width: 11),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CampusIQ',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700)),
                  Text(
                    '${AppConfig.university} · Team ${AppConfig.teamName}',
                    style:
                        TextStyle(color: AppColors.sidebarMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: _close,
              tooltip: context.t('Close menu'),
              icon: const Icon(Icons.close_rounded, color: Colors.white70),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            const CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.emerald,
              child: Text('AD',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  Text(context.t(role),
                      style: const TextStyle(
                          color: AppColors.sidebarMuted, fontSize: 12.5)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.sidebarSoft.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                    color: Color(0xFF4ADE80), shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  '${mode.name.toUpperCase()} · $connection',
                  style: const TextStyle(
                      color: AppColors.sidebarText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String label) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: AppColors.sidebarMuted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
      );

  Widget _navTile(int index, IconData icon, String label) {
    final selected = widget.selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? AppColors.sidebarSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          dense: true,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Icon(icon,
              color: selected ? Colors.white : AppColors.sidebarMuted),
          title: Text(context.t(label),
              style: TextStyle(
                color: selected ? Colors.white : AppColors.sidebarText,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              )),
          onTap: () => _goTab(index),
        ),
      ),
    );
  }

  Widget _entryTile(
    IconData icon,
    String label, {
    String? subtitle,
    int badge = 0,
    bool danger = false,
    required VoidCallback onTap,
  }) {
    final color = danger ? const Color(0xFFFF9D9D) : AppColors.sidebarText;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          dense: true,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Icon(icon, color: danger ? color : AppColors.sidebarMuted),
          title: Text(context.t(label),
              style: TextStyle(color: color, fontWeight: FontWeight.w500)),
          subtitle: subtitle == null
              ? null
              : Text(context.t(subtitle),
                  style: const TextStyle(
                      color: AppColors.sidebarMuted, fontSize: 12)),
          trailing: badge > 0
              ? Badge(
                  label: Text('$badge'),
                  backgroundColor: AppColors.emerald,
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // Settings card: mode, connection fields, refresh, toggles.
  // Every change is persisted in Hive and applied at runtime
  // (see SettingsCubit + the listener in app.dart).
  // ------------------------------------------------------------
  Widget _settingsCard(AppSettings settings) {
    final cubit = context.read<SettingsCubit>();
    return Container(
      padding: EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('Language'),
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
          SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (code, name) in const [
                ('en', 'English'),
                ('ar', 'العربية'),
                ('fr', 'Français'),
                ('de', 'Deutsch'),
                ('es', 'Español'),
                ('tr', 'Türkçe'),
              ])
                ChoiceChip(
                  key: ValueKey('language-$code'),
                  label: Text(name),
                  selected: settings.language == code,
                  showCheckmark: false,
                  selectedColor: AppColors.emerald,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                  labelStyle: TextStyle(
                    color: settings.language == code
                        ? Colors.white
                        : AppColors.sidebarText,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => cubit.setLanguage(code),
                ),
            ],
          ),
          SizedBox(height: 14),
          Text(context.t('Data mode'),
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
          SizedBox(height: 8),
          SegmentedButton<DataMode>(
            segments: [
              ButtonSegment(
                  value: DataMode.demo, label: Text(context.t('Demo'))),
              ButtonSegment(
                  value: DataMode.live, label: Text(context.t('Live'))),
              ButtonSegment(value: DataMode.api, label: Text('API')),
            ],
            selected: {settings.mode},
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              foregroundColor: AppColors.sidebarText,
              selectedBackgroundColor: AppColors.emerald,
              selectedForegroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
              textStyle:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            onSelectionChanged: (selection) {
              cubit.setMode(selection.first);
              _snack('Data mode: ${selection.first.name}');
            },
          ),
          if (settings.mode == DataMode.live) ...[
            const SizedBox(height: 14),
            _field(_brokerUrl, 'Broker URL',
                hint: 'wss://…hivemq.cloud:8884/mqtt'),
            _field(_brokerUser, 'Broker username'),
            _field(_brokerPass, 'Broker password',
                obscure: !_showPassword,
                suffix: IconButton(
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.sidebarMuted,
                    size: 20,
                  ),
                )),
            _applyButton('Save broker & connect', () async {
              await cubit.saveBroker(
                url: _brokerUrl.text,
                username: _brokerUser.text,
                password: _brokerPass.text,
              );
              if (mounted) _snack('Broker settings saved');
            }),
          ],
          if (settings.mode == DataMode.api) ...[
            const SizedBox(height: 14),
            _field(_apiUrl, 'Backend base URL',
                hint: 'http://192.168.1.5:5000/api'),
            _applyButton('Save backend URL', () async {
              await cubit.saveApiBaseUrl(_apiUrl.text);
              if (mounted) _snack('Backend URL saved');
            }),
          ],
          SizedBox(height: 14),
          Text(context.t('Refresh interval'),
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final seconds in const [1, 2, 5])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${seconds}s'),
                    selected: settings.refreshSeconds == seconds,
                    showCheckmark: false,
                    selectedColor: AppColors.emerald,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                    labelStyle: TextStyle(
                      color: settings.refreshSeconds == seconds
                          ? Colors.white
                          : AppColors.sidebarText,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => cubit.setRefreshSeconds(seconds),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          _switchTile(
            'Alert notifications',
            'Snackbar when a new alert arrives',
            settings.notifications,
            cubit.setNotifications,
          ),
          _switchTile(
            'Compact density',
            'Tighter cards and lists',
            settings.compactDensity,
            cubit.setCompactDensity,
          ),
          _switchTile(
            'Reduce motion',
            'Turn off drawer and page animations',
            settings.reduceMotion,
            cubit.setReduceMotion,
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    bool obscure = false,
    Widget? suffix,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        autocorrect: false,
        style: const TextStyle(color: Colors.white, fontSize: 13.5),
        decoration: InputDecoration(
          labelText: context.t(label),
          hintText: hint,
          labelStyle: const TextStyle(color: AppColors.sidebarMuted),
          hintStyle: const TextStyle(color: AppColors.sidebarMuted),
          suffixIcon: suffix,
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.08),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.emerald, width: 1.6),
          ),
        ),
      ),
    );
  }

  Widget _applyButton(String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(44),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(context.t(label)),
      ),
    );
  }

  Widget _switchTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(context.t(title),
          style: const TextStyle(
              color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
      subtitle: Text(context.t(subtitle),
          style: const TextStyle(color: AppColors.sidebarMuted, fontSize: 12)),
      value: value,
      activeThumbColor: Colors.white,
      activeTrackColor: AppColors.emerald,
      onChanged: onChanged,
    );
  }

  void _showHelp(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.t('Help')),
        content: SingleChildScrollView(child: Text(context.t('helpBody'))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.t('Got it')),
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'CampusIQ',
      applicationVersion: AppConfig.appVersion,
      applicationIcon: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.emerald,
          borderRadius: BorderRadius.circular(12),
        ),
        child:
            const Icon(Icons.apartment_rounded, color: Colors.white, size: 26),
      ),
      children: [Text(context.t('aboutBody'))],
    );
  }
}
