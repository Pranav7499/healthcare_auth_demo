import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'sign_up_screen.dart';
import 'home_screen.dart';
//import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';


class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;

  Future<void> signIn() async {
  try {
    setState(() => loading = true);

    // 1) Sign in with Firebase Auth
    UserCredential cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: emailController.text.trim(),
      password: passwordController.text.trim(),
    );

    final user = cred.user;
    if (user == null) {
      throw Exception("User not found after login");
    }

    // 2) Find this user in your Realtime Database (patients/providers/corporate)
    final dbRoot = FirebaseDatabase.instance.ref().child("healthcare/users");
    String? finalUserKey;
    String? finalRole;

    final email = user.email ?? "";

    // roles as per your colleague
    final roles = ["patients", "providers", "corporate"];

    for (final role in roles) {
      final snap = await dbRoot.child(role).get();
      if (snap.exists && snap.value is Map) {
        final data = Map<String, dynamic>.from(snap.value as Map);

        data.forEach((key, value) {
          final userMap = Map<String, dynamic>.from(value);
          final dbEmail = (userMap["email"] ?? "").toString().toLowerCase();

          if (dbEmail == email.toLowerCase()) {
            finalUserKey = key; // or userMap["userKey"] if your JSON uses that
            finalRole = role;
          }
        });

        if (finalUserKey != null && finalRole != null) {
          break; // found, no need to check further
        }
      }
    }

    // 3) Store in SharedPreferences as he told you
    if (finalUserKey != null && finalRole != null) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString("userKey", finalUserKey!);
      await prefs.setString("userRole", finalRole!); // patients/providers/corporate
      await prefs.setBool("userFound", true);
      print("LOGIN SUCCESS => DB userKey = $finalUserKey, role = $finalRole");

    } else {
      // If not found in DB, you can still store Auth UID as fallback
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString("userKey", user.uid);
      await prefs.setString("userRole", "patients"); // default/fallback
      await prefs.setBool("userFound", false); // not mapped in DB
    }

    // 4) Navigate to home
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.toString())),
    );
  } finally {
    setState(() => loading = false);
  }
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Sign In")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: "Email"),
            ),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Password"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: loading ? null : signIn,
              child: loading
                  ? const CircularProgressIndicator()
                  : const Text("Login"),
            ),
            const SizedBox(height: 20),
            TextButton(
              child: const Text("Create New Account"),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SignUpScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
