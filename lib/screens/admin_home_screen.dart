import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/logout_button.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Бүх ачаа'),
        actions: const [LogoutButton()],
      ),
      // Бүх ачааны жагсаалт энд орно.
      body: Center(child: Text('Сайн байна уу, ${user?.name ?? ''}')),
    );
  }
}
