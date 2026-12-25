import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/account_profile_page.dart';
import '../../widgets/app_bar_profile_action.dart';
import 'petugas_beranda_page.dart';
import 'pos_timbang_page.dart';
import 'rekap_export_page.dart';

class PetugasShell extends StatefulWidget {
  const PetugasShell({super.key});

  @override
  State<PetugasShell> createState() => _PetugasShellState();
}

class _PetugasShellState extends State<PetugasShell> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    PetugasBerandaPage(),
    PosTimbangPage(),
    RekapExportPage(),
    AccountProfilePage(),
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
                    ? 'TembakauID — Pos Timbang Petugas'
                    : 'TembakauID • Petugas',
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
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard),
                      label: Text('Beranda'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.scale_outlined),
                      selectedIcon: Icon(Icons.scale),
                      label: Text('Pos Timbang'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.summarize_outlined),
                      selectedIcon: Icon(Icons.summarize),
                      label: Text('Rekap & Export'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(Icons.person),
                      label: Text('Profil'),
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
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Beranda',
                ),
                NavigationDestination(
                  icon: Icon(Icons.scale_outlined),
                  selectedIcon: Icon(Icons.scale),
                  label: 'Timbang',
                ),
                NavigationDestination(
                  icon: Icon(Icons.summarize_outlined),
                  selectedIcon: Icon(Icons.summarize),
                  label: 'Rekap',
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
