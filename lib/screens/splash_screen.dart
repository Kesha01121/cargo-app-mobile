import 'package:material_ui/material_ui.dart';

/// Хадгалсан сешнийг уншиж дуустал харагдана.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
