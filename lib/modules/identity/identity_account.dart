enum IdentityRole { student, advisor, admin, pending, unsupported }

class IdentityAccount {
  const IdentityAccount({
    required this.userId,
    required this.email,
    required this.displayName,
    required this.role,
    required this.status,
    this.isDemo = false,
    this.rollNumber,
    this.batch,
    this.department,
  });

  final String userId;
  final String email;
  final String displayName;
  final IdentityRole role;
  final String status;
  final bool isDemo;
  final String? rollNumber;
  final String? batch;
  final String? department;

  bool get isActive => status == 'active';
  bool get canEnterStudentAdvisorApp =>
      isActive && (role == IdentityRole.student || role == IdentityRole.advisor);
}

IdentityRole identityRoleFromDatabase(String? value) => switch (value) {
      'student' => IdentityRole.student,
      'advisor' => IdentityRole.advisor,
      'admin' => IdentityRole.admin,
      'pending' => IdentityRole.pending,
      _ => IdentityRole.unsupported,
    };
