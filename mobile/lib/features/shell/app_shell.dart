import 'package:flutter/material.dart';
import '../../l10n.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_cubit.dart';
import '../../blocs/building_cubit.dart';
import '../../blocs/settings_cubit.dart';
import '../../config.dart';
import '../../data/preferences_service.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/user_avatar.dart';
import '../devices/devices_page.dart';
import '../energy/energy_page.dart';
import '../home/home_page.dart';
import '../rooms/rooms_page.dart';
import '../sensors/sensors_page.dart';
import 'app_drawer.dart';

/// App shell: one FIXED header above swipeable pages + bottom
/// navigation (Home, Rooms, Sensors, Devices, Energy) kept in
/// sync, emerald settings drawer (hamburger in the header), and
/// the profile/logout sheet from the header avatar. Only the
/// page body swipes; the header stays in place and its title
/// text changes per tab.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  final _pageController = PageController();
  final _preferences = PreferencesService();

  @override
  void initState() {
    super.initState();
    // SharedPreferences: reopen on the last tab the user opened.
    _preferences.readLastTab().then((tab) {
      if (!mounted || tab == _index || tab < 0 || tab > 4) return;
      setState(() => _index = tab);
      if (_pageController.hasClients) _pageController.jumpToPage(tab);
    });
  }

  void _rememberTab(int tab) => _preferences.saveLastTab(tab);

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

  /// Fixed-header title/subtitle for the current tab. The header
  /// itself never moves; only this text changes in place.
  (String, String) _headerText(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    final user = context.watch<AuthCubit>().state;
    final now = DateTime.now();
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 18
            ? 'Good afternoon'
            : 'Good evening';
    return switch (_index) {
      1 => (
          context.t('Rooms'),
          '${state.rooms.length} ${context.t('rooms')} · ${state.occupiedRooms} ${context.t('occupied now')}'
        ),
      2 => (
          context.t('Sensors'),
          '${state.sensors.length} ${context.t('sensors')} · ${context.t('One connected campus')}'
        ),
      3 => (
          context.t('Devices Control'),
          context.t('Comfort and control, room by room')
        ),
      4 => (
          context.t('Energy Analytics'),
          context.t('Understand demand. Use energy wisely.')
        ),
      _ => (
          '${context.t(greeting)}, ${context.t(user.name.split(' ').first)}',
          '${weekdays[now.weekday - 1]}, ${now.day} '
              '${context.t(months[now.month - 1])} ${now.year} · ${context.t('Facilities overview')}'
        ),
    };
  }

  // Named route (registered in MaterialApp.routes in app.dart).
  void _openAlerts() => Navigator.of(context).pushNamed('/alerts');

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
                UserAvatar(
                  photoUrl: user.photoUrl,
                  name: user.name,
                  radius: 27,
                  backgroundColor: AppColors.navy,
                  fontSize: 16,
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
            Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.logout_rounded, color: AppColors.red),
              title: Text(context.t('Sign out'),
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
      const RoomsPage(),
      const SensorsPage(),
      const DevicesPage(),
      const EnergyPage(),
    ];
    final (headerTitle, headerSubtitle) = _headerText(context);

    return BlocListener<BuildingCubit, BuildingState>(
      // Alert notifications setting: snackbar on new alerts only.
      listenWhen: (a, b) =>
          b.alerts.length > a.alerts.length &&
          context.read<SettingsCubit>().state.notifications,
      listener: (context, state) {
        final alert = state.alerts.first;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${context.t(alert.title)} — ${alert.detail}'),
          backgroundColor: AppColors.emeraldDark,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: context.t('View'),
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
        body: Column(
          children: [
            // Fixed header: outside the PageView, so it never
            // slides with the page swipe. Title text changes in
            // place per tab.
            CampusHeader(
              title: headerTitle,
              subtitle: headerSubtitle,
              onBell: _openAlerts,
              trailing: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  onTap: _openProfile,
                  borderRadius: BorderRadius.circular(999),
                  child: BlocBuilder<AuthCubit, AuthState>(
                    buildWhen: (a, b) =>
                        a.photoUrl != b.photoUrl || a.name != b.name,
                    builder: (context, user) => UserAvatar(
                      photoUrl: user.photoUrl,
                      name: user.name,
                      radius: 19,
                    ),
                  ),
                ),
              ),
            ),
            // Swipe left/right to move between tabs; only this
            // body area moves. Inner horizontal scrollers and
            // sliders win the gesture arena where they exist;
            // vertical page scrolling is unaffected. Pages are
            // kept alive so scroll positions and state survive
            // tab switches.
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) {
                  setState(() => _index = i);
                  _rememberTab(i);
                },
                children: [
                  for (final page in pages) _KeepAlivePage(child: page),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _goTo,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.grid_view_rounded),
              label: context.t('Home'),
            ),
            NavigationDestination(
              icon: Icon(Icons.meeting_room_outlined),
              label: context.t('Rooms'),
            ),
            NavigationDestination(
              icon: Icon(Icons.sensors_rounded),
              label: context.t('Sensors'),
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_rounded),
              label: context.t('Devices'),
            ),
            NavigationDestination(
              icon: Icon(Icons.show_chart_rounded),
              label: context.t('Energy'),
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
