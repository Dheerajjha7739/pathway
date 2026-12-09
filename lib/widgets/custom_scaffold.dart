import 'package:flutter/material.dart';

class CustomScaffold extends StatelessWidget {
  const CustomScaffold({
    super.key,
    this.child,
    this.showAppBar = true,
    this.imagePath = 'assets/images/icon.png',
    this.appBarActions, // Optional actions for AppBar
    this.appBarTitle = '', // Default empty title, making it optional
    this.useImageBackground = true, // Optional parameter to toggle image background
    this.bottomNavigationBar, // Bottom navigation bar
    this.customAppBar, // Add customAppBar parameter
  });

  final Widget? child;
  final bool showAppBar;
  final String imagePath;
  final List<Widget>? appBarActions;
  final String appBarTitle; // Now used in AppBar
  final bool useImageBackground; // Toggle for background type
  final Widget? bottomNavigationBar; // Bottom navigation bar
  final PreferredSizeWidget? customAppBar; // New parameter for custom AppBar

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: customAppBar ?? // Use customAppBar if provided
          (showAppBar
              ? AppBar(
            iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: Navigator.canPop(context)
                ? IconButton(
              icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface),
              onPressed: () => Navigator.pop(context),
            )
                : null,
            title: appBarTitle.isNotEmpty
                ? Text(
              appBarTitle,
              style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            )
                : null,
            actions: appBarActions, // Add actions if provided
          )
              : null),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          if (useImageBackground)
            Image.asset(
              imagePath,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Theme.of(context).colorScheme.primary.withOpacity(0.3),
                        Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                      ],
                    ),
                  ),
                  child: const Center(child: Icon(Icons.error, color: Colors.red, size: 50)),
                );
              },
            ),
          if (!useImageBackground)
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.background, // Plain background for screens like Profile
              ),
            ),
          SafeArea(child: child ?? const SizedBox.shrink()),
        ],
      ),
      bottomNavigationBar: bottomNavigationBar, // Add the bottom navigation bar here
    );
  }
}