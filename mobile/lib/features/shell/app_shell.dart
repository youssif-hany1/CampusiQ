import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_cubit.dart';
import '../../blocs/building_cubit.dart';
import '../../blocs/settings_cubit.dart';
import '../../config.dart';
import '../../theme.dart';
import '../alerts/alerts_page.dart';
import '../devices/devices_page.dart';
import '../energy/energy_page.dart';
import '../home/home_page.dart';
import '../rooms/rooms_page.dart';
import '../sensors/sensors_page.dart';
import 'app_drawer.dart';

/// App shell: bottom navigation (Home, Rooms, Sensors, Devices,
/// Energy), emerald settings drawer (hamburger in the header),
/// and the profile/logout sheet from the header avatar.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _openAlerts() => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AlertsPage()),
      );

  void _openProfile() {
    final user = context.read<AuthCubit>().state;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 27,
                  backgroundColor: AppColors.navy,
                  child: Text('AD',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      Text('${user.role} · ${user.email ?? ''}',
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.school_outlined,
                  color: AppColors.emeraldDark),
              title: const Text(
                  '${AppConfig.university} · Team ${AppConfig.teamName}'),
              subtitle: Text(
                  'Data mode: ${context.read<SettingsCubit>().state.mode.name}'),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.logout_rounded, color: AppColors.red),
              title: const Text('Sign out',
                  style: TextStyle(color: AppColors.red)),
              onTap: () {
                Navigator.pop(sheetContext);
                context.read<AuthCubit>().logout();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        onNavigate: (tab) => setState(() => _index = tab),
        onBell: _openAlerts,
      ),
      RoomsPage(onBell: _openAlerts),
      SensorsPage(onBell: _openAlerts),
      DevicesPage(onBell: _openAlerts),
      EnergyPage(onBell: _openAlerts),
    ];

    return BlocListener<BuildingCubit, BuildingState>(
      // Alert notifications setting: snackbar on new alerts only.
      listenWhen: (a, b) =>
          b.alerts.length > a.alerts.length &&
          context.read<SettingsCubit>().state.notifications,
      listener: (context, state) {
        final alert = state.alerts.first;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${alert.title} — ${alert.detail}'),
          backgroundColor: AppColors.emeraldDark,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'View',
            textColor: Colors.white,
            onPressed: _openAlerts,
          ),
        ));
      },
      child: Scaffold(
        drawer: AppDrawer(
          selectedIndex: _index,
          onNavigate: (tab) => setState(() => _index = tab),
        ),
        body: Stack(
          children: [
            IndexedStack(index: _index, children: pages),
            // Profile avatar, top-right over the navy header.
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              right: 76,
              child: InkWell(
                onTap: _openProfile,
                borderRadius: BorderRadius.circular(999),
                child: const CircleAvatar(
                  radius: 19,
                  backgroundColor: AppColors.emerald,
                  child: Text('AD',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.meeting_room_outlined),
              label: 'Rooms',
            ),
            NavigationDestination(
              icon: Icon(Icons.sensors_rounded),
              label: 'Sensors',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_rounded),
              label: 'Devices',
            ),
            NavigationDestination(
              icon: Icon(Icons.show_chart_rounded),
              label: 'Energy',
            ),
          ],
        ),
      ),
    );
  }
}
