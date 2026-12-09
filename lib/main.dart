import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathway/Screens/Login_screeen.dart';
import 'package:pathway/firebase_options.dart';
import 'screens/splash_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/coursedetails_screen.dart';
import 'screens/otp_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/setting_screen.dart';
import 'screens/my_courses_screen.dart';
import 'screens/videoPlayer_screen.dart';
import 'screens/search_screen.dart';
import 'screens/forget_password_screen.dart';
import 'screens/notifications_screen.dart';
import 'theme/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'LearnSphere',
      theme: lightTheme,
     // darkTheme: darkTheme,
      themeMode: themeMode,
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignUpScreen(),
        '/home': (context) => const HomeScreen(),
        '/course_details': (context) => CourseDetailsScreen(
          courseId: ModalRoute.of(context)?.settings.arguments as String,
        ),
        '/profile': (context) => ProfileScreen(
          userId: ModalRoute.of(context)?.settings.arguments as String? ?? '',
        ),
        '/settings': (context) => const SettingScreen(),
        '/mycourses': (context) => const MyCoursesScreen(),
        '/video': (context) => const VideoPlayerScreen(title: 'Sample Lesson'),
        '/search': (context) => const SearchScreen(),
        '/notifications': (context) => const NotificationsScreen(),
        '/forgetPassword': (context) => const ForgetPasswordScreen(),
      },
    );
  }
}