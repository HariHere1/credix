import 'package:flutter/material.dart';

import 'backend/supabase_startup.dart';
import 'admin/admin_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SupabaseStartup(child: CredixAdminApp()));
}
