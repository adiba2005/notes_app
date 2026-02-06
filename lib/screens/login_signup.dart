import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme.dart';
import '../services/sync_service.dart';

class LoginSignupScreen extends StatefulWidget {
  final String themeName;
  const LoginSignupScreen({super.key, required this.themeName});

  @override
  State<LoginSignupScreen> createState() => _LoginSignupScreenState();
}

class _LoginSignupScreenState extends State<LoginSignupScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  final _syncService = SyncService();

  Map<String, Color> get theme => AppThemes.getThemeByName(widget.themeName);

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.right),
        backgroundColor: theme['button'],
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _authenticate() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('براہ کرم تمام معلومات درج کریں');
      return;
    }

    setState(() => _isLoading = true);
    try {
      User? user;
      if (_isLogin) {
        user = await _syncService.signIntoAccount(email, password);
      } else {
        user = await _syncService.signUpAccount(email, password);
      }

      if (user != null && mounted) {
        // Essential: Wait for notes to download so the user sees them immediately
        await _syncService.downloadNotesFromCloud();
        Navigator.pop(context, true); 
      }
    } catch (e) {
      _showSnackBar('غلطی: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      final user = await _syncService.signInWithGoogle();
      if (user != null && mounted) {
        await _syncService.downloadNotesFromCloud();
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showSnackBar('Google سائن ان میں دشواری');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: theme['background'],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: theme['primary_text']),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme['button']?.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.auto_awesome_rounded, size: 60, color: theme['button']),
              ),
              const SizedBox(height: 24),
              Text(
                _isLogin ? 'خوش آمدید' : 'نیا اکاؤنٹ',
                style: TextStyle(
                  fontSize: 32,
                  color: theme['primary_text'],
                  fontFamily: 'JameelNooriNastaleeq',
                ),
              ),
              const SizedBox(height: 40),
              _buildTextField(
                controller: _emailController,
                hint: 'ای میل ایڈریس',
                icon: Icons.alternate_email_rounded,
                obscure: false,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _passwordController,
                hint: 'پاس ورڈ',
                icon: Icons.lock_open_rounded,
                obscure: _obscurePassword,
                isPassword: true,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme['button'],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _isLoading ? null : _authenticate,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(_isLogin ? 'لاگ ان کریں' : 'اکاؤنٹ بنائیں', 
                          style: TextStyle(color: theme['text_on_button'])),
                ),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => setState(() => _isLogin = !_isLogin),
                child: Text(
                  _isLogin ? "اکاؤنٹ نہیں ہے؟ سائن اپ کریں" : "پہلے سے اکاؤنٹ ہے؟ لاگ ان کریں",
                  style: TextStyle(color: theme['secondary_text']),
                ),
              ),
              const SizedBox(height: 30),
              const Divider(),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                icon: const Icon(Icons.login),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  side: BorderSide(color: theme['button']!),
                ),
                onPressed: _isLoading ? null : _handleGoogleSignIn,
                label: Text('Google کے ساتھ سائن ان کریں', style: TextStyle(color: theme['primary_text'])),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required bool obscure,
    bool isPassword = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: theme['card'],
        borderRadius: BorderRadius.circular(16),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        textAlign: TextAlign.right,
        style: TextStyle(color: theme['primary_text']),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: theme['secondary_text']?.withOpacity(0.5)),
          prefixIcon: isPassword 
            ? IconButton(
                icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: theme['secondary_text']),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              )
            : Icon(icon, color: theme['secondary_text']),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(18),
        ),
      ),
    );
  }
}