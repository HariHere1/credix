import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../data/mock_data.dart';
import '../../models/advisor.dart';
import '../../backend/supabase_config.dart';
import 'account_tab.dart';
import 'export_tab.dart';
import 'review_queue_tab.dart';
import 'students_tab.dart';

class AdvisorShell extends StatefulWidget {
  const AdvisorShell({super.key, this.onSignOut, this.advisor = kMockAdvisor});

  final Future<void> Function()? onSignOut;
  final Advisor advisor;

  @override
  State<AdvisorShell> createState() => _AdvisorShellState();
}

class _AdvisorShellState extends State<AdvisorShell> {
  int _selectedIndex = 0;
  int _queueRevision = 0;
  int _studentsRevision = 0;

  void _refreshQueue() {
    setState(() {
      _queueRevision++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ReviewQueueTab(
        key: ValueKey('queue-$_queueRevision'),
        onQueueChanged: _refreshQueue,
      ),
      StudentsTab(key: ValueKey('students-$_studentsRevision')),
      ExportTab(onOpenQueue: () => setState(() => _selectedIndex = 0)),
      AdvisorAccountTab(
        onSignOut: widget.onSignOut,
        advisor: widget.advisor,
        isLive: SupabaseConfig.isConfigured,
      ),
    ];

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
            onDestinationSelected: (i) => setState(() {
              _selectedIndex = i;
              if (i == 0) _queueRevision++;
              if (i == 1) _studentsRevision++;
            }),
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
                label: 'Account',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
