// pubspec.yaml
// Add this under dependencies
/*
  flutter_secure_storage: ^8.0.0
  provider: ^6.0.5
  http: ^0.13.5
  intl: ^0.18.0
*/

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(const App());
}

// -----------------------------
// API Service
// -----------------------------
class ApiService {
  static const String _baseUrl = "http://192.168.1.42:8000";
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<String?> _getToken() async => await _storage.read(key: "userToken");

  Future<Map<String, String>> _getHeaders() async {
    String? token = await _getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> login(
      String username,
      String password,
      ) async {
    final url = Uri.parse("$_baseUrl/user/login");
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"username": username, "password": password}),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      String? token = data['token'];
      if (token != null) {
        await _storage.write(key: "userToken", value: token);
      }
      return {'success': true, "data": data};
    } else {
      final data = jsonDecode(response.body);
      return {
        'success': false,
        'message': data['error'] ?? data['message'] ?? "Login failed"
      };
    }
  }

  Future<List<dynamic>> getTimetableSlots(DateTime date) async {
    String formattedDate = DateFormat('yyyy-MM-dd').format(date);
    int dayOfWeek = date.weekday; // Monday=1
    final url = Uri.parse("$_baseUrl/pre-exam/api/timetableslotttt/");
    final headers = await _getHeaders();
    final body =
    jsonEncode({"date": formattedDate, "day_of_week": dayOfWeek.toString()});
    final response = await http.post(url, headers: headers, body: body);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is List) return data;
      if (data['success'] == true && data['data'] != null) {
        if (data['data'] is List) return data['data'];
        return [data['data']];
      }
      return [];
    } else {
      throw Exception('Failed to load timetable slots');
    }
  }

  Future<List<dynamic>> getStudents() async {
    final url = Uri.parse("$_baseUrl/pre-exam/api/dropdowns/students/");
    final headers = await _getHeaders();
    final response = await http.post(url, headers: headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is List) return data;
      if (data['success'] == true && data['data'] != null) {
        if (data['data'] is List) return data['data'];
        return [data['data']];
      }
      return [];
    } else {
      throw Exception('Failed to load students');
    }
  }

  Future<Map<String, dynamic>> markAttendance(
      Map<String, dynamic> attendanceData) async {
    final url = Uri.parse("$_baseUrl/pre-exam/api/timetableattendance/");
    final headers = await _getHeaders();
    final response =
    await http.post(url, headers: headers, body: jsonEncode(attendanceData));
    final data = jsonDecode(response.body);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return {'success': true, 'data': data};
    } else {
      return {'success': false, 'message': data['message'] ?? 'Marking failed'};
    }
  }

  Future<void> logout() async {
    await _storage.delete(key: "userToken");
  }
}

// -----------------------------
// Auth Provider
// -----------------------------
class AuthProvider extends ChangeNotifier {
  final ApiService apiService;
  String? userName;

  AuthProvider(this.apiService);

  bool _loggedIn = false;
  bool get loggedIn => _loggedIn;

  Future<bool> login(String username, String password) async {
    final res = await apiService.login(username, password);
    if (res['success'] == true) {
      _loggedIn = true;
      userName = username;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    await apiService.logout();
    _loggedIn = false;
    userName = null;
    notifyListeners();
  }
}

// -----------------------------
// App Widget & Routing Setup
// -----------------------------
class App extends StatelessWidget {
  const App({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final apiService = ApiService();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(apiService)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: "Teacher App",
        theme: ThemeData(
          primarySwatch: Colors.blue,
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.grey[200],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        home: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            if (auth.loggedIn) {
              return HomeScreen();
            } else {
              return const LoginScreen();
            }
          },
        ),
      ),
    );
  }
}

