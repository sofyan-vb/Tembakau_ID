import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/app_bar_profile_action.dart';
import 'pemilik_home_page.dart';
import 'pemilik_hpp_page.dart';
import 'pemilik_profil_page.dart';
import 'pemilik_rekap_page.dart';

class PemilikShell extends StatefulWidget {
  const PemilikShell({super.key});

  @override
  State<PemilikShell> createState() => _PemilikShellState();
}

class _PemilikShellState extends State<PemilikShell> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    PemilikHomePage(),
    PemilikRekapPage(),
    PemilikHppPage(),
    PemilikProfilPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser!;
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 840;
    final isProfileTab = _selectedIndex == 3;

    final animatedBody = AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.02, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<int>(_selectedIndex),
        child: _pages[_selectedIndex],
      ),
    );

    return Scaffold(
      appBar: _selectedIndex == 0
          ? null
          : AppBar(
              toolbarHeight: 64,
              title: AppBarBrandTitle(
                title: isWide
                    ? 'TembakauID — Pemilik Gudang BI'
                    : 'TembakauID • Pemilik',
              ),
              actions: isProfileTab ? null : [AppBarProfileAction(user: user)],
            ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (idx) =>
                      setState(() => _selectedIndex = idx),
                  extended: width >= 1120,
                  backgroundColor: Colors.white,
                  indicatorColor: AppTheme.primaryGreen.withValues(alpha: 0.14),
                  selectedIconTheme: const IconThemeData(
                    color: AppTheme.primaryGreen,
                  ),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppTheme.primaryGreen,
                    fontWeight: FontWeight.w600,
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: Text('Home'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      selectedIcon: Icon(Icons.receipt_long),
                      label: Text('Rekap'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.analytics_outlined),
                      selectedIcon: Icon(Icons.analytics),
                      label: Text('HPP & Grade'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(Icons.person),
                      label: Text('Profil & SaaS'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: animatedBody),
              ],
            )
          : animatedBody,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (idx) =>
                  setState(() => _selectedIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long),
                  label: 'Rekap',
                ),
                NavigationDestination(
                  icon: Icon(Icons.analytics_outlined),
                  selectedIcon: Icon(Icons.analytics),
                  label: 'HPP',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profil',
                ),
              ],
            ),
    );
  }
}
