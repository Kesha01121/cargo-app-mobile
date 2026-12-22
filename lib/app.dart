import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'data/auth_repository.dart';
import 'providers/auth_provider.dart';

class CargoApp extends StatefulWidget {
  const CargoApp({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<CargoApp> createState() => _CargoAppState();
}

class _CargoAppState extends State<CargoApp> {
  // Router-ийг build дотор үүсгэвэл rebuild бүрд байршлаа алдана.
  late final AuthProvider _auth;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _auth = AuthProvider(widget.authRepository)..restore();
    _router = createRouter(_auth);
  }

  @override
  void dispose() {
    _router.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _auth,
      child: MaterialApp.router(
        title: 'Карго',
        theme: appTheme(),
        routerConfig: _router,
      ),
    );
  }
}
