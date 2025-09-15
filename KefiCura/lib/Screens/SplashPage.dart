import 'dart:async';

import 'package:flutter/material.dart';
import 'package:keficura/Providers/AuthProvider.dart' show AuthProvider;
import 'package:provider/provider.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({Key? key}) : super(key: key);

  @override
  SplashPageState createState() => SplashPageState();
}

class SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();
    _timer = Timer(const Duration(seconds: 3), () {
      // Check login state.
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (!authProvider.isAuthenticated) {
        Navigator.of(context).pushReplacementNamed('/login');
      } else {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor: Colors.teal.shade800,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Image.asset('Assets/Images/logo-Kefi_Cura.png', width: 120, height: 120),
            const SizedBox(height: 24),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Kefi', style: TextStyle(fontSize: 25, color: Colors.blue.shade900)),
              Text('Cura', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600, color: Colors.orange.shade900)),
            ]),
            const SizedBox(height: 16),
            Text(
              'Hospital Management System',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, color: Colors.blue.shade900),
            ),
          ]),
        ),
      ),
    );
  }
}