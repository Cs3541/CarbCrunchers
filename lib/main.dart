
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';


import 'Presenters/AuthPresenter.dart';
import 'views/auth_gate.dart';
import 'firebase_options.dart';


import 'package:firebase_auth/firebase_auth.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();


  String? startupError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error, stackTrace) {
    startupError = 'Firebase initialization failed: $error';
    debugPrint('$startupError\n$stackTrace');
  }


  if (startupError == null) {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (error, stackTrace) {
      startupError = 'Signing out during startup failed: $error';
      debugPrint('$startupError\n$stackTrace');
    }
  }


  runApp(MyApp(startupError: startupError));
}


class MyApp extends StatelessWidget {
  const MyApp({this.startupError, super.key});


  final String? startupError;


  @override
  Widget build(BuildContext context) {
    final Widget home;
    if (startupError != null) {
      home = _StartupErrorScreen(error: startupError!);
    } else {
      final authPresenter = AuthPresenter();
      home = AuthGate(
        authStateChanges: authPresenter.authStateChanges(),
        initialUser: authPresenter.currentUser,
      );
    }


    return MaterialApp(
      title: 'Carb Crunchers',
      theme: ThemeData(primaryColor: const Color.fromARGB(255, 248, 76, 2)),
      home: home,
    );
  }
}


class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.error});


  final String error;


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7E7CE),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Color(0xFFB42318),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Carb Crunchers could not start.',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                SelectableText(error, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


