import 'package:flutter/material.dart';

import '../models.dart';
import '../services/api.dart';
import '../services/push.dart';
import '../utils/lao.dart';
import 'admin/admin_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'team_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tab = 0;
  HomeData? _home;
  Object? _error;
  bool _loading = true;
  int _refreshTick = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    PushService.registerForUser();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // ກັບມາເປີດແອັບ → ໂຫຼດໃໝ່ (ອາດຂ້າມມື້ແລ້ວ)
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final h = await Api.home();
      if (!mounted) return;
      setState(() {
        _home = h;
        _error = null;
        _loading = false;
        _refreshTick++;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final home = _home;
    if (home == null) {
      return Scaffold(
        body: Center(
          child: _loading
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('📡', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 12),
                    Text(friendlyError(_error ?? ''), textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(() => _loading = true);
                        _load();
                      },
                      child: const Text('ລອງໃໝ່'),
                    ),
                    TextButton(onPressed: Api.signOut, child: const Text('ອອກຈາກລະບົບ')),
                  ]),
                ),
        ),
      );
    }

    final pages = <Widget>[
      HomeScreen(home: home, onRefresh: _load),
      TeamScreen(key: ValueKey('team$_refreshTick'), me: home.userId),
      ProfileScreen(key: ValueKey('me$_refreshTick'), userId: home.userId, isMe: true, onSettingsChanged: _load),
      if (home.isAdmin) const AdminScreen(),
    ];
    final tab = _tab.clamp(0, pages.length - 1);

    return Scaffold(
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i != 3) _load();
        },
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'ໜ້າຫຼັກ'),
          const NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'ທີມ'),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'ຂອງຂ້ອຍ'),
          if (home.isAdmin)
            const NavigationDestination(
                icon: Icon(Icons.admin_panel_settings_outlined),
                selectedIcon: Icon(Icons.admin_panel_settings),
                label: 'Admin'),
        ],
      ),
    );
  }
}
