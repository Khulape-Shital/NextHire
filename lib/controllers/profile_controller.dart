import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:autojobmail/models/user_profile_model.dart';
import 'package:autojobmail/services/profile_service.dart';
import 'package:autojobmail/services/gemini_resume_service.dart';
import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:path/path.dart' as p;
import 'dart:async';

class ProfileController extends GetxController {
  final ProfileService _profileService = ProfileService();
  final GeminiResumeService _geminiService = GeminiResumeService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Resume upload state (for UI)
  var isUploadingResume = false.obs;

  // Observables
  var userProfile = Rx<UserProfile?>(null);
  var candidateProfiles = <UserProfile>[].obs;
  var filteredCandidates = <UserProfile>[].obs;
  // Cache resume text extracted from inline PDFs so ATS scoring can use it.
  final Map<String, String> _resumeTextCache = {};
  // Holds the base list that a user text-search should refine (used to allow
  // searching within the current filtered view, such as after ATS/AI filtering).
  final List<UserProfile> _searchBase = [];
  var isLoading = false.obs;
  var isGeminiLoading = false.obs;
  var geminiProgress = 0.obs;
  var geminiTotal = 0.obs;
  var selectedCandidates = <String>[].obs; // For bulk email selection
  // Map candidateId -> reasoning returned by Gemini
  var geminiReasonings = <String, String>{}.obs;

  // Current user info
  User? get currentUser => _auth.currentUser;

  @override
  void onInit() {
    super.onInit();
    // Load profile for current auth user and listen for auth changes
    Future.delayed(const Duration(milliseconds: 500), () {
      if (currentUser != null) loadUserProfile();
    });

    _authSubscription = _auth.authStateChanges().listen((user) {
      // Clear cached state immediately to avoid showing previous user's data
      userProfile.value = null;
      candidateProfiles.clear();
      filteredCandidates.clear();
      selectedCandidates.clear();
      geminiReasonings.clear();

      if (user != null) {
        // Load profile for the newly-signed-in user using explicit uid
        loadUserProfile(userId: user.uid);
      }
    });
  }

  StreamSubscription<User?>? _authSubscription;

