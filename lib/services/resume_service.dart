import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/resume_model.dart';

class ResumeService {
  static const String _resumeKey = 'saved_resumes';
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  static String? get _userId => _auth.currentUser?.uid;

  // Save resume locally
  static Future<void> saveResumeLocally(ResumeModel resume) async {
    final prefs = await SharedPreferences.getInstance();
    List<ResumeModel> resumes = await getLocalResumes();
    
    resume.updatedAt = DateTime.now();
    if (resume.id == null) {
      resume.id = DateTime.now().millisecondsSinceEpoch.toString();
      resume.createdAt = DateTime.now();
      resumes.add(resume);
    } else {
      final index = resumes.indexWhere((r) => r.id == resume.id);
      if (index != -1) {
        resumes[index] = resume;
      } else {
        resumes.add(resume);
      }
    }

    final jsonList = resumes.map((r) => r.toJson()).toList();
    await prefs.setString(_resumeKey, jsonEncode(jsonList));
  }

  // Get all local resumes
  static Future<List<ResumeModel>> getLocalResumes() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_resumeKey);
    
    if (jsonString == null) return [];

    final List<dynamic> jsonList = jsonDecode(jsonString);
    return jsonList.map((json) => ResumeModel.fromJson(json)).toList();
  }

  // Delete local resume
  static Future<void> deleteLocalResume(String id) async {
    final prefs = await SharedPreferences.getInstance();
    List<ResumeModel> resumes = await getLocalResumes();
    resumes.removeWhere((r) => r.id == id);
    
    final jsonList = resumes.map((r) => r.toJson()).toList();
    await prefs.setString(_resumeKey, jsonEncode(jsonList));
  }

  // Save resume to Firestore
  static Future<void> saveResumeToCloud(ResumeModel resume) async {
    if (_userId == null) throw Exception('User not logged in');

    resume.updatedAt = DateTime.now();
    if (resume.id == null) {
      resume.id = DateTime.now().millisecondsSinceEpoch.toString();
      resume.createdAt = DateTime.now();
    }

    await _firestore
        .collection('users')
        .doc(_userId)
        .collection('resumes')
        .doc(resume.id)
        .set(resume.toJson());
  }

  // Get all cloud resumes
  static Future<List<ResumeModel>> getCloudResumes() async {
    if (_userId == null) return [];

    final snapshot = await _firestore
        .collection('users')
        .doc(_userId)
        .collection('resumes')
        .orderBy('updatedAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => ResumeModel.fromJson(doc.data()))
        .toList();
  }

  // Delete cloud resume
  static Future<void> deleteCloudResume(String id) async {
    if (_userId == null) throw Exception('User not logged in');

    await _firestore
        .collection('users')
        .doc(_userId)
        .collection('resumes')
        .doc(id)
        .delete();
  }

  // Get a single resume by ID
  static Future<ResumeModel?> getResumeById(String id, {bool fromCloud = false}) async {
    if (fromCloud) {
      if (_userId == null) return null;
      final doc = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('resumes')
          .doc(id)
          .get();
      if (doc.exists) {
        return ResumeModel.fromJson(doc.data()!);
      }
      return null;
    } else {
      final resumes = await getLocalResumes();
      try {
        return resumes.firstWhere((r) => r.id == id);
      } catch (e) {
        return null;
      }
    }
  }
}
