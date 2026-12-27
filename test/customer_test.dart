import 'package:cargo/app.dart';
import 'package:cargo/core/cargo_exception.dart';
import 'package:cargo/core/format.dart';
import 'package:cargo/data/auth_repository.dart';
import 'package:cargo/data/local/app_database.dart';
import 'package:cargo/data/local/parcel_dao.dart';
import 'package:cargo/data/local/session_storage.dart';
import 'package:cargo/data/local/user_dao.dart';
import 'package:cargo/data/parcel_repository.dart';
import 'package:cargo/models/app_user.dart';
import 'package:cargo/models/parcel.dart';
import 'package:cargo/models/parcel_status.dart';
import 'package:cargo/providers/my_parcels_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final throwsCargo = throwsA(isA<CargoException>());

/// Эхний уншилт нь алдаатай repository.
class FailingOnceRepository extends Fake implements ParcelRepository {
  bool _failed = false;

  @override
  Future<void> sync(AppUser user) async {}

  @override
  Future<List<Parcel>> getMine(AppUser user) async {
    if (_failed) return [];
    _failed = true;
    throw Exception('сан нээгдсэнгүй');
  }
}

void main() {
  late Database db;
  late ParcelDao dao;
  late ParcelRepository repository;
  late AuthRepository auth;
  late AppUser bat;

  setUp(() async {
    sqfliteFfiInit();
    SharedPreferences.setMockInitialValues({});
    // NoIsolate: widget тестийн хуурамч цагтай нийцнэ.
    db = await openAppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    dao = ParcelDao(db);
    repository = ParcelRepository(dao);
    auth = AuthRepository(UserDao(db), SessionStorage());
    // Бүртгүүлэхэд сешн хадгалагдах тул апп Батын нүүрээр нээгдэнэ.
    bat = await auth.register(
      name: 'Бат',
      phone: '99112233',
      password: 'secret1',
    );
  });
  tearDown(() => db.close());

  Future<int> insert(
    String trackCode, {
    int? price,
    ParcelStatus? status,
  }) async {
    final id = await dao.insert(
      ownerId: bat.id,
      trackCode: trackCode,
      description: 'Гутал',
      now: DateTime(2026, 12, 26, 9, 5),
    );
    final row = {'price': ?price, 'status': ?status?.name};
    if (row.isNotEmpty) {
      await db.update('parcels', row, where: 'id = ?', whereArgs: [id]);
    }
    return id;
  }

  test('мөнгө, жин, огнооны хэлбэр', () {
    expect(formatMoney(0), '0₮');
    expect(formatMoney(6250), '6,250₮');
    expect(formatMoney(1234567), '1,234,567₮');
    expect(formatWeight(2500), '2.5 кг');
    expect(formatWeight(3000), '3 кг');
    expect(formatWeight(1000000), '1000 кг');
    expect(formatWeight(null), 'Жинлээгүй');
    expect(formatDate(DateTime(2026, 1, 2, 3, 4)), '2026.01.02 03:04');
  });

  group('ParcelRepository', () {
    test('трак код том үсгээр, буруу бол алдаа', () async {
      await repository.add(bat, trackCode: ' abcd1234 ', description: 'Гутал');
      expect((await repository.getMine(bat)).single.trackCode, 'ABCD1234');
      await expectLater(
        repository.add(bat, trackCode: 'ab-1', description: 'Гутал'),
        throwsCargo,
      );
    });

    test('бусдын ачааг харах, засах, устгах боломжгүй', () async {
      final id = await insert('ABCD1234');
      final dorj = await auth.register(
        name: 'Дорж',
        phone: '88112233',
        password: 'secret1',
      );
      await expectLater(repository.getDetails(dorj, id), throwsCargo);
      await expectLater(repository.delete(dorj, id), throwsCargo);
      await expectLater(
        repository.update(dorj, id, trackCode: 'ZZZZ9999', description: 'x'),
        throwsCargo,
      );
      expect(await repository.getMine(dorj), isEmpty);
    });

    test('агуулахад ирсний дараа эзэн нь ч устгаж чадахгүй', () async {
      final id = await insert('ABCD1234', status: ParcelStatus.arrived);
      await expectLater(repository.delete(bat, id), throwsCargo);
    });
  });

  test('нийт төлбөрт олгосон ачаа орохгүй', () async {
    await insert('AAAA1111', price: 8000, status: ParcelStatus.inUb);
    await insert('BBBB2222', price: 3000, status: ParcelStatus.arrived);
    await insert('CCCC3333', price: 5000, status: ParcelStatus.delivered);
    await insert('DDDD4444');
    final provider = MyParcelsProvider(repository);
    addTearDown(provider.dispose);
    provider.open(bat);
    await pumpEventQueue();
    expect(provider.parcels, hasLength(4));
    expect(provider.totalDue, 11000);
    expect(provider.unweighedCount, 1);
  });

  group('Дэлгэцүүд', () {
    Future<void> pumpApp(
      WidgetTester tester, {
      ParcelRepository? parcels,
    }) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        CargoApp(authRepository: auth, parcelRepository: parcels ?? repository),
      );
      await tester.pumpAndSettle();
    }

    Future<void> enter(WidgetTester tester, String label, String text) =>
        tester.enterText(find.widgetWithText(TextFormField, label), text);

    testWidgets('нэмэх, давхардал, засах, устгах', (tester) async {
      await pumpApp(tester);
      expect(find.textContaining('Ачаа алга'), findsOneWidget);

      // Нэмэх
      await tester.tap(find.text('Ачаа нэмэх'));
      await tester.pumpAndSettle();
      await enter(tester, 'Трак код', 'abcd1234');
      await enter(tester, 'Барааны тайлбар', 'Гутал');
      await tester.tap(find.text('Нэмэх'));
      await tester.pumpAndSettle();
      expect(find.text('ABCD1234'), findsOneWidget);

      // Ижил код дахин нэмэхэд алдаа, форм хаагдахгүй
      await tester.tap(find.text('Ачаа нэмэх'));
      await tester.pumpAndSettle();
      await enter(tester, 'Трак код', 'ABCD1234');
      await enter(tester, 'Барааны тайлбар', 'Цүнх');
      await tester.tap(find.text('Нэмэх'));
      await tester.pumpAndSettle();
      expect(find.text('Энэ трак код бүртгэлтэй байна'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Засах: дэлгэрэнгүй шинэчлэгдэнэ
      await tester.tap(find.text('ABCD1234'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Засах'));
      await tester.pumpAndSettle();
      await enter(tester, 'Барааны тайлбар', 'Өвлийн гутал');
      await tester.tap(find.text('Хадгалах'));
      await tester.pumpAndSettle();
      expect(find.text('Өвлийн гутал'), findsOneWidget);

      // Устгах: «Болих» дарвал үлдэнэ
      await tester.tap(find.text('Устгах'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Болих'));
      await tester.pumpAndSettle();
      expect(find.text('Өвлийн гутал'), findsOneWidget);
      await tester.tap(find.text('Устгах'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Устгах'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Ачаа алга'), findsOneWidget);
    });

    testWidgets('агуулахад ирсэн ачаанд засах, устгах товчгүй', (tester) async {
      final id = await insert('ABCD1234');
      await dao.changeStatus(
        id,
        from: .registered,
        to: .arrived,
        now: DateTime(2026, 12, 27, 14, 30),
      );
      await pumpApp(tester);
      await tester.tap(find.text('ABCD1234'));
      await tester.pumpAndSettle();
      expect(find.text('2026.12.26 09:05'), findsOneWidget);
      expect(find.text('2026.12.27 14:30'), findsOneWidget);
      expect(find.text('Засах'), findsNothing);
      expect(find.text('Устгах'), findsNothing);
    });

    testWidgets('уншихад алдаа гарвал дахин оролдоно', (tester) async {
      await pumpApp(tester, parcels: FailingOnceRepository());
      expect(find.text('Ачааны жагсаалтыг уншиж чадсангүй'), findsOneWidget);
      await tester.tap(find.text('Дахин оролдох'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Ачаа алга'), findsOneWidget);
    });
  });
}
