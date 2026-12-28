import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../admin_theme.dart';
import '../admin_router.dart';
import '../models/admin_user.dart';
import '../models/admin_session.dart';
import '../data/admin_auth_repository.dart';
import '../data/pending_account_repository.dart';
import '../data/supabase_admin_repository.dart';
import '../mock_data/admin_mock_data.dart';
import '../widgets/admin_card.dart';
import '../../data/mock_data.dart';
import '../../modules/claims/supabase_credix_repository.dart';
import '../../screens/advisor/live_review_screen.dart';
import 'dashboard_screen.dart';
import 'module_screen.dart';
import 'pending_approvals_screen.dart';
import 'live_admin_data_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, required this.section, required this.authRepository, required this.pendingAccounts, this.recordId});
  final String section;
  final String? recordId;
  final AdminAuthRepository authRepository;
  final PendingAccountRepository pendingAccounts;
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late final _searchRepository =
      user.isDemo ? null : SupabaseAdminRepository();
  late final _claimsRepository =
      user.isDemo ? null : SupabaseCredixRepository();
  AdminUser get user => AdminSession.instance.user!;
  List<_NavItem> get visibleItems => user.role == AdminRole.auditor
      ? items.where((item) => item.label != 'Pending Approvals').toList()
      : items;
  int get selected => visibleItems.indexWhere((item)=>item.label==widget.section).clamp(0, visibleItems.length-1);
  static final items = <_NavItem>[
    _NavItem('Dashboard', Icons.grid_view_rounded), _NavItem('Users', Icons.people_alt_outlined),
    _NavItem('Pending Approvals', Icons.how_to_reg_outlined),
    _NavItem('Submissions', Icons.fact_check_outlined, badge: '${AdminMockData.adminAttention}'), _NavItem('Rulebook', Icons.menu_book_outlined),
    _NavItem('Reports', Icons.auto_graph_rounded), _NavItem('Audit Log', Icons.history_rounded),
    _NavItem('Portal Sync', Icons.sync_rounded),
    _NavItem('Detection Settings', Icons.document_scanner_outlined), _NavItem('Announcements', Icons.campaign_outlined),
    _NavItem('Academic Year', Icons.calendar_month_outlined), _NavItem('System Settings', Icons.tune_rounded),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
        final compact = size.maxWidth < 1100;
        return Scaffold(body: Row(children: [
          Container(width: compact ? 76 : 260, color: Colors.white, child: Column(children: [
            Padding(padding: EdgeInsets.all(compact ? 16 : 22), child: Row(children: [ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/brand/credix_logo.png', width: 34, height: 34, fit: BoxFit.cover)), if (!compact) const Padding(padding: EdgeInsets.only(left: 10), child: Text('CREDIX', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.4)))])),
            if (!compact) const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 6), child: Align(alignment: Alignment.centerLeft, child: Text('NAVIGATION', style: TextStyle(fontSize: 10, letterSpacing: .6, color: AdminColors.muted, fontWeight: FontWeight.w700)))),
            Expanded(child: ListView(padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 9), children: [for (var i=0; i<visibleItems.length; i++) _nav(i, compact)])),
            if (!compact) Padding(padding: const EdgeInsets.all(9), child: AdminCard(padding: const EdgeInsets.all(11), child: Row(children: [const CircleAvatar(radius: 16, backgroundColor: AdminColors.greenDark, child: Icon(Icons.person, color: Colors.white, size: 17)), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)), Text(user.role.label, style: const TextStyle(fontSize: 11, color: AdminColors.greenDark))]))]))),
          ])),
          Expanded(child: Column(children: [
            _topbar(compact),
            if (!user.isDemo && widget.section != 'Pending Approvals')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                color: const Color(0xFFFFF4D8),
                child: const Text(
                  'Dashboard, users, submissions, rules, academic cycles, audit, and sync status use live data. Announcements and system settings are unavailable.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF805600), fontSize: 12),
                ),
              ),
            Expanded(
              child: switch (visibleItems[selected].label) {
                'Dashboard' => user.isDemo
                    ? const DashboardScreen()
                    : LiveAdminDataScreen(section: 'Dashboard', user: user),
                'Pending Approvals' => PendingApprovalsScreen(
                    actor: user,
                    repository: widget.pendingAccounts,
                  ),
                _ => ModuleScreen(section: visibleItems[selected].label, user: user),
              },
            ),
          ])),
        ]));
      });

  Widget _nav(int i, bool compact) {
    final item = visibleItems[i]; final active = selected == i;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Tooltip(message: item.label, child: InkWell(onTap: () => adminGo(context,item.label), borderRadius: BorderRadius.circular(12), child: Container(height: 40, padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 10), decoration: BoxDecoration(color: active ? AdminColors.green : Colors.transparent, borderRadius: BorderRadius.circular(12)), child: Row(mainAxisAlignment: compact ? MainAxisAlignment.center : MainAxisAlignment.start, children: [Icon(item.icon, size: 18, color: active ? Colors.white : const Color(0xFF405047)), if (!compact) ...[const SizedBox(width: 10), Expanded(child: Text(item.label, style: TextStyle(fontSize: 13, color: active ? const Color(0xFF063C20) : const Color(0xFF405047), fontWeight: active ? FontWeight.w600 : FontWeight.w400))), if (item.badge != null && user.isDemo) StatusPill(item.badge!, color: AdminColors.red)]])))));
  }

  Widget _topbar(bool compact) => Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: AdminColors.border)),
        ),
        child: Row(children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 390),
                child: SizedBox(
                  height: 38,
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _openSearch,
                    icon: const Icon(Icons.search, size: 18),
                    label: const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Search students, submissions, rules…'),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminColors.muted,
                      backgroundColor: const Color(0xFFF4F6F7),
                      side: BorderSide.none,
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!compact) const StatusPill('SJCET Palai 2024 Scheme'),
          const SizedBox(width: 12),
          if (user.role == AdminRole.auditor)
            const StatusPill('READ ONLY', color: AdminColors.slate),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none)),
          PopupMenuButton<String>(
            icon: const CircleAvatar(
              radius: 16,
              backgroundColor: AdminColors.greenDark,
              child: Icon(Icons.person_outline, color: Colors.white, size: 17),
            ),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'role', child: Text(user.role.label)),
              const PopupMenuItem(value: 'logout', child: Text('Sign out')),
            ],
            onSelected: (value) async {
              if (value != 'logout') return;
              await widget.authRepository.signOut();
              AdminSession.instance.signOut();
              if (!mounted) return;
              context.go('/login');
            },
          ),
        ]),
      );

  Future<void> _openSearch() async {
    final match = await showDialog<_AdminSearchMatch>(
      context: context,
      builder: (_) => _AdminSearchDialog(
        user: user,
        repository: _searchRepository,
      ),
    );
    if (match == null || !mounted) return;

    if (match.kind == _AdminSearchKind.submission && !user.isDemo) {
      final row = match.record as Map<String, dynamic>;
      final status = row['status'] as String? ?? '';
      await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => LiveReviewScreen(
          record: _claimsRepository!.adminReviewRecord(row),
          repository: _claimsRepository!,
          canDecide: user.role.canEdit &&
              (status == 'submitted' || status == 'flagged'),
        ),
      ));
      return;
    }

    final openSection = switch (match.kind) {
      _AdminSearchKind.student => 'Users',
      _AdminSearchKind.rule => 'Rulebook',
      _AdminSearchKind.submission => 'Submissions',
    };
    final shouldOpenSection = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(match.title),
        content: Text(match.subtitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Open $openSection'),
          ),
        ],
      ),
    );
    if (shouldOpenSection == true && mounted) adminGo(context, openSection);
  }
}

