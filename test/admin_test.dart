import 'package:cargo/app.dart';
import 'package:cargo/core/cargo_exception.dart';
import 'package:cargo/data/auth_repository.dart';
import 'package:cargo/data/local/app_database.dart';
import 'package:cargo/data/local/parcel_dao.dart';
import 'package:cargo/data/local/session_storage.dart';
import 'package:cargo/data/local/user_dao.dart';
import 'package:cargo/data/parcel_repository.dart';
import 'package:cargo/models/app_user.dart';
import 'package:cargo/models/parcel_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late ParcelRepository repository;
  late AuthRepository auth;
  late AppUser admin;
  late AppUser bat;

  setUp(() async {
    sqfliteFfiInit();
    SharedPreferences.setMockInitialValues({});
    db = await openAppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    final dao = ParcelDao(db);
    repository = ParcelRepository(dao);
    auth = AuthRepository(UserDao(db), SessionStorage());
    bat = await auth.register(
      name: 'Бат',
      phone: '99112233',
      password: 'secret1',
    );
    final dorj = await auth.register(
      name: 'Дорж',
      phone: '88445566',
      password: 'secret1',
    );
    await repository.add(bat, trackCode: 'AAAA1111', description: 'Гутал');
    await repository.add(bat, trackCode: 'BBBB2222', description: 'Цүнх');
    await repository.add(dorj, trackCode: 'CCCC3333', description: 'Ном');
    final first = (await repository.getMine(bat)).last;
    await dao.changeStatus(
      first.id,
      from: .registered,
      to: .arrived,
      now: DateTime(2026, 12, 27),
    );
    admin = await auth.login(seedAdminPhone, seedAdminPassword);
  });
  tearDown(() => db.close());

  Future<List<String>> codes({String search = '', ParcelStatus? status}) async {
    final all = await repository.getAll(admin, search: search, status: status);
    return all.map((item) => item.parcel.trackCode).toList();
  }

  test('бүх ачаа эзний нэр, утастай', () async {
    final all = await repository.getAll(admin);
    expect(all, hasLength(3));
    expect(all.first.ownerName, 'Дорж');
    expect(all.first.ownerPhone, '88445566');
  });

  test('трак код, утсаар хайх', () async {
    expect(await codes(search: 'bbbb'), ['BBBB2222']);
    expect(await codes(search: '9911'), ['BBBB2222', 'AAAA1111']);
    expect(await codes(search: '%'), isEmpty);
    expect(await codes(search: "' OR 1=1 --"), isEmpty);
  });

  test('төлвөөр шүүх, хайлттай хамт', () async {
    expect(await codes(status: .arrived), ['AAAA1111']);
    expect(await codes(search: '9911', status: .registered), ['BBBB2222']);
    expect(await codes(status: .delivered), isEmpty);
  });

  test('төлөв бүрийн тоо', () async {
    expect(await repository.countByStatus(admin), {
      ParcelStatus.registered: 2,
      ParcelStatus.arrived: 1,
    });
  });

  test('хэрэглэгч бүх ачааг харж чадахгүй', () async {
    final throwsCargo = throwsA(isA<CargoException>());
    await expectLater(repository.getAll(bat), throwsCargo);
    await expectLater(repository.countByStatus(bat), throwsCargo);
  });

  testWidgets('админы дэлгэц: жагсаалт, шүүлт, хайлт', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CargoApp(authRepository: auth, parcelRepository: repository),
    );
    await tester.pumpAndSettle();
    expect(find.text('AAAA1111'), findsOneWidget);
    expect(find.text('Дорж, 88445566'), findsOneWidget);

    await tester.tap(find.widgetWithText(CircleAvatar, '1'));
    await tester.pumpAndSettle();
    expect(find.text('AAAA1111'), findsOneWidget);
    expect(find.text('CCCC3333'), findsNothing);

    await tester.enterText(find.byType(TextField), '8844');
    await tester.pumpAndSettle();
    expect(find.text('Тохирох ачаа олдсонгүй'), findsOneWidget);

    await tester.tap(find.widgetWithText(CircleAvatar, '1'));
    await tester.pumpAndSettle();
    expect(find.text('CCCC3333'), findsOneWidget);

    await tester.tap(find.byTooltip('Цэвэрлэх'));
    await tester.pumpAndSettle();
    expect(find.text('BBBB2222'), findsOneWidget);
  });

  group('Жин ба төлөв', () {
    final throwsCargo = throwsA(isA<CargoException>());

    Future<int> idOf(String code) async =>
        (await repository.getAll(admin, search: code)).single.parcel.id;

    test('жин хадгалахад үнэ бодогдоно', () async {
      final id = await idOf('AAAA1111');
      await repository.setWeight(admin, id, 2500);
      var parcel = (await repository.getDetails(admin, id)).parcel;
      expect(parcel.weightGrams, 2500);
      expect(parcel.price, 8000);
      await repository.setWeight(admin, id, 500);
      parcel = (await repository.getDetails(admin, id)).parcel;
      expect(parcel.price, 3000);
    });

    test('бүртгүүлсэн төлөвт, эсвэл хэрэглэгч жин бүртгэхгүй', () async {
      final registered = await idOf('BBBB2222');
      final arrived = await idOf('AAAA1111');
      await expectLater(
        repository.setWeight(admin, registered, 1000),
        throwsCargo,
      );
      await expectLater(repository.setWeight(bat, arrived, 1000), throwsCargo);
      await expectLater(repository.setWeight(admin, arrived, 0), throwsCargo);
    });

    test('алгасах, буцаах, жингүй тээвэрлэх боломжгүй', () async {
      final id = await idOf('AAAA1111');
      for (final to in [
        ParcelStatus.registered,
        ParcelStatus.arrived,
        ParcelStatus.inTransit,
        ParcelStatus.inUb,
      ]) {
        await expectLater(
          repository.changeStatus(admin, id, to),
          throwsCargo,
          reason: '$to',
        );
      }
      final details = await repository.getDetails(admin, id);
      expect(details.parcel.status, ParcelStatus.arrived);
      expect(details.history, hasLength(2));
    });

    testWidgets('админ жинлээд олгох хүртэл урагшлуулна', (tester) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        CargoApp(authRepository: auth, parcelRepository: repository),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('AAAA1111'));
      await tester.pumpAndSettle();
      expect(find.text('Бат, 99112233'), findsOneWidget);

      Future<void> advance(String label) async {
        await tester.tap(find.text('«$label» болгох'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Тийм'));
        await tester.pumpAndSettle();
      }

      await advance('Тээвэрлэж байна');
      expect(find.text('Эхлээд ачааны жинг бүртгэнэ үү'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), '1001');
      await tester.tap(find.text('Жин хадгалах'));
      await tester.pumpAndSettle();
      expect(find.text('Жин 1000 кг-аас ихгүй байна'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '2.5');
      await tester.pump();
      expect(find.text('Үнэ: 8,000₮'), findsOneWidget);
      await tester.tap(find.text('Жин хадгалах'));
      await tester.pumpAndSettle();
      expect(find.text('2.5 кг'), findsOneWidget);
      expect(find.text('8,000₮'), findsOneWidget);

      await advance('Тээвэрлэж байна');
      expect(find.byType(TextFormField), findsNothing);
      await advance('УБ-д ирсэн');
      await advance('Олгосон');
      expect(find.textContaining('болгох'), findsNothing);

      final id = await idOf('AAAA1111');
      final details = await repository.getDetails(admin, id);
      expect(details.history.map((h) => h.status), ParcelStatus.values);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('8,000₮'), findsOneWidget);
    });
  });
}
