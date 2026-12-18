import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String? _seededUid;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _syncPrefill(AuthService auth) {
    final uid = auth.uid;
    if (uid != null && _seededUid != uid) {
      _seededUid = uid;
      if (_nameController.text.trim().isEmpty) {
        _nameController.text =
            auth.fullName.isNotEmpty ? auth.fullName : (auth.user?.displayName ?? '');
      }
      if (_phoneController.text.trim().isEmpty && auth.phone.isNotEmpty) {
        _phoneController.text = auth.phone;
      }
    } else if (uid == null) {
      _seededUid = null;
    }
  }

  String? _validateName(String? value) {
    final v = value?.trim() ?? '';
    if (v.length < 2) {
      return 'ದಯವಿಟ್ಟು ನಿಮ್ಮ ಪೂರ್ಣ ಹೆಸರನ್ನು ನಮೂದಿಸಿ';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final raw = (value ?? '').trim();
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'ದಯವಿಟ್ಟು ಸರಿಯಾದ ೧೦ ಅಂಕಿಯ ಮೊಬೈಲ್ ಸಂಖ್ಯೆಯನ್ನು ನಮೂದಿಸಿ';
    }
    return null;
  }

  Future<void> _submitProfile(AuthService auth) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await auth.saveUserProfile(
      fullName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final secondary = Theme.of(context).colorScheme.secondary;

    _syncPrefill(auth);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF1A0F2E), const Color(0xFF0D0818)]
                : [primary.withOpacity(0.12), const Color(0xFFFFFBF4)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // App Emblem
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [primary, secondary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primary.withOpacity(0.32),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          'ॐ',
                          style: TextStyle(
                            fontSize: 42,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'ಭಾರತೀಯಂ ಗ್ರಂಥ ಸುಧಾ',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.notoSansKannada(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.amber.shade200 : primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'ವೇದ · ಉಪನಿಷತ್ · ಪುರಾಣ · ಸ್ತೋತ್ರ · ಮಂತ್ರ · ಭಜನೆ',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 28),

                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: primary.withOpacity(0.18),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: _buildCardBody(context, auth, primary, isDark),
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

  Widget _buildCardBody(
    BuildContext context,
    AuthService auth,
    Color primary,
    bool isDark,
  ) {
    if (auth.isProfileLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('ಖಾತೆಯ ವಿವರಗಳನ್ನು ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ...'),
          ],
        ),
      );
    }

    if (!auth.isSignedIn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ಸ್ವಾಗತ — ಸೈನ್ ಇನ್ ಮಾಡಿ',
            textAlign: TextAlign.center,
            style: GoogleFonts.notoSansKannada(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'ಗ್ರಂಥಾಲಯವನ್ನು ಪ್ರವೇಶಿಸಲು ಮತ್ತು ನಿಮ್ಮ ಉಳಿಸಿದ ಸ್ತೋತ್ರ ಹಾಗೂ ಶ್ಲೋಕಗಳನ್ನು ಸುರಕ್ಷಿತವಾಗಿ ಬ್ಯಾಕಪ್ ಮಾಡಲು Google ಖಾತೆಯೊಂದಿಗೆ ಲಾಗಿನ್ ಆಗಿ.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: auth.isBusy
                ? null
                : () async {
                    auth.clearError();
                    await auth.signInWithGoogle();
                  },
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: auth.isBusy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.login_rounded),
            label: Text(
              auth.isBusy
                  ? 'ಲಾಗಿನ್ ಆಗುತ್ತಿದೆ...'
                  : 'Google ಮೂಲಕ ಸೈನ್ ಇನ್ ಮಾಡಿ',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          if (auth.error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                auth.error!,
                style: const TextStyle(color: Colors.red, fontSize: 12.5),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      );
    }

    // Step 2: Collect Full Name & Mobile Number after Google Sign-In
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: primary.withOpacity(0.12),
                backgroundImage: auth.photoUrl != null
                    ? NetworkImage(auth.photoUrl!)
                    : null,
                child: auth.photoUrl == null
                    ? Icon(Icons.person_rounded, color: primary)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ಪ್ರೊಫೈಲ್ ಪೂರ್ಣಗೊಳಿಸಿ',
                      style: GoogleFonts.notoSansKannada(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (auth.email != null)
                      Text(
                        auth.email!,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: auth.isBusy ? null : () => auth.signOut(),
                child: const Text('ಬದಲಿಸಿ', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'ನಿಮ್ಮ ಪೂರ್ಣ ಹೆಸರು (Full Name) *',
              prefixIcon: const Icon(Icons.person_outline_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            validator: _validateName,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'ಮೊಬೈಲ್ ಸಂಖ್ಯೆ (Mobile Number) *',
              hintText: '+91 98XXXXXXXX',
              prefixIcon: const Icon(Icons.phone_android_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            validator: _validatePhone,
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: auth.isBusy ? null : () => _submitProfile(auth),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: auth.isBusy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.arrow_forward_rounded),
            label: Text(
              auth.isBusy
                  ? 'ಉಳಿಸಲಾಗುತ್ತಿದೆ...'
                  : 'ಮುಂದುವರಿಯಿರಿ (Save & Continue)',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          if (auth.error != null) ...[
            const SizedBox(height: 12),
            Text(
              auth.error!,
              style: const TextStyle(color: Colors.red, fontSize: 12.5),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
