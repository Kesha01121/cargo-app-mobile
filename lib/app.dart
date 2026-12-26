import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'data/auth_repository.dart';
import 'data/parcel_repository.dart';
import 'providers/admin_parcels_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/my_parcels_provider.dart';

class CargoApp extends StatefulWidget {
  const CargoApp({
    super.key,
    required this.authRepository,
    required this.parcelRepository,
  });

  final AuthRepository authRepository;
  final ParcelRepository parcelRepository;

  @override
  State<CargoApp> createState() => _CargoAppState();
}

class _CargoAppState extends State<CargoApp> {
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
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProvider(
          create: (_) => MyParcelsProvider(widget.parcelRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => AdminParcelsProvider(widget.parcelRepository),
        ),
      ],
      child: MaterialApp.router(
        title: 'Карго',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        routerConfig: _router,
      ),
    );
  }
}
