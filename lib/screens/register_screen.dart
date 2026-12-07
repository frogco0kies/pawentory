import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../services/inventory_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _shelterController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _shelterController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w.-]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  String? _validatePassword(String password) {
    if (password.length < 8) {
      return 'Password must be at least 8 characters long.';
    }
    if (!password.contains(RegExp(r'[A-Z]'))) {
      return 'Password must contain at least one uppercase letter (A-Z).';
    }
    if (!password.contains(RegExp(r'[a-z]'))) {
      return 'Password must contain at least one lowercase letter (a-z).';
    }
    if (!password.contains(RegExp(r'[^a-zA-Z0-9\s]'))) {
      return 'Password must contain at least one symbol (e.g. !@#\$%^&*).';
    }
    return null;
  }

  Future<void> _handleRegister() async {
    final shelterName = _shelterController.text.trim();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (shelterName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter your shelter or organization name.'),
          backgroundColor: Colors.red[700],
        ),
      );
      return;
    }

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter admin name.'),
          backgroundColor: Colors.red[700],
        ),
      );
      return;
    }

    if (email.isEmpty || !_isValidEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter a valid email address (e.g. alex@shelter.org).'),
          backgroundColor: Colors.red[700],
        ),
      );
      return;
    }

    final pwdError = _validatePassword(password);
    if (pwdError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pwdError),
          backgroundColor: Colors.red[700],
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final sId = shelterName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');

    try {
      await FirebaseService().registerUser(
        name: name,
        role: UserRole.staff,
        email: email,
        password: password,
        shelterName: shelterName,
        isAdmin: true,
      );

      InventoryService().resetToEmptyShelter();

      InventoryService().setCurrentUser(
        name,
        UserRole.staff,
        shelterId: sId,
        shelterName: shelterName,
        isAdmin: true,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Shelter "$shelterName" registered successfully! You are the Shelter Admin.',
          ),
          backgroundColor: Colors.green[700],
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Registration failed: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red[700],
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildRequirementItem(String text, bool isMet, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: isMet ? Colors.green : (isDark ? Colors.grey[500] : Colors.grey[400]),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: isMet ? (isDark ? Colors.green[300] : Colors.green[700]) : (isDark ? Colors.grey[400] : Colors.grey[600]),
              fontWeight: isMet ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: InventoryService(),
      builder: (context, _) {
        final service = InventoryService();
        final isDark = service.isDarkMode;
        final bg = isDark ? const Color(0xFF171717) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        final pwd = _passwordController.text;
        final hasMinLen = pwd.length >= 8;
        final hasUpper = pwd.contains(RegExp(r'[A-Z]'));
        final hasLower = pwd.contains(RegExp(r'[a-z]'));
        final hasSymbol = pwd.contains(RegExp(r'[^a-zA-Z0-9\s]'));

        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: bg,
            elevation: 0,
            iconTheme: IconThemeData(color: isDark ? Colors.white : const Color(0xFF483D8B)),
          ),
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Image.asset(
                      'assets/pawentory_logo_cropped.png',
                      fit: BoxFit.fitWidth,
                      width: double.infinity,
                    ),
                  ),
                  Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/pawentory_typography_logo.png',
                            height: 48,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Shelter Admin Registration.\n(Staff Credentials Only)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontStyle: FontStyle.italic,
                              color: textColor,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 28),

                          // Shelter / Organization Name Field
                          TextField(
                            controller: _shelterController,
                            style: TextStyle(color: textColor),
                            decoration: InputDecoration(
                              hintText: 'Shelter Name (e.g. Hope Animal Shelter)',
                              hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                              prefixIcon: const Icon(Icons.maps_home_work_outlined, color: Color(0xFF483D8B)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30.0),
                                borderSide: const BorderSide(color: Color(0xFF483D8B), width: 1.2),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30.0),
                                borderSide: const BorderSide(color: Color(0xFF483D8B), width: 2.0),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Staff Name Field
                          TextField(
                            controller: _nameController,
                            style: TextStyle(color: textColor),
                            decoration: InputDecoration(
                              hintText: 'Staff Name (e.g. Alex)',
                              hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                              prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF483D8B)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30.0),
                                borderSide: const BorderSide(color: Color(0xFF483D8B), width: 1.2),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30.0),
                                borderSide: const BorderSide(color: Color(0xFF483D8B), width: 2.0),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Company Email Field
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            style: TextStyle(color: textColor),
                            decoration: InputDecoration(
                              hintText: 'Company Email (e.g. alex@shelter.org)',
                              hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                              prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF483D8B)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30.0),
                                borderSide: const BorderSide(color: Color(0xFF483D8B), width: 1.2),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30.0),
                                borderSide: const BorderSide(color: Color(0xFF483D8B), width: 2.0),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Password Field
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            style: TextStyle(color: textColor),
                            decoration: InputDecoration(
                              hintText: 'Password',
                              hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                              prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF483D8B)),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30.0),
                                borderSide: const BorderSide(color: Color(0xFF483D8B), width: 1.2),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30.0),
                                borderSide: const BorderSide(color: Color(0xFF483D8B), width: 2.0),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Password Strength / Requirement Indicators
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF262626) : Colors.grey[100],
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Password Requirements:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                _buildRequirementItem('At least 8 characters', hasMinLen, isDark),
                                _buildRequirementItem('At least 1 uppercase letter (A-Z)', hasUpper, isDark),
                                _buildRequirementItem('At least 1 lowercase letter (a-z)', hasLower, isDark),
                                _buildRequirementItem('At least 1 symbol (e.g. !@#\$%^&*)', hasSymbol, isDark),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Register Enter Button
                          SizedBox(
                            width: 180,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleRegister,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF483D8B),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24.0),
                                ),
                              ),
                              child: _isLoading
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : const Text(
                                      'Register & Enter',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 120),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
