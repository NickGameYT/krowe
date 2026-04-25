import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'data/gemini_capsule_service.dart';
import 'presentation/theme/krowe_theme.dart';
import 'firebase_options.dart';
import 'presentation/screens/welcome/welcome_page.dart';
import 'presentation/screens/app/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GeminiCapsuleService.preloadApiKeysFromAsset();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Supabase.initialize(
    url: 'https://wezctzqwoegbcfhvkxzy.supabase.co',
    anonKey: 'sb_publishable_azLeyotMSxGd-z8KOI6CGQ_SgnMNhz4',
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'krowe',
      debugShowCheckedModeBanner: false,
      theme: KroweTheme.themeData(context),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const WelcomePage();
        }

        return const MainShell();
      },
    );
  }
}

