import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Local demo project only. Replace with generated course options for deployment.
  await Firebase.initializeApp(options: const FirebaseOptions(
    apiKey: 'demo-key', appId: '1:123456789:android:abcdef123456',
    messagingSenderId: '123456789', projectId: 'demo-cloud-quest',
  ));
  const host = String.fromEnvironment('EMULATOR_HOST', defaultValue: '');
  final emulatorHost = host.isNotEmpty ? host : (Platform.isAndroid ? '10.0.2.2' : 'localhost');
  await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
  FirebaseFunctions.instance.useFunctionsEmulator(emulatorHost, 5001);
  runApp(const CloudQuest());
}

class CloudQuest extends StatelessWidget {
  const CloudQuest({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Cloud Quest', theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
    home: StreamBuilder<User?>(stream: FirebaseAuth.instance.authStateChanges(), builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = snapshot.data;
      return user == null ? const SignInScreen() : QuestScreen(key: ValueKey(user.uid), user: user);
    }),
  );
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  Future<void> submit(bool register) async {
    setState(() { busy = true; error = null; });
    try {
      final auth = FirebaseAuth.instance;
      if (register) {
        await auth.createUserWithEmailAndPassword(email: email.text.trim(), password: password.text);
      } else {
        await auth.signInWithEmailAndPassword(email: email.text.trim(), password: password.text);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = 'Could not sign in (${e.code}). Check your details and try again.');
    } catch (_) {
      if (mounted) setState(() => error = 'Authentication is unavailable. Try again.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Cloud Quest')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
      Text('Learner sign-in', style: Theme.of(context).textTheme.headlineMedium),
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
      TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
      if (error != null) Text(error!),
      const SizedBox(height: 16),
      FilledButton(onPressed: busy ? null : () => submit(false), child: const Text('Sign in')),
      OutlinedButton(onPressed: busy ? null : () => submit(true), child: const Text('Create account')),
    ])));
}

class QuestScreen extends StatefulWidget {
  const QuestScreen({super.key, required this.user});
  final User user;
  @override
  State<QuestScreen> createState() => _QuestScreenState();
}

class _QuestScreenState extends State<QuestScreen> {
  final question = TextEditingController();
  bool busy = false;
  String? message;
  @override
  void dispose() { question.dispose(); super.dispose(); }
  Future<void> call(String name, Map<String, dynamic> data) async {
    setState(() { busy = true; message = null; });
    try {
      final result = await FirebaseFunctions.instance.httpsCallable(name).call(data);
      final value = Map<String, dynamic>.from(result.data as Map);
      if (mounted) setState(() => message = name == 'askQuestCoach' ? value['reply'] as String
        : value['alreadyCompleted'] == true ? 'Already completed. Your reward is unchanged.' : 'Earned 10 points and First Quest!');
    } catch (_) {
      if (mounted) setState(() => message = 'Service unavailable. Please try again.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return Scaffold(appBar: AppBar(title: const Text('Cloud Quest'), actions: [
      IconButton(tooltip: 'Sign out', onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout)),
    ]), body: SafeArea(child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.doc('challenges/today').snapshots(), builder: (context, challenge) {
        if (challenge.hasError) return const Center(child: Text('Could not load the challenge.'));
        if (!challenge.hasData) return const Center(child: CircularProgressIndicator());
        final data = challenge.data!.data();
        if (data == null) return const Center(child: Text('Today’s challenge has not been seeded.'));
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: db.doc('users/${widget.user.uid}/progress/today').snapshots(), builder: (context, progress) {
            if (progress.hasError) return const Center(child: Text('Could not load progress.'));
            if (!progress.hasData) return const Center(child: CircularProgressIndicator());
            final completed = progress.data!.data()?['completed'] == true;
            return ListView(padding: const EdgeInsets.all(20), children: [
              Text('Today’s challenge', style: Theme.of(context).textTheme.headlineSmall),
              Text('${data['title']}', style: Theme.of(context).textTheme.titleLarge),
              Text('${data['prompt']}'), const SizedBox(height: 16),
              Text(completed ? '10 points · First Quest' : '0 points · No badge yet'),
              FilledButton(onPressed: busy || completed ? null : () => call('completeToday', {'challengeId': 'today'}), child: const Text('Complete challenge')),
              const SizedBox(height: 16),
              TextField(controller: question, maxLength: 300, decoration: const InputDecoration(labelText: 'Ask the Quest Coach')),
              OutlinedButton(onPressed: busy ? null : () => call('askQuestCoach', {'question': question.text}), child: const Text('Get hint')),
              if (busy) const LinearProgressIndicator(),
              if (message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(message!)),
            ]);
          });
      })));
  }
}

