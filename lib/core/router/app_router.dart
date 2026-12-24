import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/dashboard/presentation/admin_home_page.dart';
import '../../features/auth/data/auth_controller.dart';
import '../../features/auth/presentation/forgot_password_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/auth/presentation/reset_password_page.dart';
import '../../features/auth/presentation/splash_page.dart';
import '../../features/cart/presentation/cart_page.dart';
import '../../features/dashboard/presentation/home_page.dart';
import '../../features/products/presentation/product_detail_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final path = state.matchedLocation;
      final isPublic = path.startsWith('/login');
      String? goTo(String target) => path == target ? null : target;

      if (auth.loading) return goTo('/splash');
      if (!auth.loggedIn) return isPublic ? null : '/login';
      if (auth.recovering) return goTo('/reset-password');
      if (auth.role == null) return goTo('/splash');

      final isAdmin = auth.role == 'admin';
      final home = isAdmin ? '/admin' : '/home';
      if (isPublic || path == '/splash' || path == '/reset-password') {
        return home;
      }
      if (path.startsWith('/admin') && !isAdmin) return home;
      if (path == '/home' && isAdmin) return home;
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginPage(),
        routes: [
          GoRoute(path: 'register', builder: (_, _) => const RegisterPage()),
          GoRoute(path: 'forgot', builder: (_, _) => const ForgotPasswordPage()),
        ],
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, _) => const ResetPasswordPage(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const HomePage(),
        routes: [
          GoRoute(
            path: 'product/:id',
            builder: (_, state) =>
                ProductDetailPage(id: state.pathParameters['id']!),
          ),
          GoRoute(path: 'cart', builder: (_, _) => const CartPage()),
        ],
      ),
      GoRoute(path: '/admin', builder: (_, _) => const AdminHomePage()),
    ],
  );
});
