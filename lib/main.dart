import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/home_ledger_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/summary_screen.dart';
import 'state/ledger_controller.dart';
import 'theme/ledger_theme.dart';
import 'widgets/khata_logo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  await LedgerTheme.preloadFonts();

  final controller = LedgerController();
  await controller.initialize();
  runApp(PocketKhataApp(controller: controller));
}

/// Root widget managing offline lifecycle auto-lock, theme, and notebook navigation.
class PocketKhataApp extends StatefulWidget {
  const PocketKhataApp({
    super.key,
    required this.controller,
  });

  final LedgerController controller;

  @override
  State<PocketKhataApp> createState() => _PocketKhataAppState();
}

class _PocketKhataAppState extends State<PocketKhataApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      widget.controller.handleAppBackgrounded();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LedgerScope(
      controller: widget.controller,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final controller = widget.controller;
          return MaterialApp(
            title: 'Pocket Khata',
            debugShowCheckedModeBanner: false,
            themeAnimationDuration: Duration.zero,
            theme: LedgerTheme.buildTheme(
              isNightLedger: controller.isNightLedger,
            ),
            home: const _RootGate(),
          );
        },
      ),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final controller = LedgerScope.of(context);
    if (!controller.isInitialized) {
      return const _SplashNotebookPage();
    }
    if (controller.isLocked) {
      return const LockScreen();
    }
    return const _NotebookShell();
  }
}

class _SplashNotebookPage extends StatelessWidget {
  const _SplashNotebookPage();

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    return Scaffold(
      backgroundColor: palette.paper,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const KhataLogo(size: 96),
            const SizedBox(height: 14),
            Text(
              'Pocket Khata',
              style: LedgerTheme.handwritten(
                color: palette.khataRed,
                fontSize: 30,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotebookShell extends StatefulWidget {
  const _NotebookShell();

  @override
  State<_NotebookShell> createState() => _NotebookShellState();
}

class _NotebookShellState extends State<_NotebookShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          HomeLedgerScreen(
            onOpenSecuritySettings: () => setState(() => _tabIndex = 3),
          ),
          const SummaryScreen(),
          const SearchScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        backgroundColor: palette.paperAlt,
        indicatorColor: palette.khataRed.withValues(alpha: 0.16),
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined, color: palette.mutedInk),
            selectedIcon: Icon(Icons.menu_book_rounded, color: palette.khataRed),
            label: 'Ledger',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined, color: palette.mutedInk),
            selectedIcon: Icon(Icons.bar_chart_rounded, color: palette.khataRed),
            label: 'Summary',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined, color: palette.mutedInk),
            selectedIcon: Icon(Icons.search_rounded, color: palette.khataRed),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined, color: palette.mutedInk),
            selectedIcon: Icon(Icons.settings_rounded, color: palette.khataRed),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
