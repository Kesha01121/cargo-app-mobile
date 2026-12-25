import 'package:go_router/go_router.dart';

import '../models/app_user.dart';
import '../models/parcel.dart';
import '../providers/auth_provider.dart';
import '../screens/admin_home_screen.dart';
import '../screens/customer_home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/parcel_detail_screen.dart';
import '../screens/parcel_form_screen.dart';
import '../screens/register_screen.dart';
import '../screens/splash_screen.dart';

/// Замууд. Админы бүх зам /admin-аар эхэлнэ.
class Routes {
  Routes._();

  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const customerHome = '/home';
  static const newParcel = '/home/new';
  static const adminHome = '/admin';

  static String parcel(int id) => '/home/parcel/$id';
  static String editParcel(int id) => '/home/parcel/$id/edit';
}

/// Router-ийн хамгаалалт: [path] руу орж болох бол null, үгүй бол очих ёстой
/// замыг буцаана. Навигац бүрийн өмнө ажилладаг тул хэрэглэгч админы зам руу
/// шууд очсон ч эндээс буцна.
String? redirectFor({
  required AppUser? user,
  required bool isRestoring,
  required String path,
}) {
  if (isRestoring) return path == Routes.splash ? null : Routes.splash;

  final isAuthPage = path == Routes.login || path == Routes.register;
  if (user == null) return isAuthPage ? null : Routes.login;

  final home = user.isAdmin ? Routes.adminHome : Routes.customerHome;
  if (isAuthPage || path == Routes.splash) return home;

  final isAdminPath =
      path == Routes.adminHome || path.startsWith('${Routes.adminHome}/');
  return isAdminPath == user.isAdmin ? null : home;
}

GoRouter createRouter(AuthProvider auth) => GoRouter(
  initialLocation: Routes.splash,
  // auth өөрчлөгдөх бүрд (нэвтрэх, гарах) redirect дахин ажиллана.
  refreshListenable: auth,
  redirect: (context, state) => redirectFor(
    user: auth.user,
    isRestoring: auth.isRestoring,
    path: state.uri.path,
  ),
  routes: [
    GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
    GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
    GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
    GoRoute(
      path: Routes.customerHome,
      builder: (_, _) => const CustomerHomeScreen(),
      routes: [
        GoRoute(path: 'new', builder: (_, _) => const ParcelFormScreen()),
        GoRoute(
          path: 'parcel/:id',
          builder: (_, state) => ParcelDetailScreen(
            parcelId: int.tryParse(state.pathParameters['id']!) ?? 0,
          ),
          routes: [
            GoRoute(
              path: 'edit',
              // Засах ачааг дэлгэрэнгүй дэлгэц extra-аар дамжуулна.
              redirect: (_, state) =>
                  state.extra is Parcel ? null : Routes.customerHome,
              builder: (_, state) =>
                  ParcelFormScreen(parcel: state.extra! as Parcel),
            ),
          ],
        ),
      ],
    ),
    GoRoute(path: Routes.adminHome, builder: (_, _) => const AdminHomeScreen()),
  ],
);
