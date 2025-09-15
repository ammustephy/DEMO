// pubspec.yaml dependencies (be sure to add):
// provider: ^6.0.5
// flutter_secure_storage: ^8.0.0
// local_auth: ^2.1.6
// carousel_slider: ^4.2.1
// image_picker: ^0.8.7+4
// intl: ^0.18.0

// Also add assets/icons to your project for icons if you want custom ones, here we use Material icons.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:intl/intl.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:image_picker/image_picker.dart';



// ----------------------- PROVIDERS -----------------------

// AUTH Provider for login/logout + storing credentials securely
class AuthProvider extends ChangeNotifier {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  bool _isLoggedIn = false;
  String? _userId, _password;

  bool get isLoggedIn => _isLoggedIn;
  String? get userId => _userId;

  Future<void> tryAutoLogin() async {
    final uid = await _storage.read(key: 'userId');
    final pw = await _storage.read(key: 'password');
    if (uid != null && pw != null) {
      _userId = uid;
      _password = pw;
      _isLoggedIn = true;
      notifyListeners();
    }
  }

  Future<bool> login(String userId, String password) async {
    // Here you should connect to real backend.
    await Future.delayed(const Duration(seconds: 1));
    if (userId.isNotEmpty && password == 'password123') {
      _userId = userId;
      _password = password;
      _isLoggedIn = true;
      await _storage.write(key: 'userId', value: userId);
      await _storage.write(key: 'password', value: password);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    _isLoggedIn = false;
    _userId = null;
    _password = null;
    await _storage.deleteAll();
    notifyListeners();
  }

  Future<bool> authenticateWithPassword(String password) async {
    return password == _password;
  }
}

// Hospital static data provider (departments, slots, news, etc.)
class HospitalDataProvider extends ChangeNotifier {
  final List<String> news = [
    'COVID-19 vaccination ongoing',
    'New MRI machine installed',
    'Health checkup camp on Sunday',
    'Flu season precautions',
    'New specialist doctors joined',
  ];

  final List<String> departments = [
    'General Medicine',
    'Cardiology',
    'Orthopedics',
    'Neurology',
    'Physiotherapy',
  ];

  final Map<String, List<String>> slots = {
    'General Medicine': ['09:00 AM', '10:00 AM', '11:00 AM', '05:00 PM'],
    'Cardiology': ['09:30 AM', '11:30 AM', '04:00 PM'],
    'Orthopedics': ['10:00 AM', '12:00 PM', '03:00 PM'],
    'Neurology': ['09:00 AM', '11:00 AM', '02:00 PM'],
    'Physiotherapy': ['08:00 AM', '01:00 PM', '04:00 PM'],
  };

  List<String> getSlotsForDepartment(String dept) => slots[dept] ?? [];
}

// Appointment Provider: manages advance booking and confirmed appointments
class AppointmentProvider extends ChangeNotifier {
  DateTime? selectedDate;
  String? selectedDepartment;
  String? selectedSlot;

  Appointment? activeAppointment;

  final List<Appointment> onlineAppointments = [];
  final List<Appointment> offlineAppointments = [];

  void updateAdvanceBooking(DateTime date, String department, String slot) {
    selectedDate = date;
    selectedDepartment = department;
    selectedSlot = slot;
    notifyListeners();
  }

  void addAppointment(Appointment appointment) {
    if (appointment.isOnline) {
      onlineAppointments.add(appointment);
    } else {
      offlineAppointments.add(appointment);
    }
    activeAppointment = appointment;
    notifyListeners();
  }

  void clearActiveAppointment() {
    activeAppointment = null;
    notifyListeners();
  }
}

// Profile Provider: manages profile info saved securely
class ProfileProvider extends ChangeNotifier {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? name;
  DateTime? dob;
  String? phone;
  String? photoPath; // local file path to uploaded photo

  final ImagePicker _picker = ImagePicker();

  Future<void> loadProfile() async {
    name = await _storage.read(key: 'profile_name');
    final dobString = await _storage.read(key: 'profile_dob');
    phone = await _storage.read(key: 'profile_phone');
    photoPath = await _storage.read(key: 'profile_photo');
    if (dobString != null) {
      dob = DateTime.tryParse(dobString);
    }
    notifyListeners();
  }

