import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathway/theme/theme.dart'; // Adjust path based on your project structure

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('About'),
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0, // Matches AppBarTheme from theme.dart
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Gradient background similar to EditProfileScreen
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).colorScheme.surface.withOpacity(0.85),
                  Theme.of(context).colorScheme.primary.withOpacity(0.1),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 15.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Animated Title (1st animation, 500ms)
                FadeInUp(
                  duration: const Duration(milliseconds: 500),
                  child: Text(
                    'About LearnSphere',
                    style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 20),
                // Decorative Progress Line (no animation, like EditProfileScreen)
                Container(
                  width: 100,
                  height: 4,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Theme.of(context).primaryColor, Colors.transparent],
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                // Animated Content (2nd animation, 700ms)
                FadeInUp(
                  duration: const Duration(milliseconds: 700),
                  child: const Text(
                    'Welcome to Pathway, your personalized learning companion! '
                        'Our app is designed to empower students and educators with a wide range of courses, '
                        'interactive lessons, and progress tracking. Whether you\'re exploring new subjects or '
                        'mastering skills, LearnSphere provides a seamless educational experience. '
                        'Join our community to unlock your potential today!',
                    style: TextStyle(fontSize: 16, color: Colors.black87),
                  ),
                ),
                const SizedBox(height: 15),
                // Animated Placeholder (3rd animation, 900ms, mimicking extra field)
                FadeInUp(
                  duration: const Duration(milliseconds: 900),
                  child: const SizedBox.shrink(), // Placeholder to match structure
                ),
                const SizedBox(height: 15),
                // Animated Placeholder (4th animation, 1100ms, mimicking extra field)
                FadeInUp(
                  duration: const Duration(milliseconds: 1100),
                  child: const SizedBox.shrink(), // Placeholder to match structure
                ),
                const SizedBox(height: 30),
                // Animated Back Button (5th animation, 1300ms)
                FadeInUp(
                  duration: const Duration(milliseconds: 1300),
                  child: Container(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).primaryColor.withOpacity(0.3),
                          blurRadius: 15,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}