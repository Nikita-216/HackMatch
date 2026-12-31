import 'package:material_ui/material_ui.dart';

import 'core/constants.dart';
import 'providers/hackmatch_store.dart';
import 'routes/app_routes.dart';
import 'screens/explore_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/tasks_screen.dart';
import 'screens/teams_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

class HackMatchApp extends StatefulWidget {
  const HackMatchApp({super.key, required this.store});

  final HackMatchStore store;

  @override
  State<HackMatchApp> createState() => _HackMatchAppState();
}

class _HackMatchAppState extends State<HackMatchApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  int _selectedIndex = 0;

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }

  void _handleNotificationPayload(String? rawPayload) {
    final parsed = NotificationPayload.tryParse(rawPayload);
    final navContext = _navigatorKey.currentContext;
    if (parsed == null || navContext == null) return;
    switch (parsed.targetType) {
      case 'hackathon':
        AppRoutes.openHackathonDetail(navContext, parsed.targetId);
      case 'task':
        AppRoutes.openTaskDetail(navContext, parsed.targetId);
      case 'team':
        AppRoutes.openTeamDetail(navContext, parsed.targetId);
    }
  }

  @override
  void initState() {
    super.initState();
    // Wire notification tap navigation when the app is already bootstrapped.
    if (widget.store.notificationService.isAvailable) {
      widget.store.notificationService.initialize(
        onTap: _handleNotificationPayload,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return HackMatchScope(
      store: widget.store,
      child: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          return MaterialApp(
            navigatorKey: _navigatorKey,
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: widget.store.themeMode,
            home: _buildHome(widget.store),
          );
        },
      ),
    );
  }

  Widget _buildHome(HackMatchStore store) {
    if (store.isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Loading HackMatch database...'),
            ],
          ),
        ),
      );
    }

    if (store.errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 42),
                const SizedBox(height: 12),
                Text(store.errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: store.initialize,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final screens = <Widget>[
      HomeScreen(onNavigateTab: _selectTab),
      const ExploreScreen(),
      const TeamsScreen(),
      const TasksScreen(),
      const ProfileScreen(),
    ];

    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
        }
      },
      child: Scaffold(
        body: IndexedStack(index: _selectedIndex, children: screens),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups),
              label: 'Teams',
            ),
            NavigationDestination(
              icon: Icon(Icons.task_alt_outlined),
              selectedIcon: Icon(Icons.task_alt),
              label: 'Tasks',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