  Future<void> saveProfile({required String name, DateTime? dob, String? phone, String? photoPath}) async {
    this.name = name;
    this.dob = dob;
    this.phone = phone;
    this.photoPath = photoPath;

    await _storage.write(key: 'profile_name', value: name);
    await _storage.write(key: 'profile_dob', value: dob?.toIso8601String());
    await _storage.write(key: 'profile_phone', value: phone);
    if (photoPath != null) {
      await _storage.write(key: 'profile_photo', value: photoPath);
    }

    notifyListeners();
  }

  Future<void> uploadPhoto(BuildContext context) async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 600);
    if (picked != null) {
      photoPath = picked.path;
      await _storage.write(key: 'profile_photo', value: photoPath);
      notifyListeners();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo updated')));
    }
  }
}

// ------------------------- MODELS -------------------------
class Appointment {
  final DateTime date;
  final String department;
  final String slot;
  final bool isOnline;

  Appointment({
    required this.date,
    required this.department,
    required this.slot,
    required this.isOnline,
  });
}

//----------------------- UI PAGES -----------------------------

// Splash Page with logo & animated text
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}
class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this,duration: const Duration(seconds: 2));
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeInOut);
    _animationController.repeat(reverse:true);

    Timer(const Duration(seconds: 3), _checkLogin);
  }

  void _checkLogin() async {
    final auth = context.read<AuthProvider>();
    await auth.tryAutoLogin();
    if(auth.isLoggedIn){
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final logoSize = MediaQuery.of(context).size.width * 0.4;
    return Scaffold(
      backgroundColor: Colors.indigo.shade50,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/logo-Kefi_Cura.png',height: 100,width: 100,),
            // Icon(Icons.local_hospital_rounded, size: logoSize, color: Colors.indigo.shade700),
            const SizedBox(height: 24),
            FadeTransition(
              opacity: _fadeAnimation,
              child: RichText(
                text: TextSpan(
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, letterSpacing: 1.2, color: Colors.indigo.shade900),
                  children: [
                    const TextSpan(text: 'Kefi'),
                    TextSpan(text: ' Cura', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade900)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Login Page: uid, password, forgot pass, logo top, appname bottom
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _uidController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  String? _error;
  bool _passwordVisible = false;

  @override
  void dispose() {
    _uidController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      final success = await auth.login(
        _uidController.text.trim(),
        _passwordController.text,
      );
      if (success) {
        await context.read<ProfileProvider>().loadProfile();
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      } else {
        setState(() {
          _error = 'Invalid credentials. Hint: password123';
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Network error. Please try again.';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final logoHeight = MediaQuery.of(context).size.height * 0.18;

    return Scaffold(
      backgroundColor: Colors.indigo[50],
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Upper scrollable form area
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 400, // max width on large screens
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          SizedBox(height: logoHeight * 0.3),
                          TextFormField(
                            controller: _uidController,
                            keyboardType: TextInputType.text,
                            decoration: InputDecoration(
                              hintText: 'User ID / UID',
                              prefixIcon: const Icon(Icons.person_outline),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Enter User ID' : null,
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: !_passwordVisible,
                            decoration: InputDecoration(
                              hintText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _passwordVisible ? Icons.visibility : Icons.visibility_off,
                                ),
                                onPressed: () => setState(() {
                                  _passwordVisible = !_passwordVisible;
                                }),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            validator: (v) =>
                            v == null || v.isEmpty ? 'Enter Password' : null,
                          ),
                          if (_error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: Colors.redAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Forgot Password clicked")),
                              ),
                              child: const Text(
                                'Forgot Password?',
                                style: TextStyle(decoration: TextDecoration.underline),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _loading ? null : _onLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.indigo.shade900, // ⚠️ Correct usage
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: _loading
                                  ? const SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                                  : const Text('Login', style: TextStyle(fontSize: 20,color: Colors.white)),
                            ),

                          ),
                          SizedBox(height: logoHeight * 0.6), // Keep vertical space for visual balance
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Footer at bottom center
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/logo-Kefi_Cura.png',
                    height: 50,
                    width: 50,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Kefi',
                    style: TextStyle(
                      // fontWeight: FontWeight.w700,
                      fontSize: 22,
                      color: Colors.indigo.shade900.withOpacity(0.6),
                      letterSpacing: 1.1,
                    ),
                  ),
                  Text(
                    'Cura',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 22,
                      color: Colors.orange.shade900.withOpacity(0.6),
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//       ),
//     );
//   }
// }

//------------------------- HOME PAGE -----------------------------
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {

  int _selectedNavIndex = 0;

  static const List<_CardInfo> cardsData = [
    _CardInfo('Advance Booking', Icons.calendar_today, '/advance_booking'),
    _CardInfo('My Appointments', Icons.list_alt, '/my_appointments'),
    _CardInfo('Active Medicines', Icons.medical_services, '/active_medicines'),
    _CardInfo('Medical Reports', Icons.article, '/medical_reports'),
    _CardInfo('Lab Reports', Icons.biotech, '/lab_reports'),
    _CardInfo('Radiology Reports', Icons.camera_alt, '/radiology_reports'),
    _CardInfo('Prescriptions', Icons.description, '/prescriptions'),
    _CardInfo('Bill View', Icons.receipt_long, '/bill_view'),
    _CardInfo('Discharge Summary', Icons.assignment_turned_in, '/discharge_summary'),
  ];

  void onFabNav(int index) {
    switch(index){
      case 0: return; // Home, do nothing
      case 1:
        Navigator.pushNamed(context, '/notifications');
        break;
      case 2:
        Navigator.pushNamed(context, '/my_appointments');
        break;
      case 3:
        Navigator.pushNamed(context, '/profile');
        break;
    }
    setState(() => _selectedNavIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final hospitalData = context.watch<HospitalDataProvider>();
    final appointmentProvider = context.watch<AppointmentProvider>();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 100,
        backgroundColor: Colors.indigo.shade700,
        title: Row(
          children: [
            Expanded(
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search',
                  prefixIcon: const Icon(Icons.search),
                  fillColor: Colors.white,
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              icon: const Icon(Icons.switch_account, color: Colors.white),
              tooltip: 'Switch Account',
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Switch account clicked'))),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child:
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CarouselSlider.builder(
                itemCount: hospitalData.news.length,
                itemBuilder: (context, idx, _) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.indigo.shade400, Colors.indigo.shade200],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(
                      color: Colors.indigo.shade300.withOpacity(0.7),
                      offset: const Offset(0, 4),
                      blurRadius: 8,
                    )],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      hospitalData.news[idx],
                      style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                          fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                options: CarouselOptions(
                  height: 140,
                  enlargeCenterPage: true,
                  autoPlay: true,
                  viewportFraction: 0.85,
                  autoPlayInterval: const Duration(seconds: 4),
                ),
              ),

              const SizedBox(height: 20),

              if (appointmentProvider.activeAppointment != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.red.shade400),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_active, color: Colors.red, size: 32),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Active Appointment: ${appointmentProvider.activeAppointment!.department} - ${appointmentProvider.activeAppointment!.slot} on ${DateFormat('dd MMM yyyy').format(appointmentProvider.activeAppointment!.date)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                        ),
                      ),
                      IconButton(
                        onPressed: () => appointmentProvider.clearActiveAppointment(),
                        icon: const Icon(Icons.close, color: Colors.red),
                      )
                    ],
                  ),
                ),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cardsData.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, mainAxisExtent: 130, mainAxisSpacing: 16, crossAxisSpacing: 12),
                itemBuilder: (context, idx) {
                  final card = cardsData[idx];
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => Navigator.pushNamed(context, card.route),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                          Colors.indigo.shade50,
                          Colors.indigo.shade100.withOpacity(0.7),
                        ], begin: Alignment.topLeft, end: Alignment.bottomRight),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.indigo.shade100.withOpacity(0.8),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          )
                        ],
                        borderRadius: BorderRadius.circular(18),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(card.icon, size: 44, color: Colors.indigo.shade700),
                          const SizedBox(height: 12),
                          Text(
                            card.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.indigo.shade900,
                              fontSize: 13.5,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          )
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),

      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.indigo.shade700,
        tooltip: 'Home',
        onPressed: () => onFabNav(0),
        child: const Icon(Icons.home),
      ),
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              icon: Icon(Icons.home, color: _selectedNavIndex == 0 ? Colors.indigo.shade700 : Colors.grey),
              onPressed: () => onFabNav(0),
            ),
            IconButton(
              icon: Icon(Icons.notifications, color: _selectedNavIndex == 1 ? Colors.indigo.shade700 : Colors.grey),
              onPressed: () => onFabNav(1),
            ),
            const SizedBox(width: 48), // Spacer for FAB
            IconButton(
              icon: Icon(Icons.calendar_today, color: _selectedNavIndex == 2 ? Colors.indigo.shade700 : Colors.grey),
              onPressed: () => onFabNav(2),
            ),
            IconButton(
              icon: Icon(Icons.person_outline, color: _selectedNavIndex == 3 ? Colors.indigo.shade700 : Colors.grey),
              onPressed: () => onFabNav(3),
            ),
          ],
        ),
      ),
    );
  }
}
class _CardInfo {
  final String title;
  final IconData icon;
  final String route;
  const _CardInfo(this.title, this.icon, this.route);
}

