// main.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:keficura/Providers/Appointment_Provider.dart';
import 'package:keficura/Providers/AuthProvider.dart';
import 'package:keficura/Providers/News_Provider.dart';
import 'package:keficura/Screens/Appointments.dart';
import 'package:keficura/Screens/BookingPage.dart';
import 'package:keficura/Screens/HomePage.dart';
import 'package:keficura/Screens/LoginPage.dart';
import 'package:keficura/Screens/Notifications.dart';
import 'package:keficura/Screens/OfflineAppointment.dart';
import 'package:keficura/Screens/OnlineAppointment.dart';
import 'package:keficura/Screens/Profile.dart';
import 'package:keficura/Screens/SplashPage.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

/// Entry point
void main() {
  runApp(MultiProvider(providers: [
    ChangeNotifierProvider(create: (_) => AuthProvider()),
    ChangeNotifierProvider(create: (_) => AppointmentProvider()),
    ChangeNotifierProvider(create: (_) => NewsProvider()),
  ], child: MyApp()));
}

/// Root widget
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hospital Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.teal),
      initialRoute: '/',
      routes: {
        '/': (_) => SplashPage(),
        '/login': (_) => LoginPage(),
        '/home': (_) => HomePage(),
        '/advanceBooking': (_) => AdvanceBookingPage(),
        '/addOnlineAppointment': (_) => AddOnlineAppointmentPage(),
        '/addOfflineAppointment': (_) => AddOfflineAppointmentPage(),
        '/myAppointments': (_) => MyAppointmentsPage(),
        '/notifications': (_) => NotificationsPage(),
        '/profile': (_) => ProfilePage(),
      },
    );
  }
}





















