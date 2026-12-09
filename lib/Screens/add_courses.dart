import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/cupertino.dart';
import 'package:pathway/firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await addSampleCourses();
  print('Courses added successfully!');
}

Future<void> addSampleCourses() async {
  final courses = [
    {
      "title": "Flutter Development Bootcamp",
      "imageUrl": "https://via.placeholder.com/300",
      "instructor": "Jane Doe",
      "rating": 4.5,
      "description": "Learn Flutter from scratch.",
      "duration": "10 hours",
      "level": "Beginner",
      "price": 49.99,
      "lessons": ["Lesson 1", "Lesson 2", "Lesson 3"]
    },
    {
      "title": "Dart Programming Basics",
      "imageUrl": "https://via.placeholder.com/300",
      "instructor": "John Smith",
      "rating": 4.2,
      "description": "Master Dart fundamentals.",
      "duration": "8 hours",
      "level": "Beginner",
      "price": 39.99,
      "lessons": ["Lesson 1", "Lesson 2"]
    },
  ];

  final collection = FirebaseFirestore.instance.collection('courses');
  for (var course in courses) {
    final docRef = collection.doc(); // Auto-generates a unique ID
    await docRef.set({
      ...course,
      "createdAt": FieldValue.serverTimestamp(),
      "updatedAt": FieldValue.serverTimestamp(),
    });
    print('Added course: ${course['title']} with ID: ${docRef.id}');
  }
}