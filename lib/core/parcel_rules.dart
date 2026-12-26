import '../models/app_user.dart';
import '../models/parcel.dart';
import '../models/parcel_status.dart';
import 'cargo_exception.dart';
import 'config.dart';

bool canView(AppUser user, Parcel parcel) =>
    user.isAdmin || parcel.ownerId == user.id;

bool canModify(AppUser user, Parcel parcel) =>
    parcel.ownerId == user.id && parcel.status == ParcelStatus.registered;

void checkModify(AppUser user, Parcel parcel) {
  if (!canModify(user, parcel)) {
    throw const CargoException(
      'Зөвхөн өөрийн, «Бүртгүүлсэн» төлөвтэй ачааг засаж, устгана',
    );
  }
}

void checkWeigh(AppUser user, Parcel parcel, int weightGrams) {
  checkAdmin(user);
  if (parcel.status != ParcelStatus.arrived) {
    throw const CargoException('Жинг зөвхөн «Агуулахад ирсэн» төлөвт бүртгэнэ');
  }
  if (weightGrams <= 0 || weightGrams > AppConfig.maxWeightGrams) {
    throw const CargoException('Жин 0-ээс их, 1000 кг хүртэл байна');
  }
}

void checkTransition(AppUser user, Parcel parcel, ParcelStatus to) {
  checkAdmin(user);
  if (parcel.status.next != to) {
    throw CargoException(
      '«${parcel.status.label}» төлөвөөс «${to.label}» руу шилжих боломжгүй',
    );
  }
  if (to == ParcelStatus.inTransit && parcel.weightGrams == null) {
    throw const CargoException('Эхлээд ачааны жинг бүртгэнэ үү');
  }
}

void checkAdmin(AppUser user) {
  if (!user.isAdmin) {
    throw const CargoException('Энэ үйлдлийг зөвхөн админ хийнэ');
  }
}
