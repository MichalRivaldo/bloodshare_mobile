import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import 'home/home_screen.dart';
import 'requests/requests_screen.dart';
import 'events/events_screen.dart';
import 'profile/profile_screen.dart';
import 'admin/admin_screen.dart';

class MainWrapperScreen extends StatefulWidget {
  const MainWrapperScreen({super.key});

  @override
  State<MainWrapperScreen> createState() => _MainWrapperScreenState();
}

class _MainWrapperScreenState extends State<MainWrapperScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().user?.isAdmin ?? false;

    final screens = <Widget>[
      const HomeScreen(),
      const RequestsScreen(),
      const EventsScreen(),
      const ProfileScreen(),
      if (isAdmin) const AdminScreen(),
    ];

    final destinations = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home, color: AppTheme.primary),
        label: 'Beranda',
      ),
      const NavigationDestination(
        icon: Icon(Icons.bloodtype_outlined),
        selectedIcon: Icon(Icons.bloodtype, color: AppTheme.primary),
        label: 'Permintaan',
      ),
      const NavigationDestination(
        icon: Icon(Icons.event_outlined),
        selectedIcon: Icon(Icons.event, color: AppTheme.primary),
        label: 'Event',
      ),
      const NavigationDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person, color: AppTheme.primary),
        label: 'Profil',
      ),
      if (isAdmin)
        const NavigationDestination(
          icon: Icon(Icons.admin_panel_settings_outlined),
          selectedIcon: Icon(Icons.admin_panel_settings, color: AppTheme.primary),
          label: 'Admin',
        ),
    ];

    final safeIndex = _currentIndex >= screens.length ? 0 : _currentIndex;

    return Scaffold(
      body: IndexedStack(
        index: safeIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        indicatorColor: AppTheme.primary.withValues(alpha: 0.15),
        destinations: destinations,
      ),
    );
  }
}
