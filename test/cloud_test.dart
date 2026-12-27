import 'package:cargo/app.dart';
import 'package:cargo/core/cargo_exception.dart';
import 'package:cargo/data/auth_repository.dart';
import 'package:cargo/data/cloud/cloud_auth.dart';
import 'package:cargo/data/cloud/cloud_parcels.dart';
import 'package:cargo/data/local/app_database.dart';
import 'package:cargo/data/local/parcel_dao.dart';
import 'package:cargo/data/local/session_storage.dart';
import 'package:cargo/data/local/user_dao.dart';
import 'package:cargo/data/parcel_repository.dart';
import 'package:cargo/models/app_user.dart';
import 'package:cargo/models/parcel_status.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class OfflineAuth extends Fake implements FirebaseAuth {
  @override
  User? get currentUser => MockUser(uid: 'bat');

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) => throw FirebaseAuthException(code: 'network-request-failed');
}

class OfflineParcels extends Fake implements CloudParcels {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw const OfflineException();
}

void main() {
  late FakeFirebaseFirestore cloud;
  late Database batPhone;
  late Database adminPhone;
  late AuthRepository batAuth;
  late ParcelRepository batParcels;
  late ParcelRepository adminParcels;
  late AppUser bat;
  late AppUser admin;

  Future<Database> openPhone() => openAppDatabase(
    factory: databaseFactoryFfiNoIsolate,
    path: inMemoryDatabasePath,
  );

  setUp(() async {
    sqfliteFfiInit();
    SharedPreferences.setMockInitialValues({});
    cloud = FakeFirebaseFirestore();
    batPhone = await openPhone();
    adminPhone = await openPhone();

    final adminFirebase = MockFirebaseAuth(mockUser: MockUser(uid: 'admin'));
    await cloud.collection('users').doc('admin').set({
      'name': 'Админ',
      'phone': seedAdminPhone,
      'role': 'admin',
    });
    admin = await AuthRepository(
      UserDao(adminPhone),
      SessionStorage(),
      CloudAuth(adminFirebase, cloud),
    ).login(seedAdminPhone, seedAdminPassword);
    adminParcels = ParcelRepository(
      ParcelDao(adminPhone),
      CloudParcels(adminFirebase, cloud),
    );

    final batFirebase = MockFirebaseAuth();
    batAuth = AuthRepository(
      UserDao(batPhone),
      SessionStorage(),
      CloudAuth(batFirebase, cloud),
    );
    bat = await batAuth.register(
      name: 'Бат',
      phone: '99112233',
      password: 'secret1',
    );
    batParcels = ParcelRepository(
      ParcelDao(batPhone),
      CloudParcels(batFirebase, cloud),
    );
    await batParcels.add(bat, trackCode: 'aaaa1111', description: 'Гутал');
  });
  tearDown(() async {
    await batPhone.close();
    await adminPhone.close();
  });

  test('бүртгүүлсэн хүн customer ролетой, нууц үг илгээгдэхгүй', () async {
    final users = await cloud
        .collection('users')
        .where('phone', isEqualTo: '99112233')
        .get();
    expect(users.docs.single.data(), {
      'name': 'Бат',
      'phone': '99112233',
      'role': 'customer',
    });
    expect(admin.isAdmin, isTrue);
  });

  test('хоёр утасны хооронд: нэмэх, жинлэх, олгох', () async {
    await adminParcels.sync(admin);
    final item = (await adminParcels.getAll(admin, search: '9911')).single;
    expect(item.ownerName, 'Бат');
    final id = item.parcel.id;

    await adminParcels.changeStatus(admin, id, .arrived);
    await adminParcels.setWeight(admin, id, 2500);
    await adminParcels.changeStatus(admin, id, .inTransit);
    await adminParcels.changeStatus(admin, id, .inUb);
    await adminParcels.changeStatus(admin, id, .delivered);

    final before = (await batParcels.getMine(bat)).single;
    await batParcels.sync(bat);
    final after = (await batParcels.getMine(bat)).single;
    expect(after.id, before.id);
    expect(after.status, ParcelStatus.delivered);
    expect(after.weightGrams, 2500);
    expect(after.price, 8000);
    final details = await batParcels.getDetails(bat, after.id);
    expect(details.history.map((h) => h.status), ParcelStatus.values);
  });

  test('трак код солих, устгах нь нөгөө утсанд харагдана', () async {
    await adminParcels.sync(admin);
    final id = (await batParcels.getMine(bat)).single.id;
    await batParcels.update(
      bat,
      id,
      trackCode: 'BBBB2222',
      description: 'Цүнх',
    );
    await adminParcels.sync(admin);
    final item = (await adminParcels.getAll(admin)).single;
    expect(item.parcel.trackCode, 'BBBB2222');
    expect(item.parcel.description, 'Цүнх');

    await batParcels.delete(bat, id);
    await adminParcels.sync(admin);
    expect(await adminParcels.getAll(admin), isEmpty);
  });

  test('интернэтгүй үед хадгалсан бүртгэлээр нэвтэрнэ', () async {
    final offline = AuthRepository(
      UserDao(batPhone),
      SessionStorage(),
      CloudAuth(OfflineAuth(), cloud),
    );
    expect((await offline.login('99112233', 'secret1')).id, bat.id);
    await expectLater(
      offline.login('99112233', 'wrong123'),
      throwsA(isA<CargoException>()),
    );
  });

  test('гарсны дараа нэвтрэлт сэргэхгүй', () async {
    expect((await batAuth.restore())!.id, bat.id);
    await batAuth.logout();
    expect(await batAuth.restore(), isNull);
  });

  testWidgets('интернэтгүй үед хадгалсан жагсаалт, анхааруулга', (
    tester,
  ) async {
    final offline = ParcelRepository(ParcelDao(batPhone), OfflineParcels());
    await tester.pumpWidget(
      CargoApp(authRepository: batAuth, parcelRepository: offline),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Интернэт холболтоо'), findsOneWidget);
    expect(find.text('AAAA1111'), findsOneWidget);

    final id = (await batParcels.getMine(bat)).single.id;
    await expectLater(
      offline.delete(bat, id),
      throwsA(isA<OfflineException>()),
    );
    expect(await offline.getMine(bat), hasLength(1));
  });

  testWidgets('интернэтгүй, хадгалсан ачаагүй бол дахин оролдох товч', (
    tester,
  ) async {
    final offline = ParcelRepository(ParcelDao(batPhone), OfflineParcels());
    await ParcelDao(batPhone).replaceAll([], ownerId: bat.id);
    await tester.pumpWidget(
      CargoApp(authRepository: batAuth, parcelRepository: offline),
    );
    await tester.pumpAndSettle();
    expect(find.text('Интернэт холболтоо шалгана уу'), findsOneWidget);
    expect(find.text('Дахин оролдох'), findsOneWidget);
  });
}
