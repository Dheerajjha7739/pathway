import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pathway/theme/theme.dart';

class ImageUploadService {
  static final FirebaseStorage _storage = FirebaseStorage.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<void> uploadImage(File? image, BuildContext context) async {
    if (image == null) {
      _showSnackBar(context, 'No image selected.');
      return;
    }

    final user = _auth.currentUser;
    if (user == null) {
      _showSnackBar(context, 'User not authenticated.');
      return;
    }

    _showSnackBar(context, 'Uploading image...');

    try {
      final ref = _storage.ref().child('profile_images/${user.uid}.jpg');
      final uploadTask = ref.putFile(image);

      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        if (snapshot.state == TaskState.running && context.mounted) {
          final progress = (snapshot.bytesTransferred ) / (snapshot.totalBytes ) * 100;
          _showSnackBar(context, 'Upload progress: $progress%');
        }
      });

      await uploadTask;
      final imageUrl = await ref.getDownloadURL();
      print('Image uploaded. URL: $imageUrl');

      final docRef = _firestore.collection('users').doc(user.uid);
      final doc = await docRef.get();
      if (!doc.exists) {
        await docRef.set({'profileImageUrl': imageUrl});
      } else {
        await docRef.update({'profileImageUrl': imageUrl});
      }
      print('Firestore updated with profileImageUrl: $imageUrl');

      if (context.mounted) {
        _showSnackBar(context, 'Profile image uploaded successfully!');
      }
    } catch (e) {
      print('Upload error: $e');
      if (context.mounted) {
        _showSnackBar(context, 'Error uploading image: $e', isError: true);
      }
    }
  }

  static Future<void> deleteImage(BuildContext context) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        _showSnackBar(context, 'User not authenticated.');
        return;
      }

      final doc = await _firestore.collection('users').doc(user.uid).get();
      final currentImageUrl = doc['profileImageUrl'] as String?;

      if (currentImageUrl != null) {
        await _storage.refFromURL(currentImageUrl).delete();
        await _firestore.collection('users').doc(user.uid).update({
          'profileImageUrl': FieldValue.delete(),
        });
        if (context.mounted) {
          _showSnackBar(context, 'Profile image deleted successfully!');
        }
      } else {
        if (context.mounted) {
          _showSnackBar(context, 'No image to delete.');
        }
      }
    } catch (e) {
      print('Delete error: $e');
      if (context.mounted) {
        _showSnackBar(context, 'Error deleting image: $e', isError: true);
      }
    }
  }

  static void _showSnackBar(BuildContext context, String message, {bool isError = false}) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : null,
        ),
      );
    }
  }
}