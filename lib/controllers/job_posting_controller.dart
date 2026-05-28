import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:autojobmail/models/job_posting_model.dart';
import 'package:autojobmail/services/job_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';

class JobPostingController extends GetxController {
  final JobService _jobService = JobService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  var allJobPostings = <JobPosting>[].obs;
  var myJobPostings = <JobPosting>[].obs;
  var isLoading = false.obs;
  var selectedImagePath = Rx<String?>(null);
  var uploadProgress = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    // Wait for authentication to be ready before loading
    Future.delayed(Duration(milliseconds: 500), () {
      loadAllJobPostings();
      loadMyJobPostings();
    });
  }

  // Load all job postings from database
  Future<void> loadAllJobPostings() async {
    try {
      isLoading.value = true;
      final postings = await _jobService.getAllJobPostings();
      allJobPostings.assignAll(postings);
      if (postings.isEmpty) {
        debugPrint('DEBUG: No job postings found in database');
      } else {
        debugPrint('DEBUG: Loaded ${postings.length} job postings');
      }
    } catch (e) {
      debugPrint('DEBUG ERROR loadAllJobPostings: $e');
      Get.snackbar('Error', 'Failed to load job postings.\n$e', 
          duration: Duration(seconds: 5), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }

  // Load my job postings
  Future<void> loadMyJobPostings() async {
    try {
      isLoading.value = true;
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        debugPrint('DEBUG: User not authenticated, skipping loadMyJobPostings');
        myJobPostings.clear();
        return;
      }
      debugPrint('DEBUG: Loading postings for user: ${currentUser.email}');
      final postings = await _jobService.getJobPostingsByRecruiter(currentUser.email!);
      myJobPostings.assignAll(postings);
      debugPrint('DEBUG: Loaded ${postings.length} user job postings');
    } catch (e) {
      debugPrint('DEBUG ERROR loadMyJobPostings: $e');
      Get.snackbar('Error', 'Failed to load your job postings.\n$e', 
          duration: Duration(seconds: 5), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }

  // Pick image from gallery
  Future<void> pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        selectedImagePath.value = pickedFile.path;
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to pick image: $e');
    }
  }

  // Convert image to Base64 string (stored in Firestore database)
  Future<String> encodeImageToBase64(File imageFile) async {
    try {
      debugPrint('DEBUG: Converting image to base64...');
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      debugPrint('DEBUG: Image converted to base64 (size: ${base64Image.length} chars)');
      return 'data:image/jpg;base64,$base64Image';
    } catch (e) {
      throw Exception('Failed to encode image: $e');
    }
  }

  // Create new job posting
  Future<void> createJobPosting({
    required String companyName,
    required String companyDetails,
    required String jobRole,
    required String jobLocation,
    required String jobCriteria,
    required String salary,
    required File? backgroundImage,
  }) async {
    try {
      isLoading.value = true;
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        Get.snackbar('Error', 'You must be logged in', duration: Duration(seconds: 3));
        return;
      }

      debugPrint('DEBUG: Creating job posting for user: ${currentUser.email}');

      String imageUrl = '';
      if (backgroundImage != null) {
        debugPrint('DEBUG: Encoding image to base64...');
        imageUrl = await encodeImageToBase64(backgroundImage);
        debugPrint('DEBUG: Image encoded successfully');
      }

      final jobPosting = JobPosting(
        recruiterEmail: currentUser.email!,
        companyName: companyName,
        companyDetails: companyDetails,
        backgroundImageUrl: imageUrl,
        jobRole: jobRole,
        jobLocation: jobLocation,
        jobCriteria: jobCriteria,
        salary: salary,
      );

      debugPrint('DEBUG: Saving job posting to Firestore...');
      await _jobService.createJobPosting(jobPosting);
      debugPrint('DEBUG: Job posting saved successfully');
      Get.snackbar('Success', 'Job posting created successfully',
          duration: Duration(seconds: 3));
      loadMyJobPostings();
      loadAllJobPostings();
    } catch (e) {
      debugPrint('DEBUG ERROR createJobPosting: $e');
      Get.snackbar('Error', 'Failed to create job posting.\n$e',
          duration: Duration(seconds: 5), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }

  // Update job posting
  Future<void> updateJobPosting({
    required String jobPostingId,
    required String companyName,
    required String companyDetails,
    required String jobRole,
    required String jobLocation,
    required String jobCriteria,
    required String salary,
    required JobPosting existingPosting,
    File? backgroundImage,
  }) async {
    try {
      isLoading.value = true;

      String imageUrl = existingPosting.backgroundImageUrl;
      if (backgroundImage != null) {
        debugPrint('DEBUG: Encoding updated image to base64...');
        imageUrl = await encodeImageToBase64(backgroundImage);
        debugPrint('DEBUG: Image encoded successfully');
      }

      final updatedPosting = existingPosting.copyWith(
        companyName: companyName,
        companyDetails: companyDetails,
        backgroundImageUrl: imageUrl,
        jobRole: jobRole,
        jobLocation: jobLocation,
        jobCriteria: jobCriteria,
        salary: salary,
        updatedAt: DateTime.now(),
      );

      await _jobService.updateJobPosting(jobPostingId, updatedPosting);
      Get.snackbar('Success', 'Job posting updated successfully');
      loadMyJobPostings();
      loadAllJobPostings();
    } catch (e) {
      Get.snackbar('Error', 'Failed to update job posting: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Delete job posting
  Future<void> deleteJobPosting(String jobPostingId) async {
    try {
      isLoading.value = true;
      await _jobService.deleteJobPosting(jobPostingId);
      Get.snackbar('Success', 'Job posting deleted successfully');
      loadMyJobPostings();
      loadAllJobPostings();
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete job posting: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Search by job role
  Future<void> searchByJobRole(String jobRole) async {
    try {
      isLoading.value = true;
      final results = await _jobService.searchByJobRole(jobRole);
      allJobPostings.assignAll(results);
    } catch (e) {
      Get.snackbar('Error', 'Failed to search: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Search by location
  Future<void> searchByLocation(String location) async {
    try {
      isLoading.value = true;
      final results = await _jobService.searchByLocation(location);
      allJobPostings.assignAll(results);
    } catch (e) {
      Get.snackbar('Error', 'Failed to search: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Search by company name
  Future<void> searchByCompanyName(String companyName) async {
    try {
      isLoading.value = true;
      final results = await _jobService.searchByCompanyName(companyName);
      allJobPostings.assignAll(results);
    } catch (e) {
      Get.snackbar('Error', 'Failed to search: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Local search in all postings (client-side search)
  void localSearch(String query) {
    if (query.isEmpty) {
      loadAllJobPostings();
      return;
    }
    final filtered = allJobPostings.where((posting) {
      final queryLower = query.toLowerCase();
      return posting.jobRole.toLowerCase().contains(queryLower) ||
          posting.jobLocation.toLowerCase().contains(queryLower) ||
          posting.companyName.toLowerCase().contains(queryLower) ||
          posting.salary.toLowerCase().contains(queryLower);
    }).toList();
    allJobPostings.assignAll(filtered);
  }

  // Reset selected image
  void resetImage() {
    selectedImagePath.value = null;
  }
}
