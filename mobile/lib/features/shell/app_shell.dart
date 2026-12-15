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

/// App shell: swipeable pages + bottom navigation (Home, Rooms,
/// Sensors, Devices, Energy) kept in sync, emerald settings
/// drawer (hamburger in the header), and the profile/logout
/// sheet from the header avatar.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  final _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Jump/animate the PageView to [tab]. Used by the bottom bar,
  /// the drawer and in-page shortcuts; swiping updates [_index]
  /// through PageView.onPageChanged, so all three stay in sync.
  void _goTo(int tab) {
    if (!_pageController.hasClients) {
      setState(() => _index = tab);
      return;
    }
    if (context.read<SettingsCubit>().state.reduceMotion) {
      _pageController.jumpToPage(tab);
    } else {
      _pageController.animateToPage(
        tab,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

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
      HomePage(onNavigate: _goTo, onBell: _openAlerts),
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
          onNavigate: _goTo,
        ),
        // Left-edge drag still opens the drawer; swipes starting
        // elsewhere on the page move between tabs.
        drawerEdgeDragWidth: 28,
        body: Stack(
          children: [
            // Swipe left/right to move between tabs. Inner
            // horizontal scrollers and sliders win the gesture
            // arena where they exist; vertical page scrolling is
            // unaffected. Pages are kept alive so scroll
            // positions and state survive tab switches.
            PageView(
              controller: _pageController,
              onPageChanged: (i) => setState(() => _index = i),
              children: [
                for (final page in pages) _KeepAlivePage(child: page),
              ],
            ),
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
          onDestinationSelected: _goTo,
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

/// Keeps a tab page (scroll position, local state) alive while
/// it is off-screen in the PageView.
class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.child});

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
