import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('schedule');
  final prefs = await SharedPreferences.getInstance();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    runApp(const SetupApp());
    return;
  }
  runApp(CampusApp(prefs: prefs));
}

class SetupApp extends StatelessWidget {
  const SetupApp({super.key});
  @override
  Widget build(BuildContext context) => const MaterialApp(
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Firebase setup is required. Follow the README to connect your project.',
          ),
        ),
      ),
    ),
  );
}

class CampusApp extends StatefulWidget {
  const CampusApp({super.key, required this.prefs});
  final SharedPreferences prefs;
  @override
  State<CampusApp> createState() => _CampusAppState();
}

class _CampusAppState extends State<CampusApp> {
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'UniPath',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff3856b8)),
      useMaterial3: true,
    ),
    darkTheme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff9eb2ff),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    ),
    themeMode: widget.prefs.getBool('darkMode') == true
        ? ThemeMode.dark
        : ThemeMode.light,
    home: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snap.data == null
            ? const AuthScreen()
            : Shell(prefs: widget.prefs, onThemeChanged: () => setState(() {}));
      },
    ),
  );
}

String authError(FirebaseAuthException e) => switch (e.code) {
  'email-already-in-use' => 'This email is already registered.',
  'invalid-email' => 'Please enter a valid email address.',
  'weak-password' => 'Please choose a stronger password.',
  'wrong-password' ||
  'user-not-found' ||
  'invalid-credential' => 'Incorrect email or password.',
  'network-request-failed' => 'Check your internet connection and try again.',
  _ => e.message ?? 'Authentication failed. Please try again.',
};

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController();
  bool register = false, busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (register) {
        final displayName = name.text.trim(),
            address = email.text.trim(),
            secret = password.text;
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: address,
          password: secret,
        );
        await FirebaseFirestore.instance
            .collection('users')
            .doc(cred.user!.uid)
            .set({
              'name': displayName,
              'email': address,
              'photoUrl': '',
              'createdAt': FieldValue.serverTimestamp(),
            });
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = authError(e));
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              error = 'Could not complete the request. Check your connection.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.school_rounded,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'UniPath',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    register
                        ? 'Create your student account'
                        : 'Welcome back to campus',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  if (register) ...[
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(
                        labelText: 'Full name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Enter your name'
                          : null,
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v == null || !v.contains('@')
                        ? 'Enter a valid email'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v == null || v.length < 6
                        ? 'Use at least 6 characters'
                        : null,
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        busy
                            ? 'Please wait…'
                            : register
                            ? 'Create account'
                            : 'Sign in',
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            register = !register;
                            error = null;
                          }),
                    child: Text(
                      register
                          ? 'Already have an account? Sign in'
                          : 'New here? Create an account',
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

class Shell extends StatefulWidget {
  const Shell({super.key, required this.prefs, required this.onThemeChanged});
  final SharedPreferences prefs;
  final VoidCallback onThemeChanged;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeScreen(),
      const ScheduleScreen(),
      const CampusScreen(),
      ProfileScreen(prefs: widget.prefs, onThemeChanged: widget.onThemeChanged),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          ['Home', 'My schedule', 'Campus info', 'My profile'][index],
        ),
      ),
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Schedule',
          ),
          NavigationDestination(icon: Icon(Icons.public), label: 'Campus'),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text('Welcome!', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 24),
      Text('Announcements', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      StreamBuilder<DatabaseEvent>(
        stream: FirebaseDatabase.instance.ref('announcements').onValue,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Text(
              'Could not load announcements. Check your connection and database rules.',
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final raw = snap.data!.snapshot.value;
          if (raw is! Map || raw.isEmpty) {
            return const Card(
              child: ListTile(
                title: Text('No announcements yet'),
                subtitle: Text('New campus updates will appear here.'),
              ),
            );
          }
          final items = raw.values.whereType<Map>().toList()
            ..sort(
              (a, b) => '${b['timestamp'] ?? ''}'.compareTo(
                '${a['timestamp'] ?? ''}',
              ),
            );
          return Column(
            children: items
                .map(
                  (item) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.campaign_outlined),
                      title: Text('${item['title'] ?? 'Announcement'}'),
                      subtitle: Text('${item['body'] ?? ''}'),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    ],
  );
}

class Course {
  const Course(
    this.code,
    this.name,
    this.credits,
    this.doctor,
    this.day,
    this.time,
    this.room,
  );
  final String code, name, doctor, day, time, room;
  final int credits;
}

// The course catalogue is the sample semester used by this project.
const courses = <Course>[
  Course(
    'CS101',
    'Programming Fundamentals',
    3,
    'Dr. Ahmed Hassan',
    'Saturday',
    '9:00 AM',
    'C101',
  ),
  Course(
    'CS102',
    'Object-Oriented Programming',
    3,
    'Dr. Sara Adel',
    'Saturday',
    '12:00 PM',
    'C102',
  ),
  Course(
    'CS201',
    'Data Structures',
    3,
    'Dr. Omar Samir',
    'Sunday',
    '9:00 AM',
    'C103',
  ),
  Course(
    'CS202',
    'Database Systems',
    3,
    'Dr. Nour Ali',
    'Sunday',
    '12:00 PM',
    'C104',
  ),
  Course(
    'CS203',
    'Computer Networks',
    3,
    'Dr. Mona Ibrahim',
    'Monday',
    '9:00 AM',
    'C201',
  ),
  Course(
    'CS204',
    'Operating Systems',
    3,
    'Dr. Karim Mahmoud',
    'Monday',
    '12:00 PM',
    'C202',
  ),
  Course(
    'CS301',
    'Software Engineering',
    3,
    'Dr. Hala Mostafa',
    'Tuesday',
    '9:00 AM',
    'C203',
  ),
  Course(
    'CS302',
    'Web Development',
    3,
    'Dr. Youssef Hamdy',
    'Tuesday',
    '12:00 PM',
    'Lab 1',
  ),
  Course(
    'CS303',
    'Artificial Intelligence',
    3,
    'Dr. Rania Salah',
    'Wednesday',
    '9:00 AM',
    'C204',
  ),
  Course(
    'CS304',
    'Mobile App Development',
    3,
    'Dr. Mohamed Adel',
    'Wednesday',
    '12:00 PM',
    'Lab 2',
  ),
  Course(
    'CS105',
    'Computer Skills',
    2,
    'Dr. Dina Tarek',
    'Thursday',
    '9:00 AM',
    'Lab 1',
  ),
  Course(
    'CS106',
    'Technical Writing',
    2,
    'Dr. Amira Fathy',
    'Thursday',
    '12:00 PM',
    'C101',
  ),
];

bool canAddCourse(int currentCredits, Course course) =>
    currentCredits + course.credits <= 17;

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});
  static const maxCredits = 17;

  Future<void> requestCourse(BuildContext context) async {
    final controller = TextEditingController();
    final requested = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Request a course'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Course name',
            hintText: 'Enter the course you want to open',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) Navigator.pop(dialogContext, name);
            },
            child: const Text('Send request'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (requested == null || !context.mounted) return;
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'courseRequests': FieldValue.arrayUnion([
          {
            'name': requested,
            'requestedAt': DateTime.now().toUtc().toIso8601String(),
          },
        ]),
      }, SetOptions(merge: true));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Course request sent. It is not a registration.'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not send the request. Check your connection and try again.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Box>(
    valueListenable: Hive.box('schedule').listenable(),
    builder: (context, box, _) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final keys = box.keys.where((key) {
        final v = box.get(key);
        return v is Map && v['owner'] == uid;
      }).toList();
      final selected = <String>{
        for (final key in keys)
          if (box.get(key)['code'] != null) box.get(key)['code'] as String,
      };
      final total = courses
          .where((c) => selected.contains(c.code))
          .fold<int>(0, (totalCredits, c) => totalCredits + c.credits);
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Semester courses',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text('Selected: $total / $maxCredits credit hours'),
          if (selected.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('My schedule', style: Theme.of(context).textTheme.titleLarge),
            for (final c in courses.where((c) => selected.contains(c.code)))
              ListTile(
                dense: true,
                title: Text(c.name),
                subtitle: Text('${c.day} · ${c.time} · ${c.room}'),
              ),
            const Divider(),
          ],
          const SizedBox(height: 4),
          const Text('Choose courses for your personal schedule.'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => requestCourse(context),
            icon: const Icon(Icons.send_outlined),
            label: const Text('Request a course'),
          ),
          if (keys.any((k) => box.get(k)['code'] == null)) ...[
            const SizedBox(height: 12),
            const Text(
              'Previously added classes',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final key in keys.where((k) => box.get(k)['code'] == null))
              Card(
                child: ListTile(
                  title: Text('${box.get(key)['course']}'),
                  subtitle: Text(
                    '${box.get(key)['day']} · ${box.get(key)['time']} · ${box.get(key)['room']}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => box.delete(key),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 12),
          for (final c in courses)
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text('${c.code} · ${c.name}'),
                    subtitle: Text(
                      '${c.credits} credit hours · ${c.doctor}\n${c.day} · ${c.time} · ${c.room}',
                    ),
                    isThreeLine: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: selected.contains(c.code)
                          ? OutlinedButton(
                              onPressed: () async {
                                for (final key in keys.where(
                                  (k) => box.get(k)['code'] == c.code,
                                )) {
                                  await box.delete(key);
                                }
                              },
                              child: const Text('Remove from schedule'),
                            )
                          : FilledButton(
                              onPressed: () async {
                                if (!canAddCourse(total, c)) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'You cannot select more than 17 credit hours.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                await box.add({
                                  'code': c.code,
                                  'course': c.name,
                                  'credits': c.credits,
                                  'day': c.day,
                                  'time': c.time,
                                  'room': c.room,
                                  'owner': uid,
                                });
                              },
                              child: const Text('Add to schedule'),
                            ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class Weather {
  final double temperature;
  final double wind;
  Weather(this.temperature, this.wind);
  factory Weather.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    return Weather(
      (current['temperature_2m'] as num).toDouble(),
      (current['wind_speed_10m'] as num).toDouble(),
    );
  }
}

class CampusScreen extends StatefulWidget {
  const CampusScreen({super.key});
  @override
  State<CampusScreen> createState() => _CampusScreenState();
}

class _CampusScreenState extends State<CampusScreen> {
  late Future<Weather> weather;
  Future<Weather> load() async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '30.0444',
      'longitude': '31.2357',
      'current': 'temperature_2m,wind_speed_10m',
    });
    final response = await http.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw Exception('Weather unavailable');
    return Weather.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  @override
  void initState() {
    super.initState();
    weather = load();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text('Current weather', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      const Text('Cairo · example location'),
      const SizedBox(height: 16),
      FutureBuilder<Weather>(
        future: weather,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Column(
              children: [
                const Text(
                  'Unable to load weather. Check your internet connection.',
                ),
                TextButton(
                  onPressed: () => setState(() => weather = load()),
                  child: const Text('Try again'),
                ),
              ],
            );
          }
          final w = snap.data!;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.wb_sunny_outlined, size: 48),
                  Text(
                    '${w.temperature.toStringAsFixed(1)}°C',
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  Text('Wind ${w.wind.toStringAsFixed(1)} km/h'),
                  const SizedBox(height: 8),
                  const Text('Weather data: Open-Meteo'),
                ],
              ),
            ),
          );
        },
      ),
    ],
  );
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.prefs,
    required this.onThemeChanged,
  });
  final SharedPreferences prefs;
  final VoidCallback onThemeChanged;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> edit(Map<String, dynamic> data) async {
    final name = TextEditingController(text: data['name'] ?? ''),
        photo = TextEditingController(text: data['photoUrl'] ?? '');
    final form = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit profile'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              TextFormField(
                controller: photo,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Photo URL (optional)',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final u = Uri.tryParse(v.trim());
                  return u != null &&
                          (u.scheme == 'https' || u.scheme == 'http') &&
                          u.host.isNotEmpty
                      ? null
                      : 'Enter a valid http or https URL';
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!form.currentState!.validate()) return;
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser!.uid)
                    .set({
                      'name': name.text.trim(),
                      'photoUrl': photo.text.trim(),
                    }, SetOptions(merge: true));
                if (context.mounted) Navigator.pop(context);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Could not save profile. Check your connection.',
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    name.dispose();
    photo.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snap) {
        final data = snap.data?.data() ?? <String, dynamic>{};
        final name = '${data['name'] ?? 'Student'}';
        final url = '${data['photoUrl'] ?? ''}';
        final initials = name.trim().isEmpty
            ? '?'
            : name
                  .trim()
                  .split(RegExp(r'\s+'))
                  .take(2)
                  .map((s) => s[0].toUpperCase())
                  .join();
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: CircleAvatar(
                radius: 42,
                child: url.isEmpty
                    ? Text(initials)
                    : ClipOval(
                        child: Image.network(
                          url,
                          width: 84,
                          height: 84,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Center(child: Text(initials)),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(user.email ?? '', textAlign: TextAlign.center),
            if (snap.hasError)
              const Text('Could not load profile. Check your connection.'),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => edit(data),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit profile'),
            ),
            SwitchListTile(
              title: const Text('Dark mode'),
              value: widget.prefs.getBool('darkMode') ?? false,
              onChanged: (value) async {
                await widget.prefs.setBool('darkMode', value);
                widget.onThemeChanged();
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => FirebaseAuth.instance.signOut(),
              icon: const Icon(Icons.logout),
              label: const Text('Sign out'),
            ),
          ],
        );
      },
    );
  }
}
