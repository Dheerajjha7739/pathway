import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pathway/Screens/Login_screeen.dart';
import 'package:pathway/Screens/image_upload_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pathway/screens/edit_profile_screen.dart';
import 'package:pathway/screens/about_screen.dart';
import 'package:pathway/screens/support_screen.dart';
import 'package:pathway/screens/privacy_policy_screen.dart';
import 'package:pathway/screens/delete_account_screen.dart';
import 'package:pathway/screens/setting_screen.dart';
import 'package:pathway/widgets/custom_scaffold.dart';
import 'package:pathway/theme/theme.dart';

class ProfileScreen extends StatefulWidget {
  final String userId;
  const ProfileScreen({super.key, required this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isUploading = false;
  String? _imageUrl = 'assets/images/profile.jpg';
  String? _username = 'User'; // Add username to state
  late Future<DocumentSnapshot> _userDataFuture;

  @override
  void initState() {
    super.initState();
    print('ProfileScreen initialized with userId: ${widget.userId}');
    _userDataFuture = _loadUserData();
  }

  Future<DocumentSnapshot> _loadUserData() async {
    try {
      print('Loading user data for userId: ${widget.userId}');
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();
      if (doc.exists) {
        setState(() {
          _imageUrl = doc['profileImageUrl'] ?? _imageUrl;
          _username = doc['username'] ?? 'User'; // Fetch username from Firestore
        });
      }
      return doc;
    } catch (e) {
      print('Error loading user data: $e');
      rethrow;
    }
  }

  Future<void> _pickImage() async {
    if (_isUploading) return;

    var storageStatus = await Permission.storage.status;
    var photosStatus = await Permission.photos.status;
    print('Initial storage status: $storageStatus');
    print('Initial photos status: $photosStatus');

    if (!storageStatus.isGranted) {
      storageStatus = await Permission.storage.request();
      print('Requested storage status: $storageStatus');
    }
    if (!photosStatus.isGranted) {
      photosStatus = await Permission.photos.request();
      print('Requested photos status: $photosStatus');
    }

    if (!storageStatus.isGranted && !photosStatus.isGranted) {
      print('Permission denied after request.');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gallery permission denied. Please check app settings.')),
        );
        await openAppSettings();
      }
      return;
    }

    final ImagePicker _picker = ImagePicker();
    print('Attempting to pick image from gallery...');
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) {
        print('Image selection cancelled or failed.');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image selection cancelled or failed.')),
          );
        }
        return;
      }

      setState(() => _isUploading = true);
      try {
        print('Uploading image: ${image.path}');
        await ImageUploadService.uploadImage(File(image.path), context);
        print('Image upload completed.');
      } catch (e) {
        print('Error uploading image: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error uploading image: $e')),
          );
        }
      } finally {
        if (context.mounted) {
          setState(() => _isUploading = false);
          setState(() {
            _userDataFuture = _loadUserData();
          });
        }
      }
    } catch (e) {
      print('ImagePicker error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open gallery: $e')),
        );
      }
    }
  }

  void _logout() {
    showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Logout'),
          content: const Text('Are you sure you want to log out?'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('No', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(true);
                if (context.mounted) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                  );
                }
              },
              child: const Text('Yes', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  ImageProvider _getProfileImage(String? path) {
    if (path != null && path.isNotEmpty) {
      try {
        return NetworkImage(path);
      } catch (e) {
        return const AssetImage('assets/images/default_profile.jpg');
      }
    }
    return const AssetImage('assets/images/profile.jpg');
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      showAppBar: false,
      useImageBackground: false,
      child: FutureBuilder<DocumentSnapshot>(
        future: _userDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, color: Colors.blue, size: 40),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            );
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('No profile data found'));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final email = data['email'] ?? 'No email';
          final phone = data['phone'] ?? 'Not set';
          final status = data['status'] ?? 'Pending';
          final profileImageUrl = data['profileImageUrl'] ?? _imageUrl;

          return SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 20),
                        width: 120,
                        child: CircleAvatar(
                          radius: 60,
                          backgroundImage: _getProfileImage(profileImageUrl),
                          backgroundColor: Colors.grey[300],
                          onBackgroundImageError: (_, __) =>
                          const Icon(Icons.person, size: 120, color: Colors.grey),
                        ),
                      ),
                      if (!_isUploading)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: IconButton(
                            icon: const Icon(Icons.camera_alt, color: Colors.white),
                            onPressed: _pickImage,
                            style: IconButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              shape: const CircleBorder(),
                              padding: const EdgeInsets.all(8),
                            ),
                          ),
                        ),
                      if (_isUploading)
                        const Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircularProgressIndicator(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _username ?? 'User', // Use username instead of name
                    style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                      color: Theme.of(context).colorScheme.onBackground,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    email,
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6),
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    phone,
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6),
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'Status: $status',
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: status == 'pending' ? Colors.orange : Colors.green,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      ProfileWidget(
                        icon: Icons.edit,
                        title: 'Edit Profile',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const EditProfileScreen()),
                        ),
                      ),
                      ProfileWidget(
                        icon: Icons.info,
                        title: 'About',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AboutScreen()),
                        ),
                      ),
                      ProfileWidget(
                        icon: Icons.headset,
                        title: 'Support',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const SupportScreen()),
                        ),
                      ),
                      ProfileWidget(
                        icon: Icons.lock,
                        title: 'Privacy',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const PrivacyPolicyScreen()),
                        ),
                      ),
                      ProfileWidget(
                        icon: Icons.delete,
                        title: 'Delete Account',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const DeleteAccountScreen()),
                        ),
                      ),
                      ProfileWidget(
                        icon: Icons.settings,
                        title: 'Settings',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const SettingScreen()),
                        ),
                      ),
                      ProfileWidget(
                        icon: Icons.logout,
                        title: 'Logout',
                        onTap: _logout,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ProfileWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;

  const ProfileWidget({super.key, required this.icon, required this.title, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Icon(icon, color: Theme.of(context).colorScheme.onBackground, size: 24),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge!.copyWith(
          color: Theme.of(context).colorScheme.onBackground,
          fontSize: 16,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 24),
      onTap: onTap ?? () {},
    );
  }
}