import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';

import 'package:management_cabinet_medical_mobile/features/appointment/presentation/pages/appointment_page.dart';
import 'package:management_cabinet_medical_mobile/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:management_cabinet_medical_mobile/features/auth/presentation/pages/inscription_page.dart';
import 'package:management_cabinet_medical_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:management_cabinet_medical_mobile/features/home/presentation/pages/navigation_bar.dart';
import 'package:management_cabinet_medical_mobile/features/patient/presentation/pages/add_patient_page.dart';
import 'package:management_cabinet_medical_mobile/features/patient/presentation/pages/patients_page.dart';

import 'package:management_cabinet_medical_mobile/features/appointment/presentation/providers/appointment_provider.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/presentation/providers/waiting_room_provider.dart';
import 'package:management_cabinet_medical_mobile/features/patient/presentation/providers/patient_provider.dart';
import 'package:management_cabinet_medical_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:management_cabinet_medical_mobile/features/weather/presentation/providers/weather_provider.dart';
import 'package:management_cabinet_medical_mobile/features/auth/presentation/providers/auth_provider.dart';

import 'firebase_options.dart';
import 'core/di/injection_container.dart' as di;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    Firebase.app();
  } catch (_) {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        await Firebase.initializeApp();
      } else {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    } catch (error, stackTrace) {
      final isAlreadyInitialized = error.toString().contains('duplicate-app') ||
          error.toString().contains('already exists');

      if (!isAlreadyInitialized) {
        debugPrint('Firebase initialization failed: $error');
        debugPrintStack(stackTrace: stackTrace);
        runApp(const StartupErrorApp(error: 'Firebase initialization failed'));
        return;
      }
    }
  }

  try {
    await di.init();
  } catch (error, stackTrace) {
    debugPrint('Dependency initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(const StartupErrorApp(error: 'Application setup failed'));
    return;
  }

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider<PatientProviderGlobal>(
        create: (_) => di.sl<PatientProviderGlobal>(),
      ),
      ChangeNotifierProvider<AppointmentProviderGlobal>(
        create: (_) => di.sl<AppointmentProviderGlobal>(),
      ),
      ChangeNotifierProvider<WaitingRoomProviderGlobal>(
        create: (_) => di.sl<WaitingRoomProviderGlobal>(),
      ),
      ChangeNotifierProvider<WeatherProviderGlobal>(
        create: (_) => di.sl<WeatherProviderGlobal>(),
      ),
      ChangeNotifierProvider<AuthProviderGlobal>(
        create: (_) => di.sl<AuthProviderGlobal>(),
      ),
      ChangeNotifierProvider<ProfileProviderGlobal>(
        create: (_) => di.sl<ProfileProviderGlobal>(),
      ),
    ],
    child: const MyApp(),
  ));
}

class StartupErrorApp extends StatelessWidget {
  final String error;

  const StartupErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Unable to start PatientFlow',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(error, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medical Cabinet',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A8A)),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: FirebaseAuth.instance.currentUser == null
          ? const MedicalLoginPage()
          : const AppNavigationBar(),
      routes: {
        '/patients': (context) => const PatientsPage(),
        '/addPatient': (context) => const AddPatientPage(),
        //'/editPatient': (context) => EditPatientPage()
        'signup': (context) => const MedicalSignUpPage(),
        'login': (context) => const MedicalLoginPage(),
        'forgotPWD': (context) => const ForgotPasswordPage(),
        'navigationBar': (context) => const AppNavigationBar(),
        'appointment': (context) => const AppointmentPage()
      },
    );
  }
}