// -----------------------------
// Login Screen
// -----------------------------
class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _username = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Scaffold(
      appBar: AppBar(title: const Text("Login")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _username,
                      decoration: const InputDecoration(labelText: "Username"),
                      validator: (val) =>
                      val == null || val.isEmpty ? "Enter your username" : null,
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: "Password"),
                      validator: (val) =>
                      val == null || val.length < 3 ? "Enter valid password" : null,
                    ),
                    const SizedBox(height: 25),
                    if (_error != null)
                      Text(
                        _error!,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Padding(
                        padding: EdgeInsets.symmetric(vertical: 15),
                        child: Text("Login", style: TextStyle(fontSize: 18)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    bool success =
    await Provider.of<AuthProvider>(context, listen: false).login(_username.text.trim(), _password.text);
    setState(() {
      _isLoading = false;
    });
    if (!success) {
      setState(() => _error = "Invalid username or password");
    }
  }
}

// -----------------------------
// Home / Dashboard Screen
// -----------------------------
class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  static const List<Widget> _pages = <Widget>[
    DashboardPage(),
    NotificationsPage(),
    ProfilePage(),
    SettingsPage(),
  ];

  void _onNavTapped(int idx) {
    setState(() {
      _selectedIndex = idx;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Scaffold(
      appBar: AppBar(
        title: Text("Welcome, ${auth.userName ?? 'Teacher'}"),
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onNavTapped,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.notifications), label: "Notifications"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Settings"),
        ],
      ),
    );
  }
}

// -----------------------------
// DashboardPage with attendance, timetable, add marks tiles
// -----------------------------
class DashboardPage extends StatelessWidget {
  const DashboardPage({Key? key}) : super(key: key);

  Widget _buildTile(BuildContext context,
      {required IconData icon,
        required String title,
        required VoidCallback onTap}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20.0),
      tileColor: Colors.grey[100],
      leading: Icon(icon, color: Colors.blue),
      title: Text(title, style: const TextStyle(fontSize: 18)),
      trailing: const Icon(Icons.arrow_forward_ios),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildTile(context,
            icon: Icons.checklist,
            title: "Attendance",
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => AttendanceListScreen()),
              );
            }),
        const SizedBox(height: 10),
        _buildTile(context,
            icon: Icons.schedule,
            title: "Timetable",
            onTap: () {
              // Implement timetable page later
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Timetable page not implemented')));
            }),
        const SizedBox(height: 10),
        _buildTile(context,
            icon: Icons.score,
            title: "Add Marks",
            onTap: () {
              // Implement marks page later
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Add Marks page not implemented')));
            }),
      ],
    );
  }
}



class AttendanceListScreen extends StatefulWidget {
  const AttendanceListScreen({Key? key}) : super(key: key);

  @override
  State<AttendanceListScreen> createState() => _AttendanceListScreenState();
}

class _AttendanceListScreenState extends State<AttendanceListScreen> {
  DateTime? _selectedDate;
  bool _loading = false;
  String? _errorMessage;
  List<dynamic> _timetableSlots = [];

  final ApiService _apiService = ApiService();

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? today,
      firstDate: DateTime(today.year - 5),
      lastDate: today,
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _timetableSlots.clear();
        _errorMessage = null;
      });
      await _fetchTimetableSlots(picked);
    }
  }

  Future<void> _fetchTimetableSlots(DateTime date) async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final slots = await _apiService.getTimetableSlots(date);
      setState(() {
        _timetableSlots = slots;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _timetableSlots = [];
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Widget _buildSlotList() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Center(child: Text('Error: $_errorMessage'));
    }
    if (_selectedDate == null) {
      return const Center(child: Text('Please select a date to load timetable.'));
    }
    if (_timetableSlots.isEmpty) {
      return const Center(child: Text('No timetable slots available for this date.'));
    }

    return ListView.builder(
      itemCount: _timetableSlots.length,
      itemBuilder: (context, index) {
        final slot = _timetableSlots[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            title: Text(slot['subject'] ?? 'Unknown Subject'),
            subtitle: Text(
                'Batch: ${slot['batch'] ?? '-'}\nTime: ${slot['start_time'] ?? '-'} - ${slot['end_time'] ?? '-'}'),
            trailing: const Icon(Icons.arrow_forward_ios),
            isThreeLine: true,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => AddAttendanceScreen(batch: slot['batch'] ?? ''),
            )),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = _selectedDate == null
        ? 'Select Date'
        : DateFormat('yyyy-MM-dd').format(_selectedDate!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: _pickDate,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            width: double.infinity,
            color: Colors.grey.shade200,
            child: Text('Selected date: $formattedDate',
                style: const TextStyle(fontSize: 16)),
          ),
          Expanded(child: _buildSlotList()),
        ],
      ),
    );
  }
}