  // Upload resume file to Firestore as inline document (avoids Firebase Storage)
  // Returns a reference string like "inline://<docId>" on success
  Future<String?> uploadResume(String filePath) async {
    try {
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('File does not exist at path: $filePath');
      }

      final bytes = await file.readAsBytes();
      return await _storeResumeBytes(bytes, p.basename(filePath));
    } catch (e) {
      debugPrint('DEBUG ERROR uploadResume - General: $e');
      Get.snackbar('Error', 'Failed to upload resume: $e', duration: const Duration(seconds: 5));
      return null;
    }
  }

  // Upload resume using bytes (cross-platform safe)
  Future<String?> uploadResumeBytes({required Uint8List bytes, required String fileName}) async {
    try {
      if (currentUser == null) {
        Get.snackbar('Auth Error', 'Please log in first');
        return null;
      }
      if (bytes.isEmpty) {
        Get.snackbar('Error', 'File is empty, cannot upload');
        return null;
      }
      return await _storeResumeBytes(bytes, fileName);
    } catch (e) {
      debugPrint('DEBUG ERROR uploadResumeBytes - General: $e');
      Get.snackbar('Error', 'Upload failed: $e', duration: const Duration(seconds: 5));
      return null;
    }
  }

  // Internal helper: store bytes into Firestore (inline or chunked)
  Future<String?> _storeResumeBytes(Uint8List bytes, String fileName) async {
    try {
      isUploadingResume.value = true;
      final owner = currentUser!.uid;
      final docRef = _firestore.collection('resumes').doc();

      // Enforce PDF only
      final ext = p.extension(fileName).toLowerCase();
      if (!ext.contains('pdf')) {
        throw Exception('Only PDF files are supported');
      }

      const int chunkSize = 300 * 1024; // 300 KB
      if (bytes.lengthInBytes <= chunkSize) {
        final base64Data = base64Encode(bytes);
        await docRef.set({
          'ownerId': owner,
          'filename': fileName,
          'contentBase64': base64Data,
          'contentType': 'application/pdf',
          'chunked': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        final totalChunks = (bytes.lengthInBytes / chunkSize).ceil();
        await docRef.set({
          'ownerId': owner,
          'filename': fileName,
          'contentType': 'application/pdf',
          'chunked': true,
          'chunkCount': totalChunks,
          'createdAt': FieldValue.serverTimestamp(),
        });

        for (int i = 0; i < totalChunks; i++) {
          final start = i * chunkSize;
          final end = ((i + 1) * chunkSize).clamp(0, bytes.lengthInBytes);
          final slice = bytes.sublist(start, end);
          final chunkBase64 = base64Encode(slice);
          await docRef.collection('chunks').doc(i.toString()).set({
            'index': i,
            'data': chunkBase64,
          });
        }
      }

      // Attempt to extract text from the PDF bytes and store it for fast indexing/search.
      try {
        final extracted = _extractTextFromPdfBytes(bytes);
        if (extracted.trim().isNotEmpty) {
          await docRef.update({'contentText': extracted});
        }
      } catch (e) {
        debugPrint('DEBUG: Failed to extract and save resume text: $e');
      }

      Get.snackbar('Success', 'Resume saved', backgroundColor: Colors.green, colorText: Colors.white, duration: const Duration(seconds: 2));
      return 'inline://${docRef.id}';
    } on FirebaseException catch (e) {
      debugPrint('DEBUG ERROR _storeResumeBytes - Firebase: ${e.code} ${e.message}');
      Get.snackbar('Storage Error', e.message ?? 'Firestore error', duration: const Duration(seconds: 5));
      return null;
    } catch (e) {
      debugPrint('DEBUG ERROR _storeResumeBytes - General: $e');
      Get.snackbar('Error', 'Failed to save resume: $e', duration: const Duration(seconds: 5));
      return null;
    } finally {
      isUploadingResume.value = false;
    }
  }

  // Retrieve an inline resume (either single doc or chunked) and write to temp file
  Future<File?> getInlineResumeFile(String inlineId) async {
    try {
      final doc = await _firestore.collection('resumes').doc(inlineId).get();
      if (!doc.exists) return null;
      final data = doc.data()!;
      final filename = data['filename'] as String? ?? '${inlineId}.pdf';
      Uint8List bytes;
      if (data['chunked'] == true) {
        final chunksSnap = await doc.reference.collection('chunks').orderBy('index').get();
        final buffer = <int>[];
        for (final c in chunksSnap.docs) {
          final b64 = c.data()['data'] as String? ?? '';
          final chunkBytes = base64Decode(b64);
          buffer.addAll(chunkBytes);
        }
        bytes = Uint8List.fromList(buffer);
      } else {
        final b64 = data['contentBase64'] as String? ?? '';
        bytes = base64Decode(b64);
      }

      final dir = await getTemporaryDirectory();
      final outPath = p.join(dir.path, filename);
      final outFile = File(outPath);
      debugPrint('DEBUG: Writing inline resume file: doc=$inlineId filename=$filename bytes=${bytes.lengthInBytes} outPath=$outPath');
      await outFile.writeAsBytes(bytes, flush: true);
      final exists = await outFile.exists();
      debugPrint('DEBUG: Wrote file exists=$exists path=$outPath');
      return outFile;
    } catch (e) {
      debugPrint('DEBUG ERROR getInlineResumeFile: $e');
      Get.snackbar('Error', 'Could not load resume: $e', duration: const Duration(seconds: 5));
      return null;
    }
  }

  Future<String> _getResumeTextFromInlineId(String inlineId) async {
    if (_resumeTextCache.containsKey(inlineId)) {
      return _resumeTextCache[inlineId]!;
    }

    try {
      final doc = await _firestore.collection('resumes').doc(inlineId).get();
      if (!doc.exists) return '';
      final data = doc.data();
      if (data == null) return '';

      final contentText = (data['contentText'] as String?)?.trim();
      if (contentText != null && contentText.isNotEmpty) {
        _resumeTextCache[inlineId] = contentText;
        return contentText;
      }

      Uint8List bytes;
      if (data['chunked'] == true) {
        final chunksSnap = await doc.reference.collection('chunks').orderBy('index').get();
        final buffer = <int>[];
        for (final c in chunksSnap.docs) {
          final b64 = c.data()['data'] as String? ?? '';
          buffer.addAll(base64Decode(b64));
        }
        bytes = Uint8List.fromList(buffer);
      } else {
        final b64 = data['contentBase64'] as String? ?? '';
        bytes = base64Decode(b64);
      }

      final extracted = _extractTextFromPdfBytes(bytes);
      if (extracted.isNotEmpty) {
        _resumeTextCache[inlineId] = extracted;
      }
      return extracted;
    } catch (e) {
      debugPrint('DEBUG ERROR _getResumeTextFromInlineId: $e');
      return '';
    }
  }

  Future<String> _getCandidateResumeText(UserProfile candidate) async {
    if (candidate.resumeUrl == null || !candidate.resumeUrl!.startsWith('inline://')) {
      return '';
    }
    final inlineId = candidate.resumeUrl!.replaceFirst('inline://', '');
    if (inlineId.isEmpty) return '';
    return await _getResumeTextFromInlineId(inlineId);
  }

  Future<double> _calculateAtsScoreAsync(UserProfile candidate, String jobDescription) async {
    final resumeText = await _getCandidateResumeText(candidate);
    return calculateAtsScore(candidate, jobDescription, resumeText: resumeText);
  }

  // Extract text from PDF bytes using Syncfusion with a fallback heuristic.
  String _extractTextFromPdfBytes(Uint8List bytes) {
    try {
      final doc = PdfDocument(inputBytes: bytes);
      try {
        final extractor = PdfTextExtractor(doc);
        final text = extractor.extractText();
        if (text.trim().isNotEmpty) {
          return text.replaceAll(RegExp(r'\s+'), ' ').trim();
        }
      } finally {
        doc.dispose();
      }
    } catch (e) {
      debugPrint('ProfileController: Syncfusion PDF extraction failed: $e');
    }

    try {
      final s = latin1.decode(bytes, allowInvalid: true);
      final matches = RegExp(r'[\x20-\x7E]{4,}').allMatches(s);
      final buffer = StringBuffer();
      for (final m in matches) {
        buffer.write('${m.group(0)} ');
      }
      return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    } catch (e) {
      debugPrint('ProfileController: PDF heuristic extraction error: $e');
      return '';
    }
  }

  @override
  void onClose() {
    _authSubscription?.cancel();
    super.onClose();
  }

  // legacy upload methods removed — resumes are stored in Firestore inline

  // Load current user's profile
  Future<void> loadUserProfile({String? userId}) async {
    try {
      isLoading.value = true;
      final uid = userId ?? currentUser?.uid;
      if (uid == null) {
        debugPrint('DEBUG: User not authenticated');
        return;
      }
        debugPrint('DEBUG: Loading profile for uid: $uid');
      userProfile.value = null; // clear before loading
      final profile = await _profileService.getUserProfile(uid);
      
      if (profile != null) {
        userProfile.value = profile;
        debugPrint('DEBUG: Profile loaded: ${profile.name} (${profile.role})');
      } else {
        debugPrint('DEBUG: No profile found, user needs to create one');
      }
    } catch (e) {
      debugPrint('DEBUG ERROR loadUserProfile: $e');
      Get.snackbar('Error', 'Failed to load profile: $e',
          duration: Duration(seconds: 5));
    } finally {
      isLoading.value = false;
    }
  }

  // Create new user profile
  Future<void> createUserProfile({
    required String name,
    required String role, // 'hr' or 'candidate'
    String? mobileNumber,
    String? location,
    String? field,
    List<String>? skills,
    String? company,
    String? jobDescription,
    List<String>? education,
    List<String>? experience,
    String? resumeUrl,
    bool wantsAutoHire = false,
  }) async {
    try {
      isLoading.value = true;

      if (currentUser == null) {
        Get.snackbar('Error', 'You must be logged in');
        return;
      }

      debugPrint('DEBUG: Creating profile for user: ${currentUser!.email}');

      final profile = UserProfile(
        userId: currentUser!.uid,
        email: currentUser!.email!,
        name: name,
        role: role,
        mobileNumber: mobileNumber,
        location: location,
        field: field,
        skills: skills ?? [],
        company: company,
        jobDescription: jobDescription,
        education: education ?? [],
        experience: experience ?? [],
        resumeUrl: resumeUrl,
        wantsAutoHire: wantsAutoHire,
      );

      await _profileService.saveUserProfile(profile);

      userProfile.value = profile;
      debugPrint('DEBUG: Profile created successfully');
      Get.snackbar('Success', 'Profile created successfully',
          duration: const Duration(seconds: 3));

      // Reload to get the ID
      await loadUserProfile();
    } catch (e) {
      debugPrint('DEBUG ERROR createUserProfile: $e');
      Get.snackbar('Error', 'Failed to create profile: $e',
          duration: const Duration(seconds: 5));
    } finally {
      isLoading.value = false;
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    required String name,
    String? mobileNumber,
    String? location,
    String? field,
    List<String>? skills,
    String? company,
    String? jobDescription,
    List<String>? education,
    List<String>? experience,
    String? resumeUrl,
    bool? wantsAutoHire,
  }) async {
    try {
      isLoading.value = true;

      if (userProfile.value == null) {
        Get.snackbar('Error', 'No profile found');
        return;
      }

      debugPrint('DEBUG: Updating profile for user: ${currentUser!.email}');

      final updatedProfile = userProfile.value!.copyWith(
        name: name,
        mobileNumber: mobileNumber,
        location: location,
        field: field,
        skills: skills,
        company: company,
        jobDescription: jobDescription,
        education: education,
        experience: experience,
        resumeUrl: resumeUrl,
        wantsAutoHire: wantsAutoHire,
        updatedAt: DateTime.now(),
      );

      await _profileService.saveUserProfile(updatedProfile);

      userProfile.value = updatedProfile;
      debugPrint('DEBUG: Profile updated successfully');
      Get.snackbar('Success', 'Profile updated successfully',
          duration: const Duration(seconds: 3));
    } catch (e) {
      debugPrint('DEBUG ERROR updateUserProfile: $e');
      Get.snackbar('Error', 'Failed to update profile: $e',
          duration: const Duration(seconds: 5));
    } finally {
      isLoading.value = false;
    }
  }

  // Load all candidate profiles (for HR)
  Future<void> loadCandidateProfiles() async {
    try {
      isLoading.value = true;
      debugPrint('DEBUG: Loading candidate profiles for HR');

      final candidates = await _profileService.getAllCandidateProfiles();
      candidateProfiles.assignAll(candidates);
      filteredCandidates.assignAll(candidates);

      // If the current HR profile has a saved job description, pre-compute
      // ATS scores so the UI shows ATS % badges immediately.
      final jd = userProfile.value?.jobDescription ?? '';
      if (jd.trim().isNotEmpty) {
        await scoreAllCandidates(jd);
      }

      debugPrint('DEBUG: Loaded ${candidates.length} candidate profiles');
    } catch (e) {
      debugPrint('DEBUG ERROR loadCandidateProfiles: $e');
      Get.snackbar('Error', 'Failed to load candidates: $e',
          duration: Duration(seconds: 5));
    } finally {
      isLoading.value = false;
    }
  }

  // Calculate a simple ATS score (0-100) for a candidate against a job description.
  double calculateAtsScore(UserProfile candidate, String jobDescription, {String resumeText = ''}) {
    final jd = jobDescription.toLowerCase();
    final keywords = jd
        .split(RegExp(r"[^a-z0-9]+"))
        // allow 2-char tokens (e.g. AI, ML) to be considered
        .where((s) => s.length > 1)
        .map((s) => s.toLowerCase())
        .toSet();

    if (keywords.isEmpty) return 0.0;

    // Build candidate text sources
    final skillsText = (candidate.skills ?? []).join(' ').toLowerCase();
    final fieldText = (candidate.field ?? '').toLowerCase();
    final educationText = (candidate.education ?? []).join(' ').toLowerCase();
    final experienceText = (candidate.experience ?? []).join(' ').toLowerCase();
    final resumeTextNormalized = resumeText.toLowerCase();

    // Debug: log candidate fields and extracted keywords to diagnose zero scores
    try {
      debugPrint('DEBUG: calculateAtsScore for candidate=${candidate.name} id=${candidate.id}');
      debugPrint('DEBUG: candidate.skills="${skillsText}"');
      debugPrint('DEBUG: candidate.field="${fieldText}"');
      debugPrint('DEBUG: candidate.education="${educationText}"');
      debugPrint('DEBUG: candidate.experience="${experienceText}"');
      debugPrint('DEBUG: extracted keywords=${keywords.toList()}');
    } catch (e) {
      // ignore logging errors
    }

    int skillsMatches = 0;
    int educationMatches = 0;
    int experienceMatches = 0;
    int fieldMatches = 0;

    for (final k in keywords) {
      if (skillsText.contains(k)) skillsMatches++;
      if (educationText.contains(k)) educationMatches++;
      if (experienceText.contains(k)) experienceMatches++;
      if (fieldText.contains(k)) fieldMatches++;
      if (resumeTextNormalized.contains(k)) {
        // Count resume hits as additional relevance beyond profile metadata.
        skillsMatches++;
      }
    }

    final kCount = keywords.length.toDouble();
    final skillsFrac = skillsMatches / kCount; // 0..1
    final educationFrac = educationMatches / kCount;
    final experienceFrac = experienceMatches / kCount;
    final fieldFrac = fieldMatches > 0 ? 1.0 : 0.0;

    // Weights (tunable)
    const skillsW = 0.5;
    const fieldW = 0.2;
    const educationW = 0.15;
    const experienceW = 0.15;

    final score = (skillsFrac * skillsW) + (fieldFrac * fieldW) + (educationFrac * educationW) + (experienceFrac * experienceW);
    final finalScore = (score * 100.0).clamp(0.0, 100.0);

    try {
      debugPrint('DEBUG: calculateAtsScore result candidate=${candidate.name} skillsMatches=$skillsMatches educationMatches=$educationMatches experienceMatches=$experienceMatches fieldMatches=$fieldMatches kCount=${kCount.toInt()} skillsFrac=${skillsFrac.toStringAsFixed(2)} educationFrac=${educationFrac.toStringAsFixed(2)} experienceFrac=${experienceFrac.toStringAsFixed(2)} fieldFrac=${fieldFrac.toStringAsFixed(2)} finalScore=${finalScore.toStringAsFixed(2)}');
    } catch (e) {
      // ignore
    }

    return finalScore;
  }

  /// Filter candidates using the built-in ATS scoring and return top N (default 10).
  Future<void> atsFilterTop(String jobDescription, {int topN = 10}) async {
    if (jobDescription.trim().isEmpty) {
      Get.snackbar('Error', 'Please enter a job description to use ATS filtering');
      return;
    }
    if (candidateProfiles.isEmpty) {
      Get.snackbar('Info', 'No candidates to filter');
      return;
    }

    try {
      debugPrint('DEBUG: atsFilterTop called with topN=$topN jdLen=${jobDescription.length} candidateCount=${candidateProfiles.length}');
      isLoading.value = true;
      const double minAtsScore = 30.0; // Minimum ATS score to be considered a match
      final scored = <UserProfile>[];
      for (final c in candidateProfiles) {
        final s = await _calculateAtsScoreAsync(c, jobDescription);
        scored.add(c.copyWith(geminiMatchScore: c.geminiMatchScore, atsScore: s));
      }

      // Only keep candidates above the threshold
      final filtered = scored.where((c) => (c.atsScore ?? 0.0) >= minAtsScore).toList();
      filtered.sort((a, b) {
        final aS = a.atsScore ?? 0.0;
        final bS = b.atsScore ?? 0.0;
        return bS.compareTo(aS);
      });

      final top = filtered.take(topN).toList();
      filteredCandidates.assignAll(top);
      debugPrint('DEBUG: atsFilterTop computed top ${top.length} scores: ${top.map((t) => t.atsScore).toList()}');
      // Clear any active local search base because we replaced the current view
      _searchBase.clear();
      selectedCandidates.clear();
      geminiReasonings.clear();
      if (top.isEmpty) {
        Get.snackbar('ATS Filter', 'No candidates matched your job description', duration: const Duration(seconds: 3));
      } else {
        Get.snackbar('ATS Filter', 'Showing top ${top.length} candidates by ATS score', duration: const Duration(seconds: 3));
      }
    } catch (e) {
      debugPrint('DEBUG ERROR atsFilterTop: $e');
      Get.snackbar('Error', 'ATS filtering failed: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Filter candidates based on query (text-based)
  Future<void> filterCandidateProfiles(String query) async {
    try {
      if (query.isEmpty) {
        filteredCandidates.assignAll(candidateProfiles);
        return;
      }

      debugPrint('DEBUG: Filtering candidates with query: $query');

      // Prefer server-side / service filtering which includes resume content
      final filtered = await _profileService.filterCandidates(query);
      filteredCandidates.assignAll(filtered);
      // server-side filter replaces current view; clear local search base
      _searchBase.clear();

      debugPrint('DEBUG: Filtered candidates: ${filtered.length}');
    } catch (e) {
      debugPrint('DEBUG ERROR filterCandidateProfiles: $e');
      Get.snackbar('Error', 'Failed to filter candidates: $e');
    }
  }

  /// Locally filter the current candidate view (useful to refine an ATS/AI
  /// filtered result). If the query is empty the previous search base will be
  /// restored (or full candidate list if no base exists).
  void filterCandidatesLocal(String query) {
    try {
      final q = query.trim().toLowerCase();

      if (q.isEmpty) {
        if (_searchBase.isNotEmpty) {
          filteredCandidates.assignAll(_searchBase);
          _searchBase.clear();
        } else {
          filteredCandidates.assignAll(candidateProfiles);
        }
        return;
      }

      // Capture base only once when search begins
      if (_searchBase.isEmpty) {
        _searchBase.addAll(filteredCandidates);
      }

      final results = _searchBase.where((c) {
        final combined = <String>[
          c.name ?? '',
          c.email ?? '',
          c.field ?? '',
          c.location ?? '',
          c.company ?? '',
          c.jobDescription ?? '',
          (c.skills ?? []).join(' '),
          (c.education ?? []).join(' '),
          (c.experience ?? []).join(' '),
        ].join(' ').toLowerCase();
        return combined.contains(q);
      }).toList();

      filteredCandidates.assignAll(results);
    } catch (e) {
      debugPrint('DEBUG ERROR filterCandidatesLocal: $e');
    }
  }

  /// Score all loaded candidates against [jobDescription] and update their
  /// `atsScore` fields so the UI can display ATS % badges next to each
  /// candidate. This does not change selection state.
  Future<void> scoreAllCandidates(String jobDescription) async {
    if (jobDescription.trim().isEmpty) {
      Get.snackbar('Error', 'Please enter a job description to compute ATS scores');
      return;
    }
    if (candidateProfiles.isEmpty) {
      Get.snackbar('Info', 'No candidates available to score');
      return;
    }

    try {
      debugPrint('DEBUG: scoreAllCandidates called jdLen=${jobDescription.length} candidateCount=${candidateProfiles.length}');
      isLoading.value = true;
      final updated = <UserProfile>[];
      for (final c in candidateProfiles) {
        final s = await _calculateAtsScoreAsync(c, jobDescription);
        updated.add(c.copyWith(atsScore: s, geminiMatchScore: c.geminiMatchScore));
      }

      // Replace candidateProfiles in-place so references update in UI
      candidateProfiles.assignAll(updated);

      debugPrint('DEBUG: scoreAllCandidates updated ${updated.length} candidates. sample scores: ${updated.take(5).map((u) => u.atsScore).toList()}');

      // If the current view was a filtered subset, update those entries too.
      // We will map by id to update filteredCandidates as well.
      final mapById = {for (var c in updated) c.id: c};
      final newFiltered = filteredCandidates.map((c) => mapById[c.id] ?? c).toList();
      filteredCandidates.assignAll(newFiltered);

      Get.snackbar('ATS Scoring', 'Computed ATS scores for ${updated.length} candidates', duration: const Duration(seconds: 2));
    } catch (e) {
      debugPrint('DEBUG ERROR scoreAllCandidates: $e');
      Get.snackbar('Error', 'Failed to compute ATS scores: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// AI-powered Gemini filtering: ranks all loaded candidates against [jobDescription].
  Future<void> geminiFilterCandidates(String jobDescription) async {
    if (jobDescription.trim().isEmpty) {
      Get.snackbar('Error', 'Please enter a job description to use AI filtering');
      return;
    }
    if (candidateProfiles.isEmpty) {
      Get.snackbar('Info', 'No candidates to filter');
      return;
    }

    try {
      isGeminiLoading.value = true;
      geminiProgress.value = 0;
      geminiTotal.value = candidateProfiles.length;
      geminiReasonings.clear();

      debugPrint('DEBUG: Starting Gemini AI filtering for ${candidateProfiles.length} candidates');

      final results = await _geminiService.rankCandidates(
        candidates: List<UserProfile>.from(candidateProfiles),
        jobDescription: jobDescription,
        onProgress: (done, total) {
          geminiProgress.value = done;
          geminiTotal.value = total;
        },
      );

      // Store reasoning map and update filteredCandidates with scored profiles
      final scoredProfiles = <UserProfile>[];
      for (final r in results) {
        scoredProfiles.add(r.candidate);
        if (r.candidate.id != null) {
          geminiReasonings[r.candidate.id!] = r.reasoning;
        }
      }

      filteredCandidates.assignAll(scoredProfiles);
      // Clear any active local search base because we replaced the current view
      _searchBase.clear();
      selectedCandidates.clear();

      debugPrint('DEBUG: Gemini filtering complete. Top candidate: ${results.isNotEmpty ? results.first.candidate.name : "none"}');
      Get.snackbar(
        'AI Filter Complete',
        'Ranked ${results.length} candidates by match score',
        duration: const Duration(seconds: 3),
      );
    } catch (e) {
      debugPrint('DEBUG ERROR geminiFilterCandidates: $e');
      Get.snackbar('Error', 'Gemini AI filtering failed: $e',
          duration: const Duration(seconds: 5));
    } finally {
      isGeminiLoading.value = false;
      geminiProgress.value = 0;
    }
  }

  /// Select all currently filtered candidates
  void selectAllCandidates() {
    final ids = filteredCandidates
        .where((c) => c.id != null)
        .map((c) => c.id!)
        .toList();
    selectedCandidates.assignAll(ids);
  }

  /// Change role (deletes old profile, requires new setup)
  Future<void> changeRole() async {
    try {
      isLoading.value = true;
      if (userProfile.value == null || userProfile.value!.id == null) {
        return;
      }
      await _profileService.deleteProfile(userProfile.value!.id!);
      userProfile.value = null;
      candidateProfiles.clear();
      filteredCandidates.clear();
      selectedCandidates.clear();
      geminiReasonings.clear();
      Get.snackbar('Role Reset', 'Please select your new role and create a new profile');
      Get.offAllNamed('/profile-setup');
    } catch (e) {
      print('DEBUG ERROR changeRole: $e');
      Get.snackbar('Error', 'Failed to change role: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Toggle candidate selection for bulk email
  void toggleCandidateSelection(String candidateId) {
    if (selectedCandidates.contains(candidateId)) {
      selectedCandidates.remove(candidateId);
    } else {
      selectedCandidates.add(candidateId);
    }
    debugPrint('DEBUG: Selected candidates: ${selectedCandidates.length}');
  }

  // Get selected candidate emails for bulk email
  List<String> getSelectedCandidateEmails() {
    return filteredCandidates
        .where((c) => selectedCandidates.contains(c.id))
        .map((c) => c.email)
        .toList();
  }

  // Clear selection
  void clearSelection() {
    selectedCandidates.clear();
  }

  // Delete user profile
  Future<void> deleteUserProfile() async {
    try {
      isLoading.value = true;
      // Ensure we have a profile id; try re-fetching if missing
      UserProfile? profile = userProfile.value;
      if (profile == null || profile.id == null) {
        if (currentUser == null) {
          Get.snackbar('Error', 'Not authenticated');
          return;
        }
        print('DEBUG: Attempting to fetch profile by uid: ${currentUser!.uid} email:${currentUser!.email}');
        profile = await _profileService.getUserProfile(currentUser!.uid);
        print('DEBUG: getUserProfile returned: ${profile?.id} owner:${profile?.userId} name:${profile?.name}');
        if (profile == null || profile.id == null) {
          // Try lookup by email as a fallback
          try {
            print('DEBUG: Falling back to email lookup: ${currentUser!.email}');
            final q = await _firestore.collection('userProfiles')
                .where('email', isEqualTo: currentUser!.email)
                .limit(1)
                .get();
            if (q.docs.isNotEmpty) {
              final data = q.docs.first.data();
              data['id'] = q.docs.first.id;
              profile = UserProfile.fromJson(data);
              print('DEBUG: Fallback email lookup found profile: ${profile.id} owner:${profile.userId}');
            }
          } catch (e) {
            print('DEBUG: fallback email lookup failed: $e');
          }
        }
        if (profile == null || profile.id == null) {
          Get.snackbar('Error', 'Profile not found');
          return;
        }
      }

      print('DEBUG: Deleting profile for user: ${currentUser?.email} (profileId=${profile.id}) profile.userId=${profile.userId} currentUid=${currentUser?.uid}');

      // Delete any inline resume documents owned by this user
      try {
        final resumesQuery = await _firestore.collection('resumes').where('ownerId', isEqualTo: profile.userId).get();
        for (final r in resumesQuery.docs) {
          // delete chunks first
          final chunks = await r.reference.collection('chunks').get();
          for (final c in chunks.docs) {
            await c.reference.delete();
          }
          await r.reference.delete();
        }
      } catch (e) {
        print('DEBUG: Error deleting inline resumes: $e');
      }

      // Delete profile document
      await _profileService.deleteProfile(profile.id!);

      // Clear profile from state
      userProfile.value = null;
      candidateProfiles.clear();
      filteredCandidates.clear();
      selectedCandidates.clear();

      print('DEBUG: Profile deleted successfully');
      Get.snackbar('Success', 'Profile deleted successfully', duration: const Duration(seconds: 3));

      // Navigate to profile setup to create a new profile
      Get.offAllNamed('/profile-setup');
    } catch (e) {
      print('DEBUG ERROR deleteUserProfile: $e');
      Get.snackbar('Error', 'Failed to delete profile: $e',
          duration: Duration(seconds: 5));
    } finally {
      isLoading.value = false;
    }
  }
}
