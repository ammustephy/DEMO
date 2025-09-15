import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keficura_demo/Demo/Screens.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => HospitalDataProvider()),
        ChangeNotifierProvider(create: (_) => AppointmentProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

// ------------------------ MyApp + Biometric Logic ------------------------
class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

final navigatorKey = GlobalKey<NavigatorState>();

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  DateTime? _backgroundedAt;
  static const inactivityTimeoutSeconds = 90;
  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<AuthProvider>().tryAutoLogin();
      if (context.read<AuthProvider>().isLoggedIn) {
        // Load profile on startup
        await context.read<ProfileProvider>().loadProfile();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Lifecycle changes for biometric auth on resume after inactivity
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    final auth = context.read<AuthProvider>();
    if (state == AppLifecycleState.paused) {
      _backgroundedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      if (_backgroundedAt != null &&
          auth.isLoggedIn &&
          DateTime.now().difference(_backgroundedAt!).inSeconds >= inactivityTimeoutSeconds) {
        final didAuth = await _tryBiometricAuth();
        if (!didAuth) {
          // Biometric failed - force logout
          await auth.logout();
          navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (r) => false);
        }
      }
    }
  }

  Future<bool> _tryBiometricAuth() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics || await _localAuth.isDeviceSupported();
      if (!canCheck) return false;
      return await _localAuth.authenticate(
        localizedReason: 'Please authenticate to continue',
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Kefi Cura Hospital',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashPage(),
        '/login': (_) => const LoginPage(),
        '/home': (_) => const HomePage(),
        '/advance_booking': (_) => const AdvanceBookingPage(),
        '/online_appointment': (_) => const OnlineAppointmentsListPage(),
        '/offline_appointment': (_) => const OfflineAppointmentsListPage(),
        '/my_appointments': (_) => const MyAppointmentsPage(),
        '/notifications': (_) => const NotificationsPage(),
        '/profile': (_) => const ProfilePage(),
        '/active_medicines': (_) => const ActiveMedicinesPage(),
        '/medical_reports': (_) => const MedicalReportsPage(),
        '/lab_reports': (_) => const LabReportsPage(),
        '/radiology_reports': (_) => const RadiologyReportsPage(),
        '/prescriptions': (_) => const PrescriptionsPage(),
        '/bill_view': (_) => const BillViewPage(),
        '/discharge_summary': (_) => const DischargeSummaryPage(),
      },
    );
  }
}