// -----------------------------
// Notifications Page Placeholder
// -----------------------------
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text("Notifications not implemented yet"));
  }
}

// -----------------------------
// Profile Page Placeholder
// -----------------------------
class ProfilePage extends StatelessWidget {
  const ProfilePage({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 40, child: Text(auth.userName != null && auth.userName!.isNotEmpty ? auth.userName![0].toUpperCase() : "T", style: const TextStyle(fontSize: 36))),
          const SizedBox(height: 16),
          Text(auth.userName ?? "Teacher", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ]));
  }
}

// -----------------------------
// Settings Page Placeholder with Logout
// -----------------------------
class SettingsPage extends StatelessWidget {
  const SettingsPage({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    return Center(
      child: ElevatedButton.icon(
        icon: const Icon(Icons.logout),
        label: const Text('Logout'),
        onPressed: () async {
          await auth.logout();
          // On logout, navigator should pop to login screen
          Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
        },
      ),
    );
  }
}

// -----------------------------
// AddAttendanceScreen Implementation
// -----------------------------
class AddAttendanceScreen extends StatefulWidget {
  final String batch;
  const AddAttendanceScreen({Key? key, required this.batch}) : super(key: key);
  @override
  State<AddAttendanceScreen> createState() => _AddAttendanceScreenState();
}

class _AddAttendanceScreenState extends State<AddAttendanceScreen> {
  final ApiService _api = ApiService();

  List<dynamic> _students = [];
  Map<String, String> _attendanceStatusMap = {}; // student_id -> attendance status: 'present', 'absent', 'late'

  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  Future<void> _fetchStudents() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      List<dynamic> allStudents = await _api.getStudents();
      // Filter for current batch
      _students = allStudents.where((item) => item['batch'] == widget.batch).toList();
      _attendanceStatusMap = {for (var s in _students) s['id'].toString(): 'absent'};
    } catch (e) {
      setState(() {
        _error = "Failed to load students";
      });
    }
    setState(() {
      _isLoading = false;
    });
  }

  Widget _buildStatusButton(String studentId, String status) {
    final current = _attendanceStatusMap[studentId];
    final selected = current == status;
    final color = status == "present"
        ? Colors.green
        : (status == "absent" ? Colors.red : Colors.orange);
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? color : Colors.grey[300],
        foregroundColor: selected ? Colors.white : Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: () {
        setState(() {
          _attendanceStatusMap[studentId] = status;
        });
      },
      child: Text(status.capitalize()),
    );
  }

  Future<void> _submitAttendance() async {
    List<Map<String, dynamic>> attendanceData = [];
    final now = DateTime.now();
    final date = DateFormat('yyyy-MM-dd').format(now);
    _attendanceStatusMap.forEach((studentId, status) {
      attendanceData.add({
        "student_id": studentId,
        "batch": widget.batch,
        "date": date,
        "status": status,
      });
    });

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await _api.markAttendance({"attendance_records": attendanceData});
      if (res['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Attendance marked successfully!")),
          );
          Navigator.pop(context);
        }
      } else {
        setState(() {
          _error = res['message'] ?? 'Marking attendance failed';
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to submit attendance';
      });
    }

    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mark Attendance for batch: ${widget.batch}'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : ListView(
        padding: const EdgeInsets.all(16),
        children: _students.map((student) {
          final id = student['id'].toString();
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(student['name'] ?? '',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('Roll Number: ${student['roll_number'] ?? ''}'),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        _buildStatusButton(id, "present"),
                        const SizedBox(width: 8),
                        _buildStatusButton(id, "absent"),
                        const SizedBox(width: 8),
                        _buildStatusButton(id, "late"),
                      ],
                    ),
                  ]),
            ),
          );
        }).toList(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading ? null : _submitAttendance,
        label: _isLoading ? const Text("Submitting...") : const Text("Submit Attendance"),
        icon: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Icon(Icons.save),
      ),
    );
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1);
  }
}