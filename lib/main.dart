import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/calendar/presentation/screens/calendar_screen.dart';
import 'features/calendar/presentation/providers/calendar_provider.dart';
import 'features/room/presentation/providers/room_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ko', null);

  // Firebase + Hive 초기화: 실패해도 앱이 뜨도록 try-catch 처리
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }

  await Hive.initFlutter();
  await Future.wait([
    Hive.openBox(AppConstants.eventsBox),
    Hive.openBox(AppConstants.categoriesBox),
    Hive.openBox(AppConstants.userBox),
  ]);

  runApp(const ProviderScope(child: SyncScheduleApp()));
}

class SyncScheduleApp extends ConsumerWidget {
  const SyncScheduleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateProvider);

    // 로그아웃 또는 계정 전환 시 캐시 초기화
    ref.listen<AsyncValue<User?>>(authStateProvider, (prev, next) {
      final prevUid = prev?.value?.uid;
      final nextUid = next.value?.uid;
      if (prevUid != null && prevUid != nextUid) {
        Hive.box(AppConstants.eventsBox).clear();
        Hive.box(AppConstants.categoriesBox).clear();
        ref.invalidate(eventsStreamProvider);
        ref.invalidate(categoriesStreamProvider);
        ref.invalidate(myRoomsProvider);
      }
    });

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: authAsync.when(
        loading: () => const _SplashScreen(),
        error: (e, st) {
          debugPrint('Auth error: $e\n$st');
          return const LoginScreen();
        },
        data: (user) => user == null ? const LoginScreen() : const _AuthenticatedApp(),
      ),
    );
  }
}

class _AuthenticatedApp extends ConsumerWidget {
  const _AuthenticatedApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authStateProvider, (_, next) {
      if (next.value != null) {
        ref.read(categoryNotifierProvider.notifier).initDefaults();
      }
    });
    return const CalendarScreen();
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_month, size: 64, color: AppTheme.primary),
            SizedBox(height: 16),
            CircularProgressIndicator(color: AppTheme.primary),
          ],
        ),
      ),
    );
  }
}
