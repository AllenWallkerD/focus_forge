import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';

import 'package:pixelarticons/pixel.dart';
import '../data/auth_repository.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailOrUsernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();
  bool _isLoading = false;
  bool _isSignUp = false;
  bool _obscurePassword = true;
  String? _error;

  AuthRepository get _authRepo => ref.read(authRepositoryProvider);

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return _isSignUp ? 'Email is required' : null;
    }
    if (_isSignUp &&
        !RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$')
            .hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (!_isSignUp) return null;
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    if (!RegExp(r'[A-Z]').hasMatch(value))
      return 'Include at least one uppercase letter';
    if (!RegExp(r'[0-9]').hasMatch(value))
      return 'Include at least one number';
    return null;
  }

  String? _validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) return 'Username is required';
    if (value.trim().length < 3)
      return 'Username must be at least 3 characters';
    if (value.trim().length > 20)
      return 'Username must be under 20 characters';
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value.trim())) {
      return 'Only letters, numbers, and underscores';
    }
    return null;
  }

  String _friendlyError(String raw) {
    if (raw.contains('Invalid login credentials'))
      return 'Wrong email/username or password';
    if (raw.contains('User already registered'))
      return 'An account with this email already exists';
    if (raw.contains('Email rate limit exceeded'))
      return 'Too many attempts. Try again later';
    if (raw.contains('duplicate key') && raw.contains('username'))
      return 'Username is already taken';
    return 'Something went wrong. Please try again';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      if (_isSignUp) {
        final email = _emailOrUsernameController.text.trim();
        final username = _usernameController.text.trim();
        final password = _passwordController.text;

        if (await _authRepo.isUsernameTaken(username)) {
          setState(() {
            _error = 'Username is already taken';
            _isLoading = false;
          });
          return;
        }

        await _authRepo.signUp(
          email: email,
          password: password,
          username: username,
        );
      } else {
        final input = _emailOrUsernameController.text.trim();
        final password = _passwordController.text;

        String email = input;

        if (!input.contains('@')) {
          final lookedUp = await _authRepo.getEmailByUsername(input);
          if (lookedUp == null) {
            setState(() {
              _error = 'Incorrect username/email or password';
              _isLoading = false;
            });
            return;
          }
          email = lookedUp;
        }

        await _authRepo.signIn(email: email, password: password);
      }

      if (mounted) context.go('/');
    } catch (e) {
      if (_isSignUp) {
        setState(() => _error = _friendlyError(e.toString()));
      } else {
        setState(() => _error = 'Incorrect username/email or password');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailOrUsernameController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 60),

                // Logo area
                Icon(
                  Pixel.buildings,
                  size: 64,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Focus Forge',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Build your city. One focus session at a time.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textLight,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),

                // Username field (sign up only)
                if (_isSignUp) ...[
                  TextFormField(
                    controller: _usernameController,
                    validator: _validateUsername,
                    decoration: InputDecoration(
                      labelText: 'Username',
                      hintText: 'e.g. almas_dev',
                      prefixIcon: const Icon(Pixel.user),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Email or Username field
                TextFormField(
                  controller: _emailOrUsernameController,
                  validator: _validateEmail,
                  keyboardType: _isSignUp
                      ? TextInputType.emailAddress
                      : TextInputType.text,
                  decoration: InputDecoration(
                    labelText: _isSignUp ? 'Email' : 'Email or Username',
                    prefixIcon: const Icon(Pixel.mail),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Password field
                TextFormField(
                  controller: _passwordController,
                  validator: _validatePassword,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Pixel.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Pixel.eyeclosed
                            : Pixel.eye,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                // Forgot password (login only)
                if (!_isSignUp)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _showForgotPassword,
                      child: Text(
                        'Forgot Password?',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),

                // Error message
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _error!,
                        style:
                            TextStyle(color: AppColors.accent, fontSize: 13),
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                // Submit button
                ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : Text(
                          _isSignUp ? 'Sign Up' : 'Log In',
                          style: const TextStyle(fontSize: 16),
                        ),
                ),
                const SizedBox(height: 12),

                // Toggle sign up / login
                TextButton(
                  onPressed: () => setState(() {
                    _isSignUp = !_isSignUp;
                    _error = null;
                    _formKey.currentState?.reset();
                  }),
                  child: Text(
                    _isSignUp
                        ? 'Already have an account? Log In'
                        : "Don't have an account? Sign Up",
                    style: TextStyle(color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showForgotPassword() {
    final resetEmailController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Reset Password',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter your email and we\'ll send you a reset link.',
              style: TextStyle(color: AppColors.textLight),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: resetEmailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email',
                prefixIcon: const Icon(Icons.mail_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final email = resetEmailController.text.trim();
                if (email.isEmpty) return;

                try {
                  await _authRepo.resetPassword(email);
                  if (sheetContext.mounted) {
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Reset link sent! Check your email.'),
                      ),
                    );
                  }
                } catch (e) {
                  if (sheetContext.mounted) {
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Could not send reset email. Try again.'),
                      ),
                    );
                  }
                }
              },
              child: const Text('Send Reset Link'),
            ),
          ],
        ),
      ),
    );
  }
}
