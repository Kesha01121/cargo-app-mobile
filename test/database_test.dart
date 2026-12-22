import 'dart:io';

import 'package:cargo/core/cargo_exception.dart';
import 'package:cargo/data/local/app_database.dart';
import 'package:cargo/data/local/parcel_dao.dart';
import 'package:cargo/data/local/user_dao.dart';
import 'package:cargo/models/app_user.dart';
import 'package:cargo/models/parcel_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final throwsCargo = throwsA(isA<CargoException>());

void main() {
  sqfliteFfiInit();

  late Database db;
  late UserDao users;
  late ParcelDao parcels;
  late AppUser bat;
  final now = DateTime(2026, 12, 26, 10);

  setUp(() async {
    db = await openAppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    users = UserDao(db);
    parcels = ParcelDao(db);
    bat = await users.insertCustomer(
      name: 'Бат',
      phone: '99112233',
      password: 'secret1',
    );
  });
  tearDown(() => db.close());

  Future<int> addParcel([String code = 'ABCD12345']) => parcels.insert(
    ownerId: bat.id,
    trackCode: code,
    description: 'Гутал',
    now: now,
  );

  group('UserDao', () {
    test('туршилтын админ бэлэн, нууц үг нь ил хадгалагдаагүй', () async {
      final admin = await users.findByCredentials(
        seedAdminPhone,
        seedAdminPassword,
      );
      expect(admin!.isAdmin, isTrue);
      final rows = await db.query('users');
      expect(rows.toString(), isNot(contains(seedAdminPassword)));
      expect(rows.toString(), isNot(contains('secret1')));
    });

    test('бүртгүүлсэн хүн customer; буруу нууц үгээр нэвтрэхгүй', () async {
      final user = await users.findByCredentials('99112233', 'secret1');
      expect(user!.role, UserRole.customer);
      expect(await users.findByCredentials('99112233', 'wrong12'), isNull);
      expect(await users.findByCredentials('80000000', 'secret1'), isNull);
    });

    test('утас давхардвал алдаа', () {
      expect(
        users.insertCustomer(name: 'Б', phone: '99112233', password: 'xxxxxx'),
        throwsCargo,
      );
    });
  });

  group('ParcelDao', () {
    test('ачаа нэмэхэд түүхийн эхний мөр бичигдэнэ', () async {
      final id = await addParcel();
      final parcel = (await parcels.getById(id))!;
      expect(parcel.status, ParcelStatus.registered);
      expect(parcel.weightGrams, isNull);
      final history = await parcels.getHistory(id);
      expect(history.single.status, ParcelStatus.registered);
      expect(history.single.changedAt, now);
    });

    test('трак код давхардвал алдаа, түүхэнд юу ч үлдэхгүй', () async {
      final first = await addParcel();
      await expectLater(addParcel(), throwsCargo);
      final second = await addParcel('ZZZZ99999');
      await expectLater(
        parcels.updateInfo(second, trackCode: 'ABCD12345', description: 'x'),
        throwsCargo,
      );
      expect(await parcels.getHistory(first), hasLength(1));
      expect(await db.query('status_history'), hasLength(2));
    });

    test('getByOwner зөвхөн тухайн хүний ачааг буцаана', () async {
      await addParcel();
      final dorj = await users.insertCustomer(
        name: 'Дорж',
        phone: '88112233',
        password: 'secret1',
      );
      expect(await parcels.getByOwner(bat.id), hasLength(1));
      expect(await parcels.getByOwner(dorj.id), isEmpty);
    });

    test('бүтэн урсгал: төлөв бүр түүхэнд огноотой', () async {
      final id = await addParcel();
      var time = now;
      for (final from in ParcelStatus.values) {
        final to = from.next;
        if (to == null) break;
        if (from == ParcelStatus.arrived) {
          await parcels.setWeight(id, weightGrams: 2500, price: 8000);
        }
        time = time.add(const Duration(days: 1));
        await parcels.changeStatus(id, from: from, to: to, now: time);
      }
      final parcel = (await parcels.getById(id))!;
      expect(parcel.status, ParcelStatus.delivered);
      expect(parcel.price, 8000);
      final history = await parcels.getHistory(id);
      expect(history.map((h) => h.status), ParcelStatus.values);
      expect(history.last.changedAt, now.add(const Duration(days: 4)));
    });

    test('түүх бичигдэхгүй бол төлөв ч буцна (transaction)', () async {
      final id = await addParcel();
      // Түүхэнд «arrived» аль хэдийн байвал UNIQUE зөрчигдөнө.
      await db.insert('status_history', {
        'parcel_id': id,
        'status': ParcelStatus.arrived.name,
        'changed_at': now.toIso8601String(),
      });
      await expectLater(
        parcels.changeStatus(id, from: .registered, to: .arrived, now: now),
        throwsA(isA<DatabaseException>()),
      );
      expect((await parcels.getById(id))!.status, ParcelStatus.registered);
    });

    test('«Бүртгүүлсэн»-ээс хойш засах, устгах боломжгүй', () async {
      final id = await addParcel();
      await parcels.changeStatus(id, from: .registered, to: .arrived, now: now);
      await expectLater(
        parcels.updateInfo(id, trackCode: 'NEWCODE123', description: 'x'),
        throwsCargo,
      );
      await expectLater(parcels.delete(id), throwsCargo);
      expect((await parcels.getById(id))!.trackCode, 'ABCD12345');
    });

    test('устгахад түүх нь хамт устна', () async {
      final id = await addParcel();
      await parcels.delete(id);
      expect(await parcels.getById(id), isNull);
      expect(await db.query('status_history'), isEmpty);
    });
  });

  test('санг хаагаад нээхэд өгөгдөл хэвээр', () async {
    final dir = await Directory.systemTemp.createTemp('cargo_test');
    addTearDown(() => dir.delete(recursive: true));
    Future<Database> open() => openAppDatabase(
      factory: databaseFactoryFfi,
      path: '${dir.path}/cargo.db',
    );

    final first = await open();
    await UserDao(first)
        .insertCustomer(name: 'Бат', phone: '99112233', password: 'secret1');
    await first.close();

    final second = await open();
    addTearDown(second.close);
    expect(
      await UserDao(second).findByCredentials('99112233', 'secret1'),
      isNotNull,
    );
    expect(await second.query('users'), hasLength(2)); // админ + Бат
  });
}
