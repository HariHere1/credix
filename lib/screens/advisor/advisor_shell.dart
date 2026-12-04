import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/screen_header.dart';
import 'account_tab.dart';
import 'export_tab.dart';
import 'review_queue_tab.dart';
import 'students_tab.dart';

class AdvisorShell extends StatefulWidget {
  const AdvisorShell({super.key});

  @override
  State<AdvisorShell> createState() => _AdvisorShellState();
}

class _AdvisorShellState extends State<AdvisorShell> {
  int _selectedIndex = 0;

  void _refreshQueue() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ReviewQueueTab(onQueueChanged: _refreshQueue),
      StudentsTab(),
      ExportTab(),
      AdvisorAccountTab(),
    ];

    ScreenHeader.onProfileTap = () => setState(() => _selectedIndex = 3);

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: tabs),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            height: AppSpacing.bottomNavigationHeight,
            selectedIndex: _selectedIndex,
            onDestinationSelected: (i) => setState(() => _selectedIndex = i),
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.rate_review_outlined),
                selectedIcon: Icon(Icons.rate_review_rounded),
                label: 'Queue',
              ),
              NavigationDestination(
                icon: Icon(Icons.group_outlined),
                selectedIcon: Icon(Icons.group_rounded),
                label: 'Students',
              ),
              NavigationDestination(
                icon: Icon(Icons.analytics_outlined),
                selectedIcon: Icon(Icons.analytics_rounded),
                label: 'Analytics',
              ),
              NavigationDestination(
                icon: Icon(Icons.manage_accounts_outlined),
                selectedIcon: Icon(Icons.manage_accounts_rounded),
                label: 'Advisor',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
