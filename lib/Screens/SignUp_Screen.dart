import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathway/Screens/Login_screeen.dart';
import 'package:pathway/Screens/OTP_Screen.dart';
import 'package:pathway/screens/home_screen.dart';
import 'package:pathway/theme/theme.dart';
import 'package:animate_do/animate_do.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen>
    with SingleTickerProviderStateMixin {
  final _formSignupKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _agreePersonalData = false;
  bool _obscureText = true;
  bool _isLoading = false;
  String? _verificationId;
  int _resendCooldown = 0;
  late Timer _timer;
  late AnimationController _controller;
  late Animation<double> _buttonAnimation;
  String _completePhoneNumber = '';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        duration: const Duration(milliseconds: 300), vsync: this);
    _buttonAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(_controller)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _controller.reverse();
      });
    _startResendTimer();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _controller.dispose();
    _timer.cancel();
    super.dispose();
  }

  void _startResendTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCooldown > 0 && mounted) {
        setState(() => _resendCooldown--);
      } else {
        _timer.cancel();
      }
    });
  }

  Future<void> _sendOtp() async {
    if (_completePhoneNumber.isEmpty || !_completePhoneNumber.startsWith('+')) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid phone number')),
        );
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: _completePhoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _handleVerificationSuccess(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          print(
              'Phone verification failed: ${e.code} - ${e.message} - Phone: $_completePhoneNumber');
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Verification failed: ${e.message ?? 'Invalid app credential. Check configuration or use a real device.'}',
                ),
                action: SnackBarAction(
                  label: 'Details',
                  onPressed: () {
                    print(
                        'Debug: Phone: $_completePhoneNumber, Verification ID: $_verificationId');
                  },
                ),
              ),
            );
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          setState(() {
            _verificationId = verificationId;
            _resendCooldown = 60;
          });
          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OTPScreen(
                  verificationId: verificationId,
                  phoneNumber: _completePhoneNumber,
                  onOtpVerified: _handleVerificationSuccess,
                  resendOtp: _resendOtp,
                  resendCooldown: _resendCooldown,
                ),
              ),
            );
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          setState(() => _verificationId = verificationId);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content:
                  Text('OTP auto-retrieval timed out. Please enter code manually.')),
            );
          }
        },
      );
    } catch (e) {
      print('Unexpected error in _sendOtp: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending OTP: $e')),
        );
      }
    } finally {
      if (context.mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_resendCooldown > 0) return;
    await _sendOtp();
  }

  Future<void> _handleVerificationSuccess(PhoneAuthCredential credential) async {
    setState(() => _isLoading = true);

    try {
      // Sign in with phone credential
      UserCredential phoneUserCredential =
      await FirebaseAuth.instance.signInWithCredential(credential);
      User? currentUser = phoneUserCredential.user;

      if (currentUser == null) {
        throw Exception('Phone authentication failed: No user returned');
      }

      // Optionally link email/password credential (if not already linked)
      try {
        AuthCredential emailCredential = EmailAuthProvider.credential(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        await currentUser.linkWithCredential(emailCredential);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use' || e.code == 'credential-already-in-use') {
          print('Email already linked or in use: ${e.message}');
          // Proceed without linking if email is already associated
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Email already in use. Proceeding without linking.')),
          );
        } else {
          rethrow; // Re-throw other authentication errors
        }
      }

      // Save user data to Firestore
      await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).set({
        'username': _nameController.text.trim(),
        'name': _nameController.text.trim(),
        'phone': _completePhoneNumber,
        'email': _emailController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'profileImageUrl': '',
        'status': 'active',
      }, SetOptions(merge: true));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign up successful')),
        );
        // Delay to ensure snackbar is visible
        await Future.delayed(const Duration(seconds: 1));
        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      print('Authentication Error: ${e.code} - ${e.message}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Authentication Error: ${e.message ?? 'Unknown error'}')),
        );
      }
    } on FirebaseException catch (e) {
      print('Firestore Error: ${e.code} - ${e.message}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Firestore Error: ${e.message ?? 'Permission denied'}')),
        );
      }
    } catch (e) {
      print('Unexpected error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (context.mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Expanded(flex: 1, child: SizedBox(height: 10)),
          Expanded(
            flex: 7,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24.0, 50.0, 24.0, 20.0),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(40.0),
                  topRight: Radius.circular(40.0),
                ),
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: _formSignupKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Get Started',
                        style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                          color: Theme.of(context).primaryColor,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 40.0),
                      FadeInUp(
                        duration: const Duration(milliseconds: 500),
                        child: TextFormField(
                          controller: _nameController,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty)
                              return 'Please enter your full name';
                            if (value.trim().length < 2)
                              return 'Name must be at least 2 characters';
                            return null;
                          },
                          decoration: InputDecoration(
                            labelText: 'Full Name',
                            hintText: 'Enter your full name',
                            prefixIcon:
                            const Icon(Icons.person, color: Color(0xFF416FDF)),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(15)),
                            filled: true,
                            fillColor: Colors.grey[10],
                          ),
                        ),
                      ),
                      const SizedBox(height: 25.0),
                      FadeInUp(
                        duration: const Duration(milliseconds: 600),
                        child: IntlPhoneField(
                          controller: _phoneController,
                          decoration: InputDecoration(
                            labelText: 'Phone Number',
                            hintText: 'Enter your phone number',
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(15)),
                            filled: true,
                            fillColor: Colors.grey[10],
                          ),
                          initialCountryCode: 'IN',
                          onChanged: (phone) =>
                              setState(() => _completePhoneNumber = phone.completeNumber),
                          validator: (phone) {
                            if (phone == null || phone.number.isEmpty)
                              return 'Please enter your phone number';
                            if (!phone.isValidNumber())
                              return 'Please enter a valid phone number';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 25.0),
                      FadeInUp(
                        duration: const Duration(milliseconds: 700),
                        child: TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty)
                              return 'Please enter your email';
                            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                                .hasMatch(value.trim())) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            labelText: 'Email',
                            hintText: 'Enter your email',
                            prefixIcon:
                            const Icon(Icons.email, color: Color(0xFF416FDF)),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(15)),
                            filled: true,
                            fillColor: Colors.grey[10],
                          ),
                        ),
                      ),
                      const SizedBox(height: 25.0),
                      FadeInUp(
                        duration: const Duration(milliseconds: 800),
                        child: TextFormField(
                          controller: _passwordController,
                          obscureText: _obscureText,
                          validator: (value) {
                            if (value == null || value.isEmpty)
                              return 'Please enter your password';
                            if (value.length < 6)
                              return 'Password must be at least 6 characters';
                            if (!RegExp(r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d@$!%*?&]{6,}$')
                                .hasMatch(value)) {
                              return 'Password must contain a letter and a number';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            labelText: 'Password',
                            hintText: 'Enter your password',
                            prefixIcon:
                            const Icon(Icons.lock, color: Color(0xFF416FDF)),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureText ? Icons.visibility : Icons.visibility_off,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.7),
                              ),
                              onPressed: () => setState(() => _obscureText = !_obscureText),
                            ),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(15)),
                            filled: true,
                            fillColor: Colors.grey[10],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24.0),
                      Row(
                        children: [
                          Checkbox(
                            value: _agreePersonalData,
                            onChanged: (value) =>
                                setState(() => _agreePersonalData = value ?? false),
                            activeColor: Theme.of(context).primaryColor,
                          ),
                          Text(
                            'I agree to the processing of ',
                            style: Theme.of(context).textTheme.bodySmall!.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.6),
                            ),
                          ),
                          Text(
                            'Personal data',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 25.0),
                      FadeInUp(
                        duration: const Duration(milliseconds: 1100),
                        child: SizedBox(
                          width: double.infinity,
                          height: 60,
                          child: GestureDetector(
                            onTapDown: (_) => _controller.forward(),
                            onTapUp: (_) {
                              _controller.reverse();
                              if (_formSignupKey.currentState!.validate() &&
                                  _agreePersonalData) {
                                _sendOtp();
                              } else if (!_agreePersonalData && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Please agree to the processing of personal data')),
                                );
                              }
                            },
                            child: ScaleTransition(
                              scale: _buttonAnimation,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _sendOtp,
                                style: ElevatedButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15)),
                                ).copyWith(
                                  backgroundColor:
                                  MaterialStateProperty.all(Colors.transparent),
                                  foregroundColor:
                                  MaterialStateProperty.all(Colors.white),
                                  overlayColor: MaterialStateProperty.all(
                                      Colors.white.withOpacity(0.1)),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Theme.of(context).primaryColor,
                                        Theme.of(context).colorScheme.secondary
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Center(
                                    child: _isLoading
                                        ? const SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2),
                                    )
                                        : const Text(
                                      'Send OTP',
                                      style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                              child: Divider(
                                  thickness: 0.7,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.3))),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              'Sign up with',
                              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.6),
                              ),
                            ),
                          ),
                          Expanded(
                              child: Divider(
                                  thickness: 0.7,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.3))),
                        ],
                      ),
                      const SizedBox(height: 30.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                              icon: Logo(Logos.facebook_f),
                              onPressed: () {},
                              color: Colors.blue),
                          IconButton(
                              icon: Logo(Logos.twitter),
                              onPressed: () {},
                              color: Colors.blue),
                          IconButton(
                              icon: Logo(Logos.google),
                              onPressed: () {},
                              color: Colors.red),
                          IconButton(
                              icon: Logo(Logos.apple),
                              onPressed: () {},
                              color: Colors.black),
                        ],
                      ),
                      const SizedBox(height: 25.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Already have an account? ',
                            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.6),
                            ),
                          ),
                          FadeIn(
                            duration: const Duration(milliseconds: 1200),
                            child: GestureDetector(
                              onTap: () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => const LoginScreen()),
                              ),
                              child: Text(
                                'Sign in',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}