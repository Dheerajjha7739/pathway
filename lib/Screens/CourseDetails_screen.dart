import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:pathway/theme/theme.dart';
import 'package:url_launcher/url_launcher.dart';

class CourseDetailsScreen extends ConsumerStatefulWidget {
  final String courseId;

  const CourseDetailsScreen({super.key, required this.courseId});

  @override
  ConsumerState<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends ConsumerState<CourseDetailsScreen> {
  bool _isEnrolled = false;
  double _progress = 0.0;
  bool _isChecking = true;
  late Razorpay _razorpay;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    _checkEnrollmentStatus();
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Payment Successful! ID: ${response.paymentId}')),
    );
    // Automatically enroll after successful payment
    _enrollUser();
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Payment Failed: ${response.message}')),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('External Wallet: ${response.walletName}')),
    );
  }

  Future<void> _checkEnrollmentStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isChecking = false);
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('enrolled_courses')
          .doc(widget.courseId)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _isEnrolled = true;
          _progress = (data['progress'] ?? 0.0).toDouble();
        });
      }
    } catch (e) {
      print('Error checking enrollment: $e');
    } finally {
      setState(() => _isChecking = false);
    }
  }

  Future<void> _enrollUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isChecking = true);

    try {
      final enrollmentRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('enrolled_courses')
          .doc(widget.courseId);

      // Get course data
      final courseSnap = await FirebaseFirestore.instance
          .collection('courses')
          .doc(widget.courseId)
          .get();

      if (!courseSnap.exists) return;

      final courseData = courseSnap.data()!;

      await enrollmentRef.set({
        'title': courseData['title'] ?? 'Untitled Course',
        'imageUrl': courseData['imageUrl'] ?? '',
        'rating': courseData['rating'] ?? 0.0,
        'progress': 0.0,
        'enrolledAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _isEnrolled = true;
        _progress = 0.0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enrolled successfully!')),
      );
    } catch (e) {
      print('Enrollment error: $e');
    } finally {
      setState(() => _isChecking = false);
    }
  }

  void _openRazorpayCheckout(double amount, String title) {
    final user = FirebaseAuth.instance.currentUser;

    var options = {
      'key': 'rzp_test_RtuWFWfcMSEgcS', // ← Replace with your Razorpay Test Key
      'amount': (amount * 100).toInt(), // amount in paise
      'name': 'Pathway',
      'description': 'Purchase: $title',
      'timeout': 300,
      'prefill': {
        'contact': user?.phoneNumber ?? '',
        'email': user?.email ?? '',
        'name': user?.displayName ?? 'User',
      },
      'theme': {'color': '#416FDF'},
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error opening payment: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Course Details'),
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {},
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('courses')
            .doc(widget.courseId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting || _isChecking) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error, size: 64, color: Colors.red),
                  SizedBox(height: 16),
                  Text('Course not found', style: TextStyle(fontSize: 18)),
                ],
              ),
            );
          }

          final courseData = snapshot.data!.data() as Map<String, dynamic>;

          // Safe field extraction
          final String title = courseData['title'] as String? ?? 'Untitled Course';
          final String description = courseData['description'] as String? ?? 'No description available';
          final String imageUrl = courseData['imageUrl'] as String? ?? '';
          final double rating = (courseData['rating'] as num?)?.toDouble() ?? 0.0;
          final String instructor = courseData['instructor'] as String? ?? 'Unknown Instructor';
          final String duration = courseData['duration'] as String? ?? 'Unknown Duration';
          final String level = courseData['level'] as String? ?? 'Beginner';
          final double price = (courseData['price'] as num?)?.toDouble() ?? 0.0;

          // Safe lessons
          List<String> lessons = <String>[];
          final rawLessons = courseData['lessons'];
          if (rawLessons is List) {
            lessons = rawLessons.map((e) => e.toString()).toList();
          } else if (rawLessons is String && rawLessons.isNotEmpty) {
            lessons = rawLessons.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 220,
                  width: double.infinity,
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey[300],
                      child: const Icon(Icons.broken_image, size: 60),
                    ),
                  )
                      : Container(
                    color: Colors.grey[300],
                    child: const Icon(Icons.image, size: 60),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.star, color: Colors.amber, size: 20),
                              const SizedBox(width: 4),
                              Text(
                                rating.toStringAsFixed(1),
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('By $instructor', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                      const SizedBox(height: 16),
                      Text(description, style: const TextStyle(fontSize: 16, height: 1.5)),
                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Expanded(child: _InfoCard(icon: Icons.schedule, title: 'Duration', value: duration)),
                          const SizedBox(width: 12),
                          Expanded(child: _InfoCard(icon: Icons.school, title: 'Level', value: level)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _InfoCard(icon: Icons.monetization_on, title: 'Price', value: '\$${price.toStringAsFixed(2)}')),
                          Expanded(child: _InfoCard(icon: Icons.play_lesson, title: 'Lessons', value: '${lessons.length}')),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // Payment / Enrollment Button
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isChecking ? null : () async {
                            if (_isEnrolled) {
                              _enrollUser(); // Unenroll
                            } else if (price > 0) {
                              final String paymentLink = 'https://razorpay.me/@dheerajjha'; // Your link
                              final Uri url = Uri.parse(paymentLink);
                              if (await canLaunchUrl(url)) {
                                await launchUrl(url, mode: LaunchMode.externalApplication);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Could not open payment link')),
                                );
                              }
                            } else {
                              _enrollUser(); // Free course
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isEnrolled ? Colors.redAccent : Theme.of(context).primaryColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isChecking
                              ? const CircularProgressIndicator(color: Colors.white)
                              : Text(
                            _isEnrolled
                                ? 'Leave Course'
                                : price > 0
                                ? 'Buy Now ₹${price.toStringAsFixed(0)}'
                                : 'Enroll Free',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      if (_isEnrolled)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.withOpacity(0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Your Progress', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              LinearProgressIndicator(
                                value: _progress / 100,
                                backgroundColor: Colors.grey[300],
                                color: Colors.green,
                                minHeight: 10,
                              ),
                              const SizedBox(height: 8),
                              Text('${_progress.toStringAsFixed(0)}% Complete'),
                            ],
                          ),
                        ),

                      const SizedBox(height: 24),

                      if (_isEnrolled && lessons.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Course Lessons', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: lessons.length,
                              separatorBuilder: (context, index) => const Divider(),
                              itemBuilder: (context, index) {
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Theme.of(context).primaryColor.withOpacity(0.2),
                                    child: Text('${index + 1}', style: TextStyle(color: Theme.of(context).primaryColor)),
                                  ),
                                  title: Text(lessons[index]),
                                  subtitle: const Text('Tap to start'),
                                  trailing: const Icon(Icons.play_circle_outline),
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Opening ${lessons[index]}')),
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InfoCard({required this.icon, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        children: [
          Icon(icon, color: Theme.of(context).primaryColor, size: 28),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }
}