import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final PageController _pageCtrl = PageController();
  int _slide = 0;
  bool _showForm = false, _isReg = true, _loading = false, _obscure = true;
  final _nameC = TextEditingController();
  final _phoneC = TextEditingController();
  final _passC = TextEditingController();
  String _err = '';

  final List<Map<String, dynamic>> _slides = [
    {'icon': Icons.bolt_rounded, 'title': 'Instant Real-Time Chat', 'sub': 'Crystal fast messaging, voice notes & reactions built for speed.'},
    {'icon': Icons.groups_3_rounded, 'title': 'Groups & Verified Channels', 'sub': 'Build communities, broadcast updates & connect with thousands.'},
    {'icon': Icons.verified_user_rounded, 'title': 'Private & Protected', 'sub': 'PIN lock security, instant reporting & full privacy control.'},
  ];

  Future<void> _submit() async {
    if (_phoneC.text.trim().isEmpty || _passC.text.isEmpty || (_isReg && _nameC.text.trim().isEmpty)) {
      setState(() => _err = 'Please fill all required fields');
      return;
    }
    setState(() { _loading = true; _err = ''; });
    try {
      final d = await ApiService.post(_isReg ? '/api/register' : '/api/login', {
        'name': _nameC.text.trim(),
        'phone': _phoneC.text.trim(),
        'password': _passC.text,
      });
      if (d['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_json', jsonEncode(d['user']));
        if (!mounted) return;
        Navigator.pushReplacement(context, slideRoute(HomeScreen(user: Map<String, dynamic>.from(d['user']))));
      } else {
        setState(() => _err = d['error'] ?? 'Authentication failed');
      }
    } catch (_) {
      setState(() => _err = 'Server not reachable. Check connection.');
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_showForm) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  onPageChanged: (i) => setState(() => _slide = i),
                  itemCount: _slides.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(34),
                            gradient: const LinearGradient(colors: [AppColors.mint, AppColors.cyan]),
                            boxShadow: const [BoxShadow(color: Color.fromRGBO(0, 229, 163, 0.35), blurRadius: 32, offset: Offset(0, 12))],
                          ),
                          child: Icon(_slides[i]['icon'], size: 54, color: const Color(0xFF04140E)),
                        ),
                        const SizedBox(height: 36),
                        Text(_slides[i]['title'], textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Text(_slides[i]['sub'], textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.5)),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _slide == i ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _slide == i ? AppColors.mint : AppColors.surface2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                )),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.mint,
                      foregroundColor: const Color(0xFF04140E),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () {
                      if (_slide < 2) {
                        _pageCtrl.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                      } else {
                        setState(() => _showForm = true);
                      }
                    },
                    child: Text(_slide < 2 ? 'Next' : 'Get Started', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Welcome to PulseChat', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text('Connect with your mobile number', style: TextStyle(color: AppColors.muted, fontSize: 13.5)),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [
                      _modeBtn('Register', true),
                      _modeBtn('Login', false),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  if (_isReg) ...[
                    _field(_nameC, 'Full Name', Icons.person_outline, false),
                    const SizedBox(height: 12),
                  ],
                  _field(_phoneC, 'Mobile Number', Icons.phone_android_rounded, false, type: TextInputType.phone),
                  const SizedBox(height: 12),
                  _field(_passC, 'Password', Icons.lock_outline_rounded, _obscure, suffix: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: AppColors.muted, size: 20),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  )),
                  if (_err.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_err, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
                    ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.mint,
                        foregroundColor: const Color(0xFF04140E),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.black))
                          : Text(_isReg ? 'Create Account' : 'Sign In', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeBtn(String label, bool reg) {
    final active = _isReg == reg;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() { _isReg = reg; _err = ''; }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? AppColors.mint : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(child: Text(label, style: TextStyle(color: active ? const Color(0xFF04140E) : AppColors.muted, fontWeight: FontWeight.w700))),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, IconData ico, bool obs, {TextInputType type = TextInputType.text, Widget? suffix}) {
    return TextField(
      controller: c,
      obscureText: obs,
      keyboardType: type,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.muted),
        prefixIcon: Icon(ico, color: AppColors.muted, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.bg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }
}