// -------------------- ADVANCE BOOKING PAGE -------------------

class AdvanceBookingPage extends StatefulWidget {
  const AdvanceBookingPage({super.key});
  @override
  State<AdvanceBookingPage> createState() => _AdvanceBookingPageState();
}
class _AdvanceBookingPageState extends State<AdvanceBookingPage> {
  DateTime? _selectedDate;
  String? _selectedDepartment;
  String? _selectedSlot;
  List<String> _availableSlots = [];

  @override
  void initState() {
    super.initState();
    final hospitalData = context.read<HospitalDataProvider>();
    _selectedDepartment = hospitalData.departments.isNotEmpty ? hospitalData.departments.first : null;
    _availableSlots = hospitalData.getSlotsForDepartment(_selectedDepartment ?? '') ;
    _selectedSlot = _availableSlots.isNotEmpty ? _availableSlots.first : null;
    _selectedDate = DateTime.now();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if(picked != null){
      setState(() { _selectedDate = picked; });
    }
  }

  void _onDepartmentChanged(String? dept) {
    if(dept == null) return;
    final hospitalData = context.read<HospitalDataProvider>();
    final slots = hospitalData.getSlotsForDepartment(dept);
    setState(() {
      _selectedDepartment = dept;
      _availableSlots = slots;
      _selectedSlot = slots.isNotEmpty ? slots.first : null;
    });
  }

