import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/auth_repository.dart';
import 'data/local/app_database.dart';
import 'data/local/parcel_dao.dart';
import 'data/local/session_storage.dart';
import 'data/local/user_dao.dart';
import 'data/parcel_repository.dart';

Future<void> main() async {
  // runApp-аас өмнө plugin (sqflite) ашиглах тул заавал дуудна.
  WidgetsFlutterBinding.ensureInitialized();
  final database = await openAppDatabase();
  runApp(
    CargoApp(
      authRepository: AuthRepository(UserDao(database), SessionStorage()),
      parcelRepository: ParcelRepository(ParcelDao(database)),
    ),
  );
}
