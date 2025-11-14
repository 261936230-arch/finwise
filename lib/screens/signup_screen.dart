import 'package:flutter/material.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _repeatPasswordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _expenditureLimitController = TextEditingController();
  final _monthStartController = TextEditingController();

  String? _selectedCountry;
  String? _selectedCurrency;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _repeatPasswordController.dispose();
    _phoneController.dispose();
    _expenditureLimitController.dispose();
    _monthStartController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontFamily: "Inter",
      fontWeight: FontWeight.w400,
    );
    const hintStyle = TextStyle(
      color: Colors.white70,
      fontSize: 14,
      fontFamily: "Inter",
      fontWeight: FontWeight.w400,
    );
    const inputBackground = Color.fromARGB(31, 255, 255, 255);

    return Scaffold(
      backgroundColor: const Color(0xFF1C1C1E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20),
                  Text(
                    "Welcome to FinWise",
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Create an account to start managing your finances",
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.white70,
                        ),
                  ),
                  const SizedBox(height: 32),
                  _buildInput(
                    controller: _emailController,
                    hint: "Email Address",
                    keyboardType: TextInputType.emailAddress,
                    style: textStyle,
                    hintStyle: hintStyle,
                    background: inputBackground,
                  ),
                  _buildInput(
                    controller: _passwordController,
                    hint: "Password",
                    obscure: true,
                    style: textStyle,
                    hintStyle: hintStyle,
                    background: inputBackground,
                  ),
                  _buildInput(
                    controller: _repeatPasswordController,
                    hint: "Repeat Password",
                    obscure: true,
                    style: textStyle,
                    hintStyle: hintStyle,
                    background: inputBackground,
                  ),
                  _buildInput(
                    controller: _phoneController,
                    hint: "Phone Number",
                    keyboardType: TextInputType.phone,
                    style: textStyle,
                    hintStyle: hintStyle,
                    background: inputBackground,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDropdown<String>(
                          initialValue: _selectedCountry,
                          hint: "Select Country",
                          items: const ["Pakistan", "India", "USA", "UK"],
                          onChanged: (v) => setState(() => _selectedCountry = v),
                          style: textStyle,
                          hintStyle: hintStyle,
                          background: inputBackground,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildDropdown<String>(
                          initialValue: _selectedCurrency,
                          hint: "Select Currency",
                          items: const ["PKR", "USD", "EUR", "GBP"],
                          onChanged: (v) => setState(() => _selectedCurrency = v),
                          style: textStyle,
                          hintStyle: hintStyle,
                          background: inputBackground,
                        ),
                      ),
                    ],
                  ),
                  _buildInput(
                    controller: _expenditureLimitController,
                    hint: "Monthly Expenditure Limit",
                    keyboardType: TextInputType.number,
                    style: textStyle,
                    hintStyle: hintStyle,
                    background: inputBackground,
                  ),
                  _buildInput(
                    controller: _monthStartController,
                    hint: "Month Start Date",
                    keyboardType: TextInputType.number,
                    style: textStyle,
                    hintStyle: hintStyle,
                    background: inputBackground,
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3498DB),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: _isLoading ? null : _onRegister,
                      child: _isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text(
                              "Create Account",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Already have an account? ",
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Text(
                          "Sign In",
                          style: TextStyle(
                            color: Color(0xFF3498DB),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onRegister() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (_passwordController.text != _repeatPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Passwords do not match"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedCountry == null || _selectedCurrency == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select both country and currency"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Simulate network delay
      await Future.delayed(const Duration(seconds: 2));

      // TODO: Implement actual registration logic here
      debugPrint("Registering ${_emailController.text}");

      if (mounted) {
        // Navigate to dashboard or next screen
        Navigator.pushReplacementNamed(context, '/dashboard');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Registration failed: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String hint,
    bool obscure = false,
    TextInputType keyboardType = TextInputType.text,
    required TextStyle style,
    required TextStyle hintStyle,
    required Color background,
    String? Function(String?)? validator,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        style: style,
        validator: validator ?? (value) {
          if (value == null || value.isEmpty) {
            return 'This field is required';
          }
          if (keyboardType == TextInputType.emailAddress &&
              !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
            return 'Please enter a valid email';
          }
          if (obscure && value.length < 6) {
            return 'Password must be at least 6 characters';
          }
          if (keyboardType == TextInputType.number && int.tryParse(value) == null) {
            return 'Please enter a valid number';
          }
          return null;
        },
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: hintStyle,
          filled: true,
          fillColor: background,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF3498DB), width: 1),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 1),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 1),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown<T>({
    T? initialValue,
    required String hint,
    required List<T> items,
    required void Function(T?) onChanged,
    required TextStyle style,
    required TextStyle hintStyle,
    required Color background,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<T>(
        initialValue: initialValue,
        dropdownColor: const Color(0xFF1C1C1E),
        style: style,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: hintStyle,
          filled: true,
          fillColor: background,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF3498DB), width: 1),
          ),
        ),
        items: items
            .map((it) => DropdownMenuItem(
                  value: it,
                  child: Text(it.toString(), style: style),
                ))
            .toList(),
        onChanged: onChanged,
        validator: (value) => value == null ? 'This field is required' : null,
      ),
    );
  }
}