  void _confirmBooking() {
    if(_selectedDate == null || _selectedDepartment == null || _selectedSlot == null){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select date, department and slot')));
      return;
    }

    showModalBottomSheet(
        context: context,
        builder: (context) => SizedBox(
          height: 180,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Choose Appointment Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
              ListTile(
                leading: const Icon(Icons.online_prediction),
                title: const Text('Online Appointment'),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed('/online_appointment', arguments: Appointment(
                    date: _selectedDate!,
                    department: _selectedDepartment!,
                    slot: _selectedSlot!,
                    isOnline: true,
                  ));
                },
              ),
              ListTile(
                leading: const Icon(Icons.local_hospital_outlined),
                title: const Text('Offline Appointment'),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed('/offline_appointment', arguments: Appointment(
                    date: _selectedDate!,
                    department: _selectedDepartment!,
                    slot: _selectedSlot!,
                    isOnline: false,
                  ));
                },
              ),
            ],
          ),
        )
    );
  }

  @override
  Widget build(BuildContext context) {
    final deptList = context.watch<HospitalDataProvider>().departments;
    final String dateText = _selectedDate == null? 'Select date': DateFormat('dd MMM yyyy').format(_selectedDate!);

    return Scaffold(
      appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          toolbarHeight: 100,
          backgroundColor: Colors.indigo.shade900,
          title: const Text('Advance Booking',style: TextStyle(color: Colors.white),)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextButton.icon(
              icon: const Icon(Icons.calendar_today),
              label: Text(dateText),
              style: TextButton.styleFrom(
                backgroundColor: Colors.indigo.shade50,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 30),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _pickDate,
            ),
            const SizedBox(height: 25),

            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Select Department',
                filled: true,
                fillColor: Colors.indigo.shade50,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              value: _selectedDepartment,
              items: deptList.map((dep) {
                return DropdownMenuItem(
                  value: dep,
                  child: Text(dep),
                );
              }).toList(),
              onChanged: _onDepartmentChanged,
            ),
            const SizedBox(height: 25),

            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Select Slot',
                filled: true,
                fillColor: Colors.indigo.shade50,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              value: _selectedSlot,
              items: _availableSlots.map((slot) {
                return DropdownMenuItem(
                  value: slot,
                  child: Text(slot),
                );
              }).toList(),
              onChanged: (val) => setState((){ _selectedSlot=val; }),
            ),

            const SizedBox(height: 36),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.indigo.shade900,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _confirmBooking,
              child: const Text('Confirm Booking', style: TextStyle(fontSize: 18,color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }
}

