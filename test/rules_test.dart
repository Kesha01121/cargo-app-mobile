import 'package:cargo/core/cargo_exception.dart';
import 'package:cargo/core/code39.dart';
import 'package:cargo/core/config.dart';
import 'package:cargo/core/parcel_rules.dart';
import 'package:cargo/core/password_hasher.dart';
import 'package:cargo/core/price.dart';
import 'package:cargo/core/validators.dart';
import 'package:cargo/models/app_user.dart';
import 'package:cargo/models/parcel.dart';
import 'package:cargo/models/parcel_status.dart';
import 'package:flutter_test/flutter_test.dart';

const admin = AppUser(id: 1, name: 'Админ', phone: '99000000', role: .admin);
const bat = AppUser(id: 2, name: 'Бат', phone: '99112233', role: .customer);
const dorj = AppUser(id: 3, name: 'Дорж', phone: '88112233', role: .customer);

/// Батын ачаа.
Parcel parcel(ParcelStatus status, {int? weightGrams}) => Parcel(
  id: 10,
  ownerId: bat.id,
  trackCode: 'ABCD12345',
  description: 'Гутал',
  status: status,
  weightGrams: weightGrams,
  createdAt: DateTime(2026, 12, 26),
);

final throwsCargo = throwsA(isA<CargoException>());

void main() {
  group('Үнэ', () {
    test('даалгаврын жишээнүүд (тариф 2500₮)', () {
      expect(calculatePrice(2500, tariffPerKg: 2500), 6250);
      expect(calculatePrice(1234, tariffPerKg: 2500), 3085);
      expect(calculatePrice(500, tariffPerKg: 2500), 3000);
    });

    test('бүхэл төгрөгт дугуйлна', () {
      expect(calculatePrice(1001, tariffPerKg: 3200), 3203); // 3203.2
      expect(calculatePrice(1002, tariffPerKg: 3200), 3206); // 3206.4
      expect(calculatePrice(1003, tariffPerKg: 3200), 3210); // 3209.6
    });

    test('тариф оюутны кодын сүүлийн цифрээс', () {
      expect(AppConfig.tariffFor('XX7'), 3200);
      expect(AppConfig.tariffFor('XX0'), 2500);
    });
  });

  group('Validator', () {
    test('утас', () {
      expect(validatePhone('99112233'), isNull);
      expect(validatePhone('60000000'), isNull);
      for (final bad in ['', '59112233', '9911223', '991122334', '9911a233']) {
        expect(validatePhone(bad), isNotNull, reason: bad);
      }
    });

    test('нууц үг хамгийн багадаа 6 тэмдэгт', () {
      expect(validatePassword('12345'), isNotNull);
      expect(validatePassword('123456'), isNull);
    });

    test('трак код', () {
      expect(validateTrackCode('abcd1234'), isNull);
      expect(validateTrackCode('A' * 20), isNull);
      for (final bad in ['ABC1234', 'A' * 21, 'ABCD-1234', 'АБВГ12345', '']) {
        expect(validateTrackCode(bad), isNotNull, reason: bad);
      }
      expect(normalizeTrackCode(' abcd1234 '), 'ABCD1234');
    });

    test('жин', () {
      expect(parseWeightGrams('1.234'), 1234);
      expect(parseWeightGrams('2,5'), 2500);
      expect(validateWeight('0.001'), isNull);
      expect(validateWeight('1000'), isNull);
      for (final bad in ['', '0', '-1', '1000.001', 'abc', '1.2345']) {
        expect(validateWeight(bad), isNotNull, reason: bad);
      }
    });
  });

  group('Төлөвийн дүрэм', () {
    test('зөвхөн яг дараагийн шат руу шилжинэ', () {
      for (final from in ParcelStatus.values) {
        for (final to in ParcelStatus.values) {
          void check() =>
              checkTransition(admin, parcel(from, weightGrams: 1000), to);
          final allowed = to.index == from.index + 1;
          expect(
            check,
            allowed ? returnsNormally : throwsCargo,
            reason: '$from → $to',
          );
        }
      }
    });

    test('жингүй ачааг тээвэрлэлтэд гаргахгүй', () {
      expect(
        () => checkTransition(admin, parcel(.arrived), .inTransit),
        throwsCargo,
      );
    });

    test('жинг зөвхөн «Агуулахад ирсэн» төлөвт, хязгаарт нь бүртгэнэ', () {
      for (final status in ParcelStatus.values) {
        expect(
          () => checkWeigh(admin, parcel(status), 2500),
          status == ParcelStatus.arrived ? returnsNormally : throwsCargo,
          reason: '$status',
        );
      }
      expect(() => checkWeigh(admin, parcel(.arrived), 0), throwsCargo);
      expect(() => checkWeigh(admin, parcel(.arrived), 1000001), throwsCargo);
    });
  });

  group('Эрх', () {
    test('хэрэглэгч зөвхөн өөрийн, админ бүх ачааг харна', () {
      expect(canView(bat, parcel(.registered)), isTrue);
      expect(canView(dorj, parcel(.registered)), isFalse);
      expect(canView(admin, parcel(.registered)), isTrue);
    });

    test('засах, устгах: зөвхөн эзэн, зөвхөн «Бүртгүүлсэн»', () {
      expect(canModify(bat, parcel(.registered)), isTrue);
      expect(canModify(bat, parcel(.arrived)), isFalse);
      expect(canModify(dorj, parcel(.registered)), isFalse);
      expect(canModify(admin, parcel(.registered)), isFalse);
      expect(() => checkModify(bat, parcel(.arrived)), throwsCargo);
      expect(() => checkModify(dorj, parcel(.registered)), throwsCargo);
      expect(() => checkModify(bat, parcel(.registered)), returnsNormally);
    });

    test('хэрэглэгч жин, төлөв өөрчилж чадахгүй', () {
      expect(() => checkWeigh(bat, parcel(.arrived), 1000), throwsCargo);
      expect(
        () => checkTransition(bat, parcel(.registered), .arrived),
        throwsCargo,
      );
    });
  });

  group('Нууц үгийн hash', () {
    test('PBKDF2-HMAC-SHA256-ийн жишиг утга', () {
      // password="password", salt="salt", 2 давталт
      expect(
        hashPassword('password', 'c2FsdA==', iterations: 2),
        'rk0Mla9rRtMtCt/5KPBt0CowP47zwlHf1uLYWpVHTEM=',
      );
    });

    test('буруу нууц үг таарахгүй, salt бүр өөр', () {
      final salt = newSalt();
      final hash = hashPassword('secret1', salt);
      expect(hashPassword('secret1', salt), hash);
      expect(hashPassword('secret2', salt), isNot(hash));
      expect(newSalt(), isNot(salt));
    });
  });

  test('Code 39: тэмдэгт бүр 9 зураас, хооронд нь зай', () {
    expect(code39Bars('A'), [
      ...[1, 2, 1, 1, 2, 1, 2, 1, 1], 1, // *
      ...[2, 1, 1, 1, 1, 2, 1, 1, 2], 1, // A
      ...[1, 2, 1, 1, 2, 1, 2, 1, 1], // *
    ]);
    expect(() => code39Bars('аб'), throwsArgumentError);
  });
}
