import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/analytics/analytics_service.dart';
import '../services/auth/auth_service.dart';
import '../services/notifications/notification_service.dart';
import '../theme.dart';
import 'forgot_password_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _signInSuccess = false; // Track successful sign-in

  final _authService = AuthService();
  final _analytics = AnalyticsService();
  final _notificationService = NotificationService();

  @override
  void initState() {
    super.initState();
     debugPrint('[LoginScreen] initState called');
    _isLoading = false;
    _signInSuccess = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
      debugPrint('[LoginScreen] didChangeDependencies - _isLoading=$_isLoading, _signInSuccess=$_signInSuccess');
    // Only reset loading state if sign-in was NOT successful
    // This prevents resetting during the transition to MainNavigationScreen
    if (mounted && _isLoading && !_signInSuccess) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
     debugPrint('[LoginScreen] dispose called');
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        await _authService.signInWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
        if (mounted) {
          setState(() => _signInSuccess = true); // Mark success
          await _analytics.logAuthEvent('user_logged_in');
          await _notificationService.scheduleDailyReminder();
        }
        // Do NOT reset _isLoading here - let AuthGate handle navigation
      } on Exception catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
        // Reset loading state on error
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _loginWithGoogle() async {
    if (_isLoading || _signInSuccess) return; // Prevent double-tap and re-entry
    debugPrint('[LoginScreen] Google button pressed');
    setState(() => _isLoading = true);
    try {
      await _authService.signInWithGoogle();
      if (!mounted) return; // Exit if widget was disposed
      debugPrint('[LoginScreen] Google sign-in completed');
      setState(() => _signInSuccess = true); // Mark success
      await _analytics.logAuthEvent('user_logged_in_google');
      // Do NOT reset _isLoading here - let AuthGate handle navigation
    } catch (e) {
      debugPrint('[LoginScreen] Google sign-in failed: $e');
      if (!mounted) return;
      
      var message = 'Google sign-in error';
      if (e is FirebaseAuthException) {
        if (e.code == 'sign_in_canceled') {
          message = 'Google sign-in canceled';
        } else {
          message = 'Google sign-in failed: ${e.code}';
        }
      } else {
        message = 'Google sign-in error: ${e.toString()}';
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      
      // Reset loading state on error
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontFamily: "Inter",
      fontWeight: FontWeight.w400,
    );
    const inputBackground = Color.fromARGB(31, 255, 255, 255);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 40.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20),
                  // FinWise Logo
                  Center(
                    child: Image.asset(
                      'assets/images/finwise_logo.png',
                      height: 120,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(Icons.account_balance_wallet, size: 80, color: Colors.white70);
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    "Login",
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                  // Email Field
                  Container(
                    decoration: BoxDecoration(
                      color: inputBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextFormField(
                      controller: _emailController,
                      style: textStyle,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'Email',
                        hintStyle: TextStyle(color: Colors.white70),
                        border: InputBorder.none,
                        prefixIcon: Icon(Icons.email_outlined, color: Colors.white70),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty || !value.contains('@')) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Password Field
                  Container(
                    decoration: BoxDecoration(
                      color: inputBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextFormField(
                      controller: _passwordController,
                      style: textStyle,
                      obscureText: true,
                      decoration: const InputDecoration(
                        hintText: 'Password',
                        hintStyle: TextStyle(color: Colors.white70),
                        border: InputBorder.none,
                        prefixIcon: Icon(Icons.lock_outline, color: Colors.white70),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your password';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Login Button
                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'Login',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                  const SizedBox(height: 16),
                  // Google Sign In Button
                  SizedBox(
                    height: 56,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _loginWithGoogle,
                      icon: const Icon(Icons.g_mobiledata, size: 28),
                      label: const Text('Sign in with Google'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: Colors.white.withOpacity(0.3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Forgot Password Link
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
                      );
                    },
                    child: const Text(
                      'Forgot password?',
                      style: TextStyle(color: AppColors.primaryColor),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Sign Up Link
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const SignUpScreen()),
                      );
                    },
                    child: const Text(
                      'Don\'t have an account? Sign Up',
                      style: TextStyle(color: AppColors.primaryColor),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Center(
                    child: Text(
                      'Developed by Rehman Ibrahim, Laraib Malik',
                      style: TextStyle(
                        color: Color.fromRGBO(255, 255, 255, 0.2),
                        fontSize: 9,
                        fontWeight: FontWeight.w100,
                      ),
                      textAlign: TextAlign.center,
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
}
