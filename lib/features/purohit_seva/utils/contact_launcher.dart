import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactLauncher {
  static String normalizeDigits(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 10) return '91$digits';
    return digits;
  }

  static String formatPhoneDisplay(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed;
  }

  static Future<bool> callPhone(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return false;
    final uri = Uri(scheme: 'tel', path: cleaned);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> openWhatsApp(String phone, {String? message}) async {
    final digits = normalizeDigits(phone);
    if (digits.isEmpty) return false;
    final query = message != null && message.trim().isNotEmpty
        ? '?text=${Uri.encodeComponent(message.trim())}'
        : '';
    final uri = Uri.parse('https://wa.me/$digits$query');
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static String formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  static String formatDateTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '${formatDate(dt)}, $hour12:$min $amPm';
  }

  static String formatTimeOfDay(TimeOfDay t) {
    final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final amPm = t.hour >= 12 ? 'PM' : 'AM';
    final min = t.minute.toString().padLeft(2, '0');
    return '$hour12:$min $amPm';
  }

  static String todayKey([DateTime? dt]) {
    final d = dt ?? DateTime.now();
    return '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
  }
}
