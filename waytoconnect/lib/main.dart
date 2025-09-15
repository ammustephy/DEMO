// lib/main.dart
import 'dart:async';
import 'package:flutter/material.dart';

// Firebase core & plugins
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    // options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Remote Access Demo',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: FirebaseAuth.instance.currentUser == null
          ? const LoginPage()
          : const DevicesPage(),
    );
  }
}

// === LOGIN PAGE ===
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passController = TextEditingController();
  bool isLogin = true, loading = false;

  Future<void> authenticate() async {
    final email = emailController.text.trim();
    final pass = passController.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Email & password required')));
      return;
    }

    setState(() => loading = true);
    try {
      final auth = FirebaseAuth.instance;
      if (isLogin) {
        await auth.signInWithEmailAndPassword(email: email, password: pass);
      } else {
        await auth.createUserWithEmailAndPassword(email: email, password: pass);
      }
      if (context.mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const DevicesPage()),
        );
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message ?? 'Auth error')));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isLogin ? 'Login' : 'Register')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
            controller: emailController,
            decoration: const InputDecoration(labelText: 'Email'),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: passController,
            decoration: const InputDecoration(labelText: 'Password'),
            obscureText: true,
            autofillHints: const [AutofillHints.password],
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: loading ? null : authenticate,
            child: loading
                ? const CircularProgressIndicator(color: Colors.white)
                : Text(isLogin ? 'Login' : 'Register'),
          ),
          TextButton(
            onPressed: loading ? null : () => setState(() => isLogin = !isLogin),
            child: Text(isLogin ? 'Create an account' : 'Have an account? Login'),
          )
        ]),
      ),
    );
  }
}