// ------------------- ONLINE OFFLINE APPOINTMENT CONFIRMATION PAGES --------------------------

class OnlineAppointmentsListPage extends StatelessWidget {
  const OnlineAppointmentsListPage({super.key});
  @override
  Widget build(BuildContext context) {
    final Appointment appointment = ModalRoute.of(context)!.settings.arguments as Appointment;
    final appointmentProvider = context.read<AppointmentProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Online Appointment Confirmation')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Department: ${appointment.department}', style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Text('Slot: ${appointment.slot}', style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Text('Date: ${DateFormat('dd MMM yyyy').format(appointment.date)}', style: const TextStyle(fontSize: 18)),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                appointmentProvider.addAppointment(appointment);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Online appointment added')));
                Navigator.popUntil(context, ModalRoute.withName('/home'));
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Confirm Online Appointment', style: TextStyle(fontSize: 16)),
            )
          ],
        ),
      ),
    );
  }
}

class OfflineAppointmentsListPage extends StatelessWidget {
  const OfflineAppointmentsListPage({super.key});
  @override
  Widget build(BuildContext context) {
    final Appointment appointment = ModalRoute.of(context)!.settings.arguments as Appointment;
    final appointmentProvider = context.read<AppointmentProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Offline Appointment Confirmation')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Department: ${appointment.department}', style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Text('Slot: ${appointment.slot}', style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Text('Date: ${DateFormat('dd MMM yyyy').format(appointment.date)}', style: const TextStyle(fontSize: 18)),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                appointmentProvider.addAppointment(appointment);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Offline appointment added')));
                Navigator.popUntil(context, ModalRoute.withName('/home'));
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Confirm Offline Appointment', style: TextStyle(fontSize: 16)),
            )
          ],
        ),
      ),
    );
  }
}

//---------------- MY APPOINTMENTS PAGE -------------------

class MyAppointmentsPage extends StatelessWidget {
  const MyAppointmentsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Appointments')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 4,
              child: ListTile(
                leading: const Icon(Icons.online_prediction, size: 40, color: Colors.indigo),
                title: const Text('Online Appointments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OnlineAppointmentsDetailPage())),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 4,
              child: ListTile(
                leading: const Icon(Icons.local_hospital_outlined, size: 40, color: Colors.redAccent),
                title: const Text('Offline Appointments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OfflineAppointmentsDetailPage())),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OnlineAppointmentsDetailPage extends StatelessWidget {
  const OnlineAppointmentsDetailPage({super.key});
  @override
  Widget build(BuildContext context) {
    final onlineAppts = context.watch<AppointmentProvider>().onlineAppointments;
    return Scaffold(
      appBar: AppBar(title: const Text('Online Appointments')),
      body: onlineAppts.isEmpty
          ? const Center(child: Text('No Online Appointments'))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: onlineAppts.length,
        itemBuilder: (context, index) {
          final appt = onlineAppts[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: const Icon(Icons.online_prediction, color: Colors.indigo, size: 36),
              title: Text('${appt.department} (${appt.slot})'),
              subtitle: Text(DateFormat('dd MMM yyyy').format(appt.date)),
            ),
          );
        },
      ),
    );
  }
}
class OfflineAppointmentsDetailPage extends StatelessWidget {
  const OfflineAppointmentsDetailPage({super.key});
  @override
  Widget build(BuildContext context) {
    final offlineAppts = context.watch<AppointmentProvider>().offlineAppointments;
    return Scaffold(
      appBar: AppBar(title: const Text('Offline Appointments')),
      body: offlineAppts.isEmpty
          ? const Center(child: Text('No Offline Appointments'))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: offlineAppts.length,
        itemBuilder: (context, index) {
          final appt = offlineAppts[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: const Icon(Icons.local_hospital_outlined, color: Colors.redAccent, size: 36),
              title: Text('${appt.department} (${appt.slot})'),
              subtitle: Text(DateFormat('dd MMM yyyy').format(appt.date)),
            ),
          );
        },
      ),
    );
  }
}

