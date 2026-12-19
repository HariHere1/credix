import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/student.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import 'account_tab.dart';
import 'certificates_tab.dart';
import 'points_tab.dart';

class StudentShell extends StatefulWidget { //Client part
  final Student student;
  final Future<void> Function()? onSignOut;
  final bool showDemoDataNotice;
  const StudentShell({super.key, this.student = kMockStudent, this.onSignOut, this.showDemoDataNotice = false});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _selectedIndex = 0; //0 - Certificates, 1 - Points, 2 - Account

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          if (widget.showDemoDataNotice) const _DemoDataNotice(),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                CertificatesTab(student: widget.student),
                PointsTab(student: widget.student),
                StudentAccountTab(student: widget.student, onSignOut: widget.onSignOut),
              ],
            ),
          ),
        ],
      ),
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
                icon: Icon(Icons.workspace_premium_outlined),
                selectedIcon: Icon(Icons.workspace_premium_rounded),
                label: 'Certificates',
              ),
              NavigationDestination(
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights_rounded),
                label: 'Points',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Account',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoDataNotice extends StatelessWidget {
  const _DemoDataNotice();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        color: AppColors.accentSoft,
        child: Text(
          'Certificate submissions and points are connected to your account.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.accent),
        ),
      );
}
