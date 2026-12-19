import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/admin_auth_repository.dart';
import 'data/pending_account_repository.dart';
import 'models/admin_session.dart';
import 'models/admin_user.dart';
import 'screens/admin_login_screen.dart';
import 'screens/admin_shell.dart';

GoRouter createAdminRouter({
  required AdminAuthRepository authRepository,
  required PendingAccountRepository pendingAccounts,
}) =>
    GoRouter(
      initialLocation: '/login',
      refreshListenable: AdminSession.instance,
      redirect: (context, state) {
        final user = AdminSession.instance.user;
        final loggedIn = user != null;
        final onLogin = state.matchedLocation == '/login';
        if (!loggedIn && !onLogin) return '/login';
        if (loggedIn && onLogin) return '/dashboard';
        if (user?.role == AdminRole.auditor &&
            state.matchedLocation == '/approvals') {
          return '/dashboard';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) =>
              AdminLoginScreen(repository: authRepository),
        ),
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => AdminShell(
            section: 'Dashboard',
            authRepository: authRepository,
            pendingAccounts: pendingAccounts,
          ),
        ),
        GoRoute(
          path: '/users',
          builder: (context, state) => AdminShell(
            section: 'Users',
            authRepository: authRepository,
            pendingAccounts: pendingAccounts,
          ),
        ),
        GoRoute(
          path: '/users/:id',
          builder: (context, state) => AdminShell(
            section: 'Users',
            recordId: state.pathParameters['id'],
            authRepository: authRepository,
            pendingAccounts: pendingAccounts,
          ),
        ),
        GoRoute(
          path: '/approvals',
          builder: (context, state) => AdminShell(
            section: 'Pending Approvals',
            authRepository: authRepository,
            pendingAccounts: pendingAccounts,
          ),
        ),
        GoRoute(
          path: '/submissions',
          builder: (context, state) => AdminShell(
            section: 'Submissions',
            authRepository: authRepository,
            pendingAccounts: pendingAccounts,
          ),
        ),
        GoRoute(
          path: '/submissions/:id',
          builder: (context, state) => AdminShell(
            section: 'Submissions',
            recordId: state.pathParameters['id'],
            authRepository: authRepository,
            pendingAccounts: pendingAccounts,
          ),
        ),
        for (final route in <String, String>{
          '/rulebook': 'Rulebook',
          '/audit-log': 'Audit Log',
          '/reports': 'Reports',
          '/detection-settings': 'Detection Settings',
          '/portal-sync': 'Portal Sync',
          '/announcements': 'Announcements',
          '/academic-year': 'Academic Year',
          '/system-settings': 'System Settings',
        }.entries)
          GoRoute(
            path: route.key,
            builder: (context, state) => AdminShell(
              section: route.value,
              authRepository: authRepository,
              pendingAccounts: pendingAccounts,
            ),
          ),
      ],
    );

void adminGo(BuildContext context, String section) => context.go(switch (section) {
      'Dashboard' => '/dashboard',
      'Users' => '/users',
      'Pending Approvals' => '/approvals',
      'Submissions' => '/submissions',
      'Rulebook' => '/rulebook',
      'Audit Log' => '/audit-log',
      'Reports' => '/reports',
      'Detection Settings' => '/detection-settings',
      'Portal Sync' => '/portal-sync',
      'Announcements' => '/announcements',
      'Academic Year' => '/academic-year',
      _ => '/system-settings',
    });