// === DEVICES PAGE ===
class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key});
  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  final auth = FirebaseAuth.instance;
  final firestore = FirebaseFirestore.instance;
  late final String uid, deviceId;
  late StreamSubscription<QuerySnapshot> requestSub;
  final picker = ImagePicker();
  List<Map<String, dynamic>> incomingRequests = [];

  @override
  void initState() {
    super.initState();
    final user = auth.currentUser!;
    uid = user.uid;
    deviceId = const Uuid().v4(); // consider persisting in real app
    registerDevice();
    requestSub = firestore
        .collection('users')
        .doc(uid)
        .collection('deviceAccessRequests')
        .where('targetDeviceId', isEqualTo: deviceId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen((s) {
      setState(() {
        incomingRequests = s.docs
            .map((d) => d.data()..putIfAbsent('id', () => d.id))
            .toList();
      });
    });
  }

  Future<void> registerDevice() async {
    await firestore
        .collection('users')
        .doc(uid)
        .collection('devices')
        .doc(deviceId)
        .set({
      'deviceId': deviceId,
      'lastSeen': FieldValue.serverTimestamp(),
      'deviceName': 'My Device - ${DateTime.now().toLocal().toIso8601String().substring(11, 19)}'
    });
  }

  Future<void> pickAndUpload() async {
    final status = await Permission.photos.request();
    if (!status.isGranted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Photo permission needed')));
      return;
    }
    final XFile? img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) {
      await firestore
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(deviceId)
          .collection('sharedFiles')
          .add({
        'fileName': img.name,
        'filePath': img.path,
        'timestamp': FieldValue.serverTimestamp(),
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Uploaded file info')));
    }
  }

  Future<void> logout() async {
    await auth.signOut();
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
            (_) => false,
      );
    }
  }

  Future<void> requestAccess(String targetId) async {
    final coll = firestore
        .collection('users')
        .doc(uid)
        .collection('deviceAccessRequests');
    final existing = await coll
        .where('sourceDeviceId', isEqualTo: deviceId)
        .where('targetDeviceId', isEqualTo: targetId)
        .where('status', isEqualTo: 'pending')
        .get();
    if (existing.docs.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Already pending')));
      return;
    }
    await coll.add({
      'sourceDeviceId': deviceId,
      'targetDeviceId': targetId,
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'pending'
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Request sent')));
  }

  @override
  Widget build(BuildContext context) {
    final devicesRef = firestore
        .collection('users')
        .doc(uid)
        .collection('devices');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Devices'),
        actions: [IconButton(onPressed: logout, icon: const Icon(Icons.logout))],
      ),
      body: Column(
        children: [
          if (incomingRequests.isNotEmpty)
            MaterialBanner(
              content: Text(
                  'You have ${incomingRequests.length} request(s) pending'),
              actions: [
                TextButton(
                    onPressed: () {
                      for (var req in incomingRequests) {
                        _showRequestDialog(req);
                      }
                    },
                    child: const Text('Review'))
              ],
            ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
                stream: devicesRef.snapshots(),
                builder: (ctx, snap) {
                  if (snap.hasError) return const Center(child: Text('Error'));
                  if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                  final docs = snap.data!.docs;
                  if (docs.isEmpty) return const Center(child: Text('No devices'));
                  return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (ctx, i) {
                        final d = docs[i];
                        final id = d.id;
                        final name = (d.data()! as Map)['deviceName'] ?? 'Unnamed';
                        final isMe = id == deviceId;
                        return Card(
                          child: ListTile(
                            title: Text(name),
                            subtitle: Text('ID: $id'),
                            trailing: isMe
                                ? const Chip(label: Text('This Device'))
                                : ElevatedButton(
                                onPressed: () => requestAccess(id),
                                child: const Text('Request Access')),
                          ),
                        );
                      });
                }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: pickAndUpload,
        tooltip: 'Upload Image Info',
        child: const Icon(Icons.photo_library),
      ),
    );
  }

  void _showRequestDialog(Map req) {
    showDialog(
        context: context,
        builder: (_) {
          return AlertDialog(
            title: const Text('Access Requested'),
            content: Text('Device ${req['sourceDeviceId']} wants access'),
            actions: [
              TextButton(
                  onPressed: () {
                    firestore
                        .collection('users')
                        .doc(uid)
                        .collection('deviceAccessRequests')
                        .doc(req['id'])
                        .update({'status': 'rejected'});
                    Navigator.pop(context);
                  },
                  child: const Text('Reject')),
              TextButton(
                  onPressed: () {
                    firestore
                        .collection('users')
                        .doc(uid)
                        .collection('deviceAccessRequests')
                        .doc(req['id'])
                        .update({'status': 'accepted'});
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => RemoteDataPage(
                          title: 'Data from ${req['sourceDeviceId']}',
                          userId: uid,
                          targetDeviceId: req['sourceDeviceId'],
                        )));
                  },
                  child: const Text('Accept')),
            ],
          );
        });
  }

  @override
  void dispose() {
    requestSub.cancel();
    super.dispose();
  }
}

// === REMOTE DATA PAGE ===
class RemoteDataPage extends StatelessWidget {
  final String userId, targetDeviceId, title;
  const RemoteDataPage(
      {required this.userId, required this.targetDeviceId, required this.title, super.key});

  @override
  Widget build(BuildContext context) {
    final files = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('devices')
        .doc(targetDeviceId)
        .collection('sharedFiles')
        .orderBy('timestamp', descending: true);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: StreamBuilder<QuerySnapshot>(
          stream: files.snapshots(),
          builder: (c, s) {
            if (s.hasError) return const Center(child: Text('Error'));
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final docs = s.data!.docs;
            if (docs.isEmpty) return const Center(child: Text('No files found'));

            return ListView(
              padding: const EdgeInsets.all(12),
              children: docs.map((d) {
                final m = d.data()! as Map;
                final n = m['fileName'] ?? 'Unknown';
                final p = m['filePath'] ?? '';
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.insert_drive_file),
                    title: Text(n),
                    subtitle: Text(p),
                    onTap: () => showDialog(
                        context: context,
                        builder: (_) {
                          return AlertDialog(
                            title: Text(n),
                            content: Text(p),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))
                            ],
                          );
                        }),
                  ),
                );
              }).toList(),
            );
          }),
    );
  }
}
