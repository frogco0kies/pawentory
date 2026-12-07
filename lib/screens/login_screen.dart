import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../services/inventory_service.dart';
import 'home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController(text: 'Sarah');
  final TextEditingController _passwordController = TextEditingController();
  UserRole _selectedRole = UserRole.volunteer;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final name = _nameController.text.trim();
    final pwd = _passwordController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter your ${_selectedRole == UserRole.staff ? "staff name/email" : "volunteer name"}.'),
          backgroundColor: Colors.red[700],
        ),
      );
      return;
    }

    if (pwd.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter your password.'),
          backgroundColor: Colors.red[700],
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Authenticate strictly against Firestore Database
      final authResult = await FirebaseService().authenticateUser(
        nameOrEmail: name,
        password: pwd,
        role: _selectedRole,
      );

      if (authResult != null) {
        InventoryService().setCurrentUser(
          authResult.name,
          authResult.role,
          shelterId: authResult.shelterId,
          shelterName: authResult.shelterName,
          isAdmin: authResult.isAdmin,
        );
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Access Denied: Invalid name/email or password for ${_selectedRole == UserRole.staff ? "Staff" : "Volunteer"}.'),
              backgroundColor: Colors.red[700],
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Login Error: $e'),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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

        return Scaffold(
          backgroundColor: bg,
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
                          const SizedBox(height: 10),
                          Image.asset(
                            'assets/pawentory_typography_logo.png',
                            height: 48,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Welcome back.\nEnter user profile & password.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontStyle: FontStyle.italic,
                              color: textColor,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Role Selection Toggle
                          SegmentedButton<UserRole>(
                            segments: const [
                              ButtonSegment<UserRole>(
                                value: UserRole.volunteer,
                                label: Text('Volunteer'),
                                icon: Icon(Icons.favorite_outline),
                              ),
                              ButtonSegment<UserRole>(
                                value: UserRole.staff,
                                label: Text('Staff'),
                                icon: Icon(Icons.badge_outlined),
                              ),
                            ],
                            selected: {_selectedRole},
                            onSelectionChanged: (newSelection) {
                              setState(() {
                                _selectedRole = newSelection.first;
                              });
                            },
                            style: SegmentedButton.styleFrom(
                              selectedBackgroundColor: const Color(0xFF483D8B),
                              selectedForegroundColor: Colors.white,
                              foregroundColor: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Name / Email Input Field
                          TextField(
                            controller: _nameController,
                            style: TextStyle(color: textColor),
                            decoration: InputDecoration(
                              hintText: _selectedRole == UserRole.staff ? 'Staff Name or Email' : 'Volunteer Name (e.g. Sarah)',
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
                          const SizedBox(height: 14),

                          // Password Input Field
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
                          const SizedBox(height: 24),

                          // Enter Button
                          SizedBox(
                            width: 160,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF483D8B),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24.0),
                                ),
                              ),
                              child: _isLoading
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : const Text(
                                      'Enter',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Link to Register Screen
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const RegisterScreen()),
                              );
                            },
                            child: const Text(
                              "Register New Shelter (Shelter Admin Only)",
                              style: TextStyle(color: Color(0xFF483D8B), fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ),
                          const SizedBox(height: 100),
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
