import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/sync_service.dart';
import '../theme.dart';

class LoginSignupScreen extends StatefulWidget {
  final String themeName;
  const LoginSignupScreen({super.key, required this.themeName});

  @override
  State<LoginSignupScreen> createState() => _LoginSignupScreenState();
}

class _LoginSignupScreenState extends State<LoginSignupScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final SyncService _syncService = SyncService();
  
  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true; 

  Map<String, Color> get theme => AppThemes.getThemeByName(widget.themeName);

  // ---------------------------------------------------------
  // 🎨 FIXED RICH ALERT (Glassmorphism Error/Success)
  // ---------------------------------------------------------
  void _showRichAlert(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        content: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isError 
                ? Colors.redAccent.withOpacity(0.9) 
                : (theme['button'] ?? Colors.teal).withOpacity(0.9),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2), 
                blurRadius: 15, 
                offset: const Offset(0, 5),
                blurStyle: BlurStyle.normal,
              )
            ],
          ),
          child: Row(
            children: [
              Icon(
                isError ? Icons.error_outline : Icons.check_circle_outline, 
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white, 
                    fontWeight: FontWeight.w500,
                    fontFamily: 'JameelNooriNastaleeq',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // 🔑 FORGOT PASSWORD LOGIC
  // ---------------------------------------------------------
  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showRichAlert("پاس ورڈ دوبارہ ترتیب دینے کے لیے براہ کرم اپنا ای میل درج کریں۔");
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      _showRichAlert("پاس ورڈ ری سیٹ لنک آپ کے ای میل پر بھیج دیا گیا ہے۔", isError: false);
    } catch (e) {
      _showRichAlert("خرابی: ${e.toString()}");
    }
  }

  // LOGIC UNTOUCHED
  Future<void> _handleAuth() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showRichAlert("براہ کرم تمام معلومات فراہم کریں");
      return;
    }
    setState(() => _isLoading = true);
    try {
      User? user;
      if (_isLogin) {
        user = await _syncService.signIntoAccount(
          _emailController.text.trim(), 
          _passwordController.text.trim()
        );
      } else {
        user = await _syncService.signUpAccount(
          _emailController.text.trim(), 
          _passwordController.text.trim()
        );
      }
      if (user != null && mounted) {
        await _syncService.downloadNotesFromCloud();
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showRichAlert(e.toString());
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
      _showRichAlert("Google Sign-In failed");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: theme['background'],
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: theme['card']?.withOpacity(0.5),
                child: IconButton(
                  icon: Icon(Icons.close, color: theme['primary_text'], size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            pinned: true,
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  Text(
                    _isLogin ? "خوش آمدید" : "نیا اکاؤنٹ",
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'JameelNooriNastaleeq',
                      color: theme['primary_text'],
                      height: 1.2,
                    ),
                  ),
                  Text(
                    _isLogin ? "اپنا سفر جاری رکھیں" : "آج ہی شمولیت اختیار کریں",
                    style: TextStyle(
                      fontSize: 16,
                      letterSpacing: 0.5,
                      color: theme['secondary_text']?.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 48),

                  _buildRichTextField(
                    controller: _emailController,
                    label: "ای میل",
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 20),

                  _buildRichTextField(
                    controller: _passwordController,
                    label: "پاس ورڈ",
                    obscureText: _obscurePassword,
                    isPassword: true,
                    onToggleVisibility: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                  
                  // --- FORGOT PASSWORD BUTTON ---
                  if (_isLogin)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _handleForgotPassword,
                        child: Text(
                          "پاس ورڈ بھول گئے؟",
                          style: TextStyle(
                            color: theme['button'],
                            fontWeight: FontWeight.w600,
                            fontFamily: 'JameelNooriNastaleeq',
                          ),
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 40),

                  _isLoading 
                    ? Center(child: CircularProgressIndicator(color: theme['button'], strokeWidth: 2))
                    : Column(
                        children: [
                          _buildPrimaryButton(
                            label: _isLogin ? "لاگ ان کریں" : "اکاؤنٹ بنائیں",
                            onPressed: _handleAuth,
                          ),
                          const SizedBox(height: 20),
                          
                          GestureDetector(
                            onTap: () => setState(() => _isLogin = !_isLogin),
                            child: RichText(
                              text: TextSpan(
                                text: _isLogin ? "اکاؤنٹ نہیں ہے؟ " : "پہلے سے اکاؤنٹ ہے؟ ",
                                style: TextStyle(color: theme['secondary_text'], fontSize: 14),
                                children: [
                                  TextSpan(
                                    text: _isLogin ? "سائن اپ" : "لاگ ان",
                                    style: TextStyle(
                                      color: theme['button'],
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 40),
                          
                          Row(
                            children: [
                              Expanded(child: Divider(color: theme['secondary_text']?.withOpacity(0.2))),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Text("یا", style: TextStyle(color: theme['secondary_text']?.withOpacity(0.5))),
                              ),
                              Expanded(child: Divider(color: theme['secondary_text']?.withOpacity(0.2))),
                            ],
                          ),
                          
                          const SizedBox(height: 40),

                          _buildSocialButton(
                            label: "Google کے ساتھ لاگ ان",
                            onPressed: _handleGoogleSignIn,
                          ),
                        ],
                      ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRichTextField({
    required TextEditingController controller,
    required String label,
    bool obscureText = false,
    bool isPassword = false,
    VoidCallback? onToggleVisibility,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: theme['card']?.withOpacity(0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme['primary_text']!.withOpacity(0.05)),
      ),
      padding: const EdgeInsets.only(left: 20, right: 8, top: 4, bottom: 4),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: TextStyle(color: theme['primary_text'], fontSize: 16),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: theme['secondary_text']?.withOpacity(0.6), fontSize: 14),
          border: InputBorder.none,
          floatingLabelStyle: TextStyle(color: theme['button'], fontWeight: FontWeight.bold),
          suffixIcon: isPassword 
            ? IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: theme['secondary_text']?.withOpacity(0.5),
                  size: 20,
                ),
                onPressed: onToggleVisibility,
              )
            : null,
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({required String label, required VoidCallback onPressed}) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme['button']?.withOpacity(0.3) ?? Colors.black12,
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: theme['button'],
          foregroundColor: theme['text_on_button'],
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          elevation: 0,
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: 1),
        ),
      ),
    );
  }

  Widget _buildSocialButton({required String label, required VoidCallback onPressed}) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 60),
        side: BorderSide(color: theme['primary_text']!.withOpacity(0.1)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: theme['card']?.withOpacity(0.2),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.g_mobiledata, size: 35, color: Colors.red),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(color: theme['primary_text'], fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}