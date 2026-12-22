import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

/// AppBar-ын гарах товч. Гарсны дараа router өөрөө нэвтрэх дэлгэц рүү шилжинэ.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Гарах',
    icon: const Icon(Icons.logout),
    onPressed: () => context.read<AuthProvider>().logout(),
  );
}
