import 'package:cargo/app.dart';
import 'package:cargo/core/cargo_exception.dart';
import 'package:cargo/core/router.dart';
import 'package:cargo/data/auth_repository.dart';
import 'package:cargo/data/local/app_database.dart';
import 'package:cargo/data/local/session_storage.dart';
import 'package:cargo/data/local/user_dao.dart';
import 'package:cargo/data/parcel_repository.dart';
import 'package:cargo/models/app_user.dart';
import 'package:cargo/models/owned_parcel.dart';
import 'package:cargo/models/parcel.dart';
import 'package:cargo/models/parcel_status.dart';
import 'package:cargo/providers/auth_provider.dart';
import 'package:cargo/screens/admin_home_screen.dart';
import 'package:cargo/screens/customer_home_screen.dart';
import 'package:cargo/screens/login_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const admin = AppUser(id: 1, name: 'Админ', phone: '99000000', role: .admin);
const bat = AppUser(id: 2, name: 'Бат', phone: '99112233', role: .customer);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.saved});

  AppUser? saved;

  @override
  Future<AppUser?> restore() async => saved;

  @override
  Future<AppUser> login(String phone, String password) async {
    if (password != 'secret1') {
      throw const CargoException('Утас эсвэл нууц үг буруу байна');
    }
    return saved = phone == admin.phone ? admin : bat;
  }

  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    if (phone == bat.phone) {
      throw const CargoException('Энэ утас бүртгэлтэй байна');
    }
    return saved = AppUser(id: 3, name: name, phone: phone, role: .customer);
  }

  @override
  Future<void> logout() async => saved = null;
}

class EmptyParcelRepository extends Fake implements ParcelRepository {
  @override
  Future<void> sync(AppUser user) async {}

  @override
  Future<List<Parcel>> getMine(AppUser user) async => [];

  @override
  Future<List<OwnedParcel>> getAll(
    AppUser user, {
    String search = '',
    ParcelStatus? status,
  }) async => [];

  @override
  Future<Map<ParcelStatus, int>> countByStatus(AppUser user) async => {};
}

void main() {
  group('redirectFor', () {
    String? go(AppUser? user, String path, {bool isRestoring = false}) =>
        redirectFor(user: user, isRestoring: isRestoring, path: path);

    test('нэвтрээгүй бол зөвхөн нэвтрэх, бүртгүүлэх', () {
      expect(go(null, Routes.login), isNull);
      expect(go(null, Routes.register), isNull);
      for (final path in ['/', '/home', '/admin', '/admin/parcels/1']) {
        expect(go(null, path), Routes.login, reason: path);
      }
    });

    test('хэрэглэгч админы ямар ч зам руу орохгүй', () {
      expect(go(bat, '/admin'), Routes.customerHome);
      expect(go(bat, '/admin/parcels/1'), Routes.customerHome);
      expect(go(bat, '/home'), isNull);
    });

    test('админ хэрэглэгчийн зам руу орохгүй', () {
      expect(go(admin, '/home'), Routes.adminHome);
      expect(go(admin, '/admin'), isNull);
    });

    test('нэвтэрсэн хүнийг нэвтрэх дэлгэцээс нүүр рүү нь', () {
      expect(go(bat, Routes.login), Routes.customerHome);
      expect(go(admin, Routes.splash), Routes.adminHome);
    });

    test('сешн уншиж дуустал splash', () {
      expect(go(null, '/admin', isRestoring: true), Routes.splash);
      expect(go(null, '/', isRestoring: true), isNull);
    });
  });

  group('AuthRepository (SQLite)', () {
    late Database db;
    late AuthRepository repository;

    setUp(() async {
      sqfliteFfiInit();
      SharedPreferences.setMockInitialValues({});
      db = await openAppDatabase(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      repository = AuthRepository(UserDao(db), SessionStorage());
    });
    tearDown(() => db.close());

    test('апп дахин нээхэд нэвтэрсэн хэвээр, гарвал үгүй', () async {
      final user = await repository.register(
        name: ' Бат ',
        phone: '99112233',
        password: 'secret1',
      );
      expect(user.role, UserRole.customer);

      final reopened = AuthRepository(UserDao(db), SessionStorage());
      final restored = await reopened.restore();
      expect(restored!.id, user.id);
      expect(restored.name, 'Бат');

      await reopened.logout();
      expect(await reopened.restore(), isNull);
    });

    test('буруу нууц үг: provider мессеж өгч, нэвтрүүлэхгүй', () async {
      final auth = AuthProvider(repository);
      addTearDown(auth.dispose);
      await auth.login(seedAdminPhone, 'wrong123');
      expect(auth.user, isNull);
      expect(auth.error, 'Утас эсвэл нууц үг буруу байна');
      expect(auth.isBusy, isFalse);

      await auth.login(seedAdminPhone, seedAdminPassword);
      expect(auth.user!.isAdmin, isTrue);
      expect(auth.error, isNull);
    });
  });

  group('Дэлгэцүүд', () {
    Future<void> pumpApp(WidgetTester tester, {AppUser? saved}) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        CargoApp(
          authRepository: FakeAuthRepository(saved: saved),
          parcelRepository: EmptyParcelRepository(),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> enter(WidgetTester tester, String label, String text) =>
        tester.enterText(find.widgetWithText(TextFormField, label), text);

    testWidgets('хоосон форм илгээхэд алдаанууд', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Нэвтрэх'));
      await tester.pump();
      expect(find.text('Утасны дугаараа оруулна уу'), findsOneWidget);
      expect(find.text('Нууц үгээ оруулна уу'), findsOneWidget);
    });

    testWidgets('буруу нууц үг, дараа нь зөв, дараа нь гарах', (tester) async {
      await pumpApp(tester);
      await enter(tester, 'Утас', bat.phone);
      await enter(tester, 'Нууц үг', 'wrong123');
      await tester.tap(find.widgetWithText(FilledButton, 'Нэвтрэх'));
      await tester.pumpAndSettle();
      expect(find.text('Утас эсвэл нууц үг буруу байна'), findsOneWidget);

      await enter(tester, 'Нууц үг', 'secret1');
      await tester.tap(find.widgetWithText(FilledButton, 'Нэвтрэх'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Гарах'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('бүртгүүлэх: давхар утасны алдаа, таараагүй нууц үг', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text('Бүртгэлгүй юу? Бүртгүүлэх'));
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Бүртгүүлэх');

      await enter(tester, 'Нэр', 'Дорж');
      await enter(tester, 'Утас', bat.phone);
      await enter(tester, 'Нууц үг', 'secret1');
      await enter(tester, 'Нууц үг давтах', 'secret2');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Нууц үг таарахгүй байна'), findsOneWidget);

      await enter(tester, 'Нууц үг давтах', 'secret1');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Энэ утас бүртгэлтэй байна'), findsOneWidget);

      await enter(tester, 'Утас', '88112233');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeScreen), findsOneWidget);
    });

    testWidgets('хэрэглэгч /admin руу шууд очиход router буцаана', (
      tester,
    ) async {
      await pumpApp(tester, saved: bat);
      final context = tester.element(find.byType(CustomerHomeScreen));
      GoRouter.of(context).go(Routes.adminHome);
      await tester.pumpAndSettle();
      expect(find.byType(AdminHomeScreen), findsNothing);
      expect(find.byType(CustomerHomeScreen), findsOneWidget);
    });

    testWidgets('админ нэвтэрсэн хэвээр нээхэд админы нүүр', (tester) async {
      await pumpApp(tester, saved: admin);
      expect(find.byType(AdminHomeScreen), findsOneWidget);
    });
  });
}