class _NavItem { const _NavItem(this.label, this.icon, {this.badge}); final String label; final IconData icon; final String? badge; }

enum _AdminSearchKind { student, submission, rule }

class _AdminSearchMatch {
  const _AdminSearchMatch({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.record,
  });

  final _AdminSearchKind kind;
  final String title;
  final String subtitle;
  final Object record;
}

class _AdminSearchDialog extends StatefulWidget {
  const _AdminSearchDialog({required this.user, required this.repository});

  final AdminUser user;
  final SupabaseAdminRepository? repository;

  @override
  State<_AdminSearchDialog> createState() => _AdminSearchDialogState();
}

class _AdminSearchDialogState extends State<_AdminSearchDialog> {
  final _controller = TextEditingController();
  List<_AdminSearchMatch> _matches = const [];
  bool _searched = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty) {
      setState(() {
        _matches = const [];
        _searched = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _searched = true;
      _error = null;
    });
    try {
      final matches = widget.user.isDemo
          ? _searchDemo(query)
          : await _searchLive(query);
      if (!mounted) return;
      setState(() {
        _matches = matches;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _matches = const [];
        _loading = false;
        _error = 'Search could not load. Check your connection and try again.';
      });
    }
  }

  Future<List<_AdminSearchMatch>> _searchLive(String query) async {
    final repository = widget.repository;
    if (repository == null) {
      throw StateError('Live search is unavailable.');
    }
    final lower = query.toLowerCase();
    final responses = await Future.wait<dynamic>([
      repository.roster(search: query),
      repository.submissions(),
      repository.activityRules(),
    ]);
    final students = (responses[0]['rows'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row));
    final submissions = (responses[1]['rows'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .where((row) => _containsAny(row, lower, const [
              'title',
              'student_name',
              'roll_number',
              'activity_type',
              'activity_group',
              'department',
              'status',
            ]));
    final rules = (responses[2] as List<Map<String, dynamic>>).where(
      (row) => _containsAny(row, lower, const [
        'name',
        'code',
        'activity_group',
      ]),
    );
    return [
      for (final row in students)
        _AdminSearchMatch(
          kind: _AdminSearchKind.student,
          title: row['display_name'] as String? ?? 'Account',
          subtitle:
              '${row['account_role'] ?? 'Account'} · ${row['institutional_id'] ?? row['email'] ?? ''} · ${row['department'] ?? ''}',
          record: row,
        ),
      for (final row in submissions)
        _AdminSearchMatch(
          kind: _AdminSearchKind.submission,
          title: row['title'] as String? ?? 'Activity submission',
          subtitle:
              '${row['student_name'] ?? 'Student'} · ${row['activity_type'] ?? ''} · ${row['status'] ?? ''}',
          record: row,
        ),
      for (final row in rules)
        _AdminSearchMatch(
          kind: _AdminSearchKind.rule,
          title: row['name'] as String? ?? 'Activity rule',
          subtitle:
              '${row['code'] ?? ''} · ${row['activity_group'] ?? ''} · ${row['points'] ?? 0} points',
          record: row,
        ),
    ].take(30).toList();
  }

  List<_AdminSearchMatch> _searchDemo(String query) {
    final lower = query.toLowerCase();
    return [
      for (final student in kMockStudents)
        if ('${student.name} ${student.rollNo} ${student.email} ${student.department}'
            .toLowerCase()
            .contains(lower))
          _AdminSearchMatch(
            kind: _AdminSearchKind.student,
            title: student.name,
            subtitle: '${student.rollNo} · ${student.email} · ${student.department}',
            record: student,
          ),
      for (final certificate in kMockCertificates)
        if ('${certificate.title} ${certificate.activityType} ${certificate.studentId}'
            .toLowerCase()
            .contains(lower))
          _AdminSearchMatch(
            kind: _AdminSearchKind.submission,
            title: certificate.title,
            subtitle: '${certificate.activityType} · ${certificate.status.name}',
            record: certificate,
          ),
      for (final activity in AdminMockData.activities)
        if ('${activity.$1} ${activity.$2}'.toLowerCase().contains(lower))
          _AdminSearchMatch(
            kind: _AdminSearchKind.rule,
            title: activity.$1,
            subtitle: activity.$2,
            record: activity,
          ),
    ].take(30).toList();
  }

  bool _containsAny(
    Map<String, dynamic> row,
    String query,
    List<String> keys,
  ) => keys.any((key) => '${row[key] ?? ''}'.toLowerCase().contains(query));

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Search CREDIX'),
        content: SizedBox(
          width: 560,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Student, submission, or activity rule',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  onPressed: _loading ? null : _search,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
              onSubmitted: (_) => _search(),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_error!, textAlign: TextAlign.center),
              )
            else if (_searched && _matches.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('No matching students, submissions, or rules.'),
              )
            else if (_matches.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _matches.length,
                  itemBuilder: (context, index) {
                    final match = _matches[index];
                    return ListTile(
                      dense: true,
                      leading: Icon(switch (match.kind) {
                        _AdminSearchKind.student => Icons.person_outline,
                        _AdminSearchKind.submission => Icons.description_outlined,
                        _AdminSearchKind.rule => Icons.menu_book_outlined,
                      }),
                      title: Text(match.title),
                      subtitle: Text(match.subtitle),
                      onTap: () => Navigator.of(context).pop(match),
                    );
                  },
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Enter a search term to find records in your access scope.'),
              ),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      );
}
