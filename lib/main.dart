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
    title: 'Smart Campus',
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
                    'Smart Campus',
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
      Text(
        'Welcome to your campus',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 8),
      const Text(
        'Your classes, campus updates and useful information in one place.',
      ),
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

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});
  static const days = [
    'Saturday',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];
  Future<void> edit(BuildContext context, {dynamic key, Map? entry}) async {
    final course = TextEditingController(text: entry?['course'] ?? ''),
        room = TextEditingController(text: entry?['room'] ?? ''),
        time = TextEditingController(text: entry?['time'] ?? '');
    String day = entry?['day'] ?? days.first;
    final form = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(key == null ? 'Add class' : 'Edit class'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: course,
                    decoration: const InputDecoration(labelText: 'Course name'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: day,
                    decoration: const InputDecoration(labelText: 'Day'),
                    items: days
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) => setDialog(() => day = v!),
                  ),
                  TextFormField(
                    controller: time,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Time',
                      suffixIcon: Icon(Icons.schedule),
                    ),
                    onTap: () async {
                      final selected = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.now(),
                      );
                      if (selected != null && context.mounted) {
                        time.text = selected.format(context);
                      }
                    },
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Choose a time' : null,
                  ),
                  TextFormField(
                    controller: room,
                    decoration: const InputDecoration(labelText: 'Room'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                ],
              ),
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
                final box = Hive.box('schedule');
                final data = {
                  'course': course.text.trim(),
                  'day': day,
                  'time': time.text,
                  'room': room.text.trim(),
                  'owner': FirebaseAuth.instance.currentUser!.uid,
                };
                if (key == null) {
                  await box.add(data);
                } else {
                  await box.put(key, data);
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    course.dispose();
    room.dispose();
    time.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ValueListenableBuilder<Box>(
        valueListenable: Hive.box('schedule').listenable(),
        builder: (context, box, _) {
          final keys = box.keys.where((key) {
            final value = box.get(key);
            return value is Map &&
                value['owner'] == FirebaseAuth.instance.currentUser?.uid;
          }).toList();
          keys.sort(
            (a, b) => days
                .indexOf(box.get(a)['day'])
                .compareTo(days.indexOf(box.get(b)['day'])),
          );
          if (keys.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No classes yet. Add your first class below.'),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
            itemCount: keys.length,
            itemBuilder: (context, i) {
              final key = keys[i];
              final item = box.get(key) as Map;
              return Card(
                child: ListTile(
                  title: Text('${item['course']}'),
                  subtitle: Text(
                    '${item['day']} · ${item['time']} · ${item['room']}',
                  ),
                  onTap: () => edit(context, key: key, entry: item),
                  trailing: IconButton(
                    tooltip: 'Delete class',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final yes = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('Delete class?'),
                          content: Text(
                            'Remove ${item['course']} from your schedule?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(c, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (yes == true) await box.delete(key);
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
      Positioned(
        right: 20,
        bottom: 20,
        child: FloatingActionButton.extended(
          onPressed: () => edit(context),
          icon: const Icon(Icons.add),
          label: const Text('Add class'),
        ),
      ),
    ],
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
