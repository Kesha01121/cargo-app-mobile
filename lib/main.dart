import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/firebase_options.dart';
import 'data/auth_repository.dart';
import 'data/cloud/cloud_auth.dart';
import 'data/cloud/cloud_parcels.dart';
import 'data/local/app_database.dart';
import 'data/local/parcel_dao.dart';
import 'data/local/session_storage.dart';
import 'data/local/user_dao.dart';
import 'data/parcel_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await openAppDatabase();
  await Firebase.initializeApp(options: firebaseOptions);
  final auth = FirebaseAuth.instance;
  final firestore = FirebaseFirestore.instance;

  runApp(
    CargoApp(
      authRepository: AuthRepository(
        UserDao(database),
        SessionStorage(),
        CloudAuth(auth, firestore),
      ),
      parcelRepository: ParcelRepository(
        ParcelDao(database),
        CloudParcels(auth, firestore),
      ),
    ),
  );
}
