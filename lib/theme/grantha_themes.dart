import 'package:flutter/material.dart';

/// Curated reading background palettes for printed-book style Grantha reading.
class GranthaReadingTheme {
  final String id;
  final String label;
  final Color background;
  final Color surface;
  final Color sidebarBg;
  final Color text;
  final Color mutedText;
  final Color moolaInk;
  final Color accent;
  final Color divider;
  final bool isDark;

  const GranthaReadingTheme({
    required this.id,
    required this.label,
    required this.background,
    required this.surface,
    required this.sidebarBg,
    required this.text,
    required this.mutedText,
    required this.moolaInk,
    required this.accent,
    required this.divider,
    required this.isDark,
  });

  static const List<GranthaReadingTheme> presets = [
    GranthaReadingTheme(
      id: 'paper',
      label: 'ಕಾಗದ',
      background: Color(0xFFFAF5E8),
      surface: Color(0xFFF2E9D5),
      sidebarBg: Color(0xFFF4ECD9),
      text: Color(0xFF231B13),
      mutedText: Color(0xFF6B5D4D),
      moolaInk: Color(0xFF8B1A1A),
      accent: Color(0xFFB44612),
      divider: Color(0xFFE0D2B8),
      isDark: false,
    ),
    GranthaReadingTheme(
      id: 'white',
      label: 'ಶ್ವೇತ',
      background: Color(0xFFFFFFFF),
      surface: Color(0xFFF4F6F9),
      sidebarBg: Color(0xFFF8F9FB),
      text: Color(0xFF1A1D23),
      mutedText: Color(0xFF64748B),
      moolaInk: Color(0xFF7C1D0C),
      accent: Color(0xFFC2410C),
      divider: Color(0xFFE2E8F0),
      isDark: false,
    ),
    GranthaReadingTheme(
      id: 'sepia',
      label: 'ತಾಳಪತ್ರ',
      background: Color(0xFFEFE1C4),
      surface: Color(0xFFE4D2AC),
      sidebarBg: Color(0xFFE8D8B5),
      text: Color(0xFF2D1C0B),
      mutedText: Color(0xFF6F5638),
      moolaInk: Color(0xFF6E160B),
      accent: Color(0xFF8C3B0C),
      divider: Color(0xFFD2BE96),
      isDark: false,
    ),
    GranthaReadingTheme(
      id: 'sage',
      label: 'ಹಸಿರು',
      background: Color(0xFFE7F0E6),
      surface: Color(0xFFD9E6D8),
      sidebarBg: Color(0xFFDFEBDE),
      text: Color(0xFF17271C),
      mutedText: Color(0xFF4E6856),
      moolaInk: Color(0xFF0D4A27),
      accent: Color(0xFF1E6E42),
      divider: Color(0xFFC2D6C2),
      isDark: false,
    ),
    GranthaReadingTheme(
      id: 'charcoal',
      label: 'ಬೂದು',
      background: Color(0xFF181A20),
      surface: Color(0xFF21242D),
      sidebarBg: Color(0xFF1C1E26),
      text: Color(0xFFE5E7EB),
      mutedText: Color(0xFF9CA3AF),
      moolaInk: Color(0xFFFDE047),
      accent: Color(0xFFF59E0B),
      divider: Color(0xFF2E3340),
      isDark: true,
    ),
    GranthaReadingTheme(
      id: 'midnight',
      label: 'ನಿಶಾ',
      background: Color(0xFF0B0B10),
      surface: Color(0xFF14141D),
      sidebarBg: Color(0xFF101018),
      text: Color(0xFFD8D8DF),
      mutedText: Color(0xFF8E90A0),
      moolaInk: Color(0xFFFDE68A),
      accent: Color(0xFFFB923C),
      divider: Color(0xFF242432),
      isDark: true,
    ),
  ];

  static GranthaReadingTheme byId(String id) {
    for (final preset in presets) {
      if (preset.id == id) return preset;
    }
    return presets.first;
  }
}