// -------------------- NOTIFICATIONS PAGE --------------------
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  @override
  Widget build(BuildContext context) {
    // dummy placeholder content
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: const Center(child: Text('No active notifications')),
    );
  }
}

// -------------------- PROFILE PAGE --------------------------
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}
class _ProfilePageState extends State<ProfilePage> {
  bool _editing = false;

  final _nameCtrl = TextEditingController();
  DateTime? _dob;
  final _phoneCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileProvider>();
    _nameCtrl.text = profile.name ?? '';
    _dob = profile.dob;
    _phoneCtrl.text = profile.phone ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final initial = _dob ?? DateTime.now().subtract(const Duration(days: 365 * 20));
    var picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: now,
      initialDate: initial,
    );
    if (picked != null) {
      setState(() {
        _dob = picked;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name cannot be empty')));
      return;
    }
    await context.read<ProfileProvider>().saveProfile(
      name: _nameCtrl.text.trim(),
      dob: _dob,
      phone: _phoneCtrl.text.trim(),
      photoPath: context.read<ProfileProvider>().photoPath,
    );
    setState(() {
      _editing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved')));
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              await context.read<AuthProvider>().logout();
              Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            InkWell(
              onTap: _editing ? () => profile.uploadPhoto(context) : null,
              child: CircleAvatar(
                backgroundColor: Colors.indigo.shade100,
                radius: 70,
                backgroundImage: profile.photoPath != null ? FileImage(File(profile.photoPath!)) : null,
                child: profile.photoPath == null ? Icon(Icons.camera_alt_outlined, size: 60, color: Colors.indigo.shade400,) : null,
              ),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Name'),
              enabled: _editing,
            ),
            const SizedBox(height: 16),

            GestureDetector(
              onTap: _editing ? _selectDate : null,
              child: AbsorbPointer(
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'Date of Birth',
                    hintText: _dob==null ? 'Select Date of Birth': DateFormat.yMMMMd().format(_dob!),
                  ),
                  enabled: false,
                  readOnly: true,
                ),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone Number'),
              keyboardType: TextInputType.phone,
              enabled: _editing,
            ),
            const SizedBox(height: 30),

            _editing
                ? ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Save'),
              onPressed: _saveProfile,
              style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            )
                : ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Edit'),
              onPressed: () {
                setState(() {
                  _editing = true;
                });
              },
              style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------ Placeholder pages -----------------------------

class ActiveMedicinesPage extends StatelessWidget {
  const ActiveMedicinesPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Active Medicines')), body: const Center(child: Text('Active Medicines Page')));
}

class MedicalReportsPage extends StatelessWidget {
  const MedicalReportsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Medical Reports')), body: const Center(child: Text('Medical Reports Page')));
}

class LabReportsPage extends StatelessWidget {
  const LabReportsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Lab Reports')), body: const Center(child: Text('Lab Reports Page')));
}

class RadiologyReportsPage extends StatelessWidget {
  const RadiologyReportsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Radiology Reports')), body: const Center(child: Text('Radiology Reports Page')));
}

class PrescriptionsPage extends StatelessWidget {
  const PrescriptionsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Prescriptions')), body: const Center(child: Text('Prescriptions Page')));
}

class BillViewPage extends StatelessWidget {
  const BillViewPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Bill View')), body: const Center(child: Text('Bill View Page')));
}

class DischargeSummaryPage extends StatelessWidget {
  const DischargeSummaryPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Discharge Summary')), body: const Center(child: Text('Discharge Summary Page')));
}