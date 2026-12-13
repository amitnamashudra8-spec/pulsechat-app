import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFF070B12);
  static const surface = Color(0xFF101722);
  static const surface2 = Color(0xFF172232);
  static const mint = Color(0xFF00E5A3);
  static const cyan = Color(0xFF00B4D8);
  static const text = Color(0xFFF3F6FA);
  static const muted = Color(0xFF8B9BB4);
  static const danger = Color(0xFFFF4764);
  static const blueTick = Color(0xFF38BDF8);
  static const border = Color.fromRGBO(255, 255, 255, 0.07);
}

class AppTheme {
  static ThemeData dark() {
    final base = ThemeData.dark();
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      primaryColor: AppColors.mint,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.mint,
        secondary: AppColors.cyan,
        surface: AppColors.surface,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg,
        elevation: 0,
        centerTitle: false,
      ),
    );
  }
}

class PulseAvatar extends StatelessWidget {
  final String? avatarBase64;
  final String name;
  final double radius;
  final bool isOnline;
  final bool hasRing;

  const PulseAvatar({
    super.key,
    this.avatarBase64,
    required this.name,
    this.radius = 25,
    this.isOnline = false,
    this.hasRing = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget av;
    MemoryImage? mem;
    if (avatarBase64 != null && avatarBase64!.isNotEmpty) {
      try {
        final raw = avatarBase64!.contains(',') ? avatarBase64!.split(',').last : avatarBase64!;
        mem = MemoryImage(base64Decode(raw));
      } catch (_) {}
    }

    av = mem != null
        ? CircleAvatar(radius: radius, backgroundImage: mem)
        : Container(
            width: radius * 2,
            height: radius * 2,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.mint, AppColors.cyan],
              ),
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: TextStyle(
                  color: const Color(0xFF04140E),
                  fontWeight: FontWeight.w800,
                  fontSize: radius * 0.78,
                ),
              ),
            ),
          );

    if (hasRing) {
      av = Container(
        padding: const EdgeInsets.all(2.5),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [AppColors.mint, AppColors.cyan]),
        ),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.bg),
          child: av,
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        av,
        if (isOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: radius * 0.5,
              height: radius * 0.5,
              decoration: BoxDecoration(
                color: AppColors.mint,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.bg, width: 2.2),
              ),
            ),
          ),
      ],
    );
  }
}

Route slideRoute(Widget page) {
  return PageRouteBuilder(
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, anim, __, child) {
      final tween = Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
          .chain(CurveTween(curve: Curves.easeOutCubic));
      return SlideTransition(position: anim.drive(tween), child: child);
    },
  );
}
