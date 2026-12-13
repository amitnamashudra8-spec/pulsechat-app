import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() => runApp(const PulseChatApp());

class PulseChatApp extends StatelessWidget {
  const PulseChatApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PulseChat',
      theme: AppTheme.dark(),
      home: const BootScreen(),
    );
  }
}

class BootScreen extends StatefulWidget {
  const BootScreen({super.key});
  @override
  State<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends State<BootScreen> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final p = await SharedPreferences.getInstance();
    final uStr = p.getString('user_json');
    final pin = p.getString('app_pin') ?? '';
    if (!mounted) return;
    if (uStr != null) {
      final user = Map<String, dynamic>.from(jsonDecode(uStr));
      if (pin.isNotEmpty) {
        Navigator.pushReplacement(context, slideRoute(PinLockScreen(pin: pin, user: user)));
      } else {
        Navigator.pushReplacement(context, slideRoute(HomeScreen(user: user)));
      }
    } else {
      Navigator.pushReplacement(context, slideRoute(const AuthScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.mint)));
  }
}

class PinLockScreen extends StatefulWidget {
  final String pin;
  final Map<String, dynamic> user;
  const PinLockScreen({super.key, required this.pin, required this.user});
  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final _c = TextEditingController();
  String _err = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surface),
            child: const Icon(Icons.lock_outline_rounded, size: 42, color: AppColors.mint),
          ),
          const SizedBox(height: 16),
          const Text('PulseChat Locked', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          TextField(
            controller: _c,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, letterSpacing: 10),
            decoration: InputDecoration(
              hintText: 'PIN',
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          if (_err.isNotEmpty) Text(_err, style: const TextStyle(color: AppColors.danger)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.mint, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () {
                if (_c.text == widget.pin) Navigator.pushReplacement(context, slideRoute(HomeScreen(user: widget.user)));
                else setState(() => _err = 'Incorrect PIN');
              },
              child: const Text('Unlock', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
      ),
    );
  }
}
