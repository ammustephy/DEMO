

import 'package:http/http.dart' as http;
import 'dart:convert';

class LoginResult {
  final String token;
  LoginResult(this.token);
}

Future<Map<String, dynamic>> login({required String uid, required String mobile}) async {

  final uri = Uri.parse('http://10.0.2.2:8000/api/auth/login/'); //Emulator
  // final uri = Uri.parse('http://192.168.243.250:8000/api/auth/login/'); //phone
  final resp = await http.post(
    uri,
    headers: {'Content-Type': 'application/json' , 'Host': '127.0.0.1'},
    body: jsonEncode({'username': uid, 'password': mobile}),
  );

  print('Data ${resp.body}');

  if (resp.statusCode == 200) {
    return jsonDecode(resp.body);
  } else {
    throw Exception('Error ${resp.statusCode}: ${resp.body}');
  }
}



// final resp = await http.get(Uri.parse('http://127.0.0.1:8000/api/auth/login/'));


// pubspec.yaml additions (add assets and dependencies):
// dependencies:
//   flutter:
//     sdk: flutter
//   provider: ^6.0.5
//   http: ^0.13.5
//   flutter_secure_storage: ^8.0.0
//   intl: ^0.18.1
//   local_auth: ^2.1.6
//
// assets:
//   - assets/logo.png
//   - assets/advance_booking.png
//   - assets/my_appointments.png
//   - assets/active_medicines.png
//   - assets/medical_reports.png
//   - assets/lab_reports.png
//   - assets/radiology_reports.png
//   - assets/prescriptions.png
//   - assets/bill_view.png
//   - assets/discharge_summary.png
//
// Please add your images into assets/ folder accordingly.
//
// import 'dart:async';
// import 'dart:convert';
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:intl/intl.dart';
// import 'package:local_auth/local_auth.dart';
// import 'package:provider/provider.dart';
// import 'package:http/http.dart' as http;
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
//
// void main() {
//   WidgetsFlutterBinding.ensureInitialized();
//   runApp(
//     MultiProvider(
//       providers: [
//         ChangeNotifierProvider(create: (_) => AuthProvider()),
//         ChangeNotifierProvider(create: (_) => AppointmentProvider()),
//         ChangeNotifierProvider(create: (_) => NewsProvider()),
//       ],
//       child: const HospitalManagementApp(),
//     ),
//   );
// }
//
// class HospitalManagementApp extends StatelessWidget {
//   const HospitalManagementApp({Key? key}) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'Hospital Management',
//       debugShowCheckedModeBanner: false,
//       theme: ThemeData(primarySwatch: Colors.teal),
//       home: const AuthHandler(),
//       routes: {
//         '/splash': (_) => const SplashPage(),
//         '/login': (_) => const LoginPage(),
//         '/home': (_) => const HomePage(),
//         '/advance-booking': (_) => const AdvanceBookingPage(),
//         '/add-online-appointment': (_) => const AddOnlineAppointmentPage(),
//         '/add-offline-appointment': (_) => const AddOfflineAppointmentPage(),
//         '/my-appointments': (_) => const MyAppointmentsPage(),
//         '/notifications': (_) => const NotificationsPage(),
//         '/profile': (_) => const ProfilePage(),
//       },
//     );
//   }
// }
//
