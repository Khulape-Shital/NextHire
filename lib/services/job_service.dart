import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:autojobmail/models/job_posting_model.dart';

/// Job Service for Firestore operations
/// IMPORTANT: This service requires the following setup:
/// 1. Firestore security rules configured (see DEPLOYMENT_CHECKLIST.md)
/// 2. Cloud Storage enabled for image uploads
/// 3. Composite indexes for queries with where + orderBy (auto-created on first query)
class JobService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String collectionName = 'jobPostings';

  // Create a new job posting
  Future<String> createJobPosting(JobPosting jobPosting) async {
    try {
      debugPrint('JobService: Creating job posting for ${jobPosting.recruiterEmail}');
      final data = jobPosting.toJson();
      // Remove id from data since Firestore will generate it
      data.remove('id');
      debugPrint('JobService: Data to save: $data');
      
      final docRef = await _db.collection(collectionName).add(data);
      debugPrint('JobService: Job posting created with ID: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      debugPrint('JobService ERROR creating posting: $e');
      throw Exception('Failed to create job posting: $e');
    }
  }

  // Get all job postings (for browsing)
  /// NOTE: This requires a Firestore index on createdAt
  /// Firestore will prompt to create it automatically on first query if missing
  Future<List<JobPosting>> getAllJobPostings() async {
    try {
      debugPrint('JobService: Fetching all job postings');
      final querySnapshot = await _db.collection(collectionName).orderBy('createdAt', descending: true).get();
      debugPrint('JobService: Found ${querySnapshot.docs.length} job postings');
      
      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return JobPosting.fromJson(data);
      }).toList();
    } catch (e) {
      print('JobService ERROR fetching all postings: $e');
      throw Exception('Failed to fetch job postings: $e');
    }
  }

  // Get job postings by recruiter email
  /// NOTE: This method filters in memory to avoid requiring a composite Firestore index
  /// For better performance in production, create a composite index on (recruiterEmail, createdAt)
  Future<List<JobPosting>> getJobPostingsByRecruiter(String recruiterEmail) async {
    try {
      debugPrint('JobService: Fetching postings for recruiter: $recruiterEmail');
      
      // Load all postings and filter in memory (temporary workaround)
      final querySnapshot = await _db
          .collection(collectionName)
          .orderBy('createdAt', descending: true)
          .get();
      
      // Filter by recruiter email in memory
      final filtered = querySnapshot.docs
          .where((doc) => doc.data()['recruiterEmail'] == recruiterEmail)
          .toList();
      
      debugPrint('JobService: Found ${filtered.length} postings for recruiter');
      
      return filtered.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return JobPosting.fromJson(data);
      }).toList();
    } catch (e) {
      debugPrint('JobService ERROR fetching recruiter postings: $e');
      throw Exception('Failed to fetch recruiter job postings: $e');
    }
  }

  // Get a single job posting by ID
  Future<JobPosting?> getJobPosting(String jobPostingId) async {
    try {
      final docSnapshot = await _db.collection(collectionName).doc(jobPostingId).get();
      if (docSnapshot.exists) {
        final data = docSnapshot.data()!;
        data['id'] = docSnapshot.id;
        return JobPosting.fromJson(data);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get job posting: $e');
    }
  }

  // Update a job posting
  Future<void> updateJobPosting(String jobPostingId, JobPosting jobPosting) async {
    try {
      final data = jobPosting.toJson();
      data['updatedAt'] = DateTime.now();
      data.remove('id');
      await _db.collection(collectionName).doc(jobPostingId).update(data);
    } catch (e) {
      throw Exception('Failed to update job posting: $e');
    }
  }

  // Delete a job posting
  Future<void> deleteJobPosting(String jobPostingId) async {
    try {
      await _db.collection(collectionName).doc(jobPostingId).delete();
    } catch (e) {
      throw Exception('Failed to delete job posting: $e');
    }
  }

  // Search job postings by job role
  Future<List<JobPosting>> searchByJobRole(String jobRole) async {
    try {
      final querySnapshot = await _db
          .collection(collectionName)
          .where('jobRole', isGreaterThanOrEqualTo: jobRole)
          .where('jobRole', isLessThan: jobRole + 'z')
          .orderBy('jobRole')
          .get();
      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return JobPosting.fromJson(data);
      }).toList();
    } catch (e) {
      throw Exception('Failed to search by job role: $e');
    }
  }

  // Search job postings by location
  Future<List<JobPosting>> searchByLocation(String location) async {
    try {
      final querySnapshot = await _db
          .collection(collectionName)
          .where('jobLocation', isGreaterThanOrEqualTo: location)
          .where('jobLocation', isLessThan: location + 'z')
          .orderBy('jobLocation')
          .get();
      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return JobPosting.fromJson(data);
      }).toList();
    } catch (e) {
      throw Exception('Failed to search by location: $e');
    }
  }

  // Search job postings by company name
  Future<List<JobPosting>> searchByCompanyName(String companyName) async {
    try {
      final querySnapshot = await _db
          .collection(collectionName)
          .where('companyName', isGreaterThanOrEqualTo: companyName)
          .where('companyName', isLessThan: companyName + 'z')
          .orderBy('companyName')
          .get();
      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return JobPosting.fromJson(data);
      }).toList();
    } catch (e) {
      throw Exception('Failed to search by company name: $e');
    }
  }
}
