import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:autojobmail/models/user_profile_model.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class ProfileService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String collectionName = 'userProfiles';
  // Simple in-memory cache for resume text to avoid repeated downloads
  final Map<String, String> _resumeTextCache = {};

  // Create or update user profile
  Future<void> saveUserProfile(UserProfile profile) async {
    try {
      debugPrint('ProfileService: Saving user profile for ${profile.userId}');
      
      if (profile.id != null && profile.id!.isNotEmpty) {
        // Update existing profile
        await _db.collection(collectionName).doc(profile.id).update(profile.toJson());
        debugPrint('ProfileService: Profile updated with ID: ${profile.id}');
      } else {
        // Create new profile
        final docRef = await _db.collection(collectionName).add(profile.toJson());
        debugPrint('ProfileService: Profile created with ID: ${docRef.id}');
      }
    } catch (e) {
      debugPrint('ProfileService ERROR saving profile: $e');
      throw Exception('Failed to save profile: $e');
    }
  }

  // Get user profile by userId
  Future<UserProfile?> getUserProfile(String userId) async {
    try {
      debugPrint('ProfileService: Fetching profile for userId: $userId');
      
      final querySnapshot = await _db.collection(collectionName)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        debugPrint('ProfileService: No profile found for userId: $userId');
        return null;
      }

      final data = querySnapshot.docs.first.data();
      data['id'] = querySnapshot.docs.first.id;
      
      return UserProfile.fromJson(data);
    } catch (e) {
      debugPrint('ProfileService ERROR fetching profile: $e');
      throw Exception('Failed to fetch profile: $e');
    }
  }

  // Get all candidate profiles (for HR to view)
  Future<List<UserProfile>> getAllCandidateProfiles() async {
    try {
      debugPrint('ProfileService: Fetching all candidate profiles');
      
      // Simplified query without orderBy to avoid requiring composite index
      // Sorting will be done in memory instead
        final querySnapshot = await _db.collection(collectionName)
          .where('role', isEqualTo: 'candidate')
          .get();

      debugPrint('ProfileService: Found ${querySnapshot.docs.length} candidate profiles');

      final candidates = querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return UserProfile.fromJson(data);
      }).toList();

      // Sort by createdAt in memory (descending)
      candidates.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.now();
        final bDate = b.createdAt ?? DateTime.now();
        return bDate.compareTo(aDate);
      });

      return candidates;
    } catch (e) {
      debugPrint('ProfileService ERROR fetching candidates: $e');
      throw Exception('Failed to fetch candidate profiles: $e');
    }
  }

  // Filter candidates based on keywords (from resume, location, experience)
  Future<List<UserProfile>> filterCandidates(String query) async {
    try {
      debugPrint('ProfileService: Filtering candidates with query: $query');
      
      final allCandidates = await getAllCandidateProfiles();
      final queryLower = query.toLowerCase();

      final filtered = <UserProfile>[];

      for (final candidate in allCandidates) {
        var matched = false;

        if (candidate.name.toLowerCase().contains(queryLower)) matched = true;
        if (!matched && (candidate.location?.toLowerCase().contains(queryLower) ?? false)) matched = true;
        if (!matched && (candidate.education?.any((e) => e.toLowerCase().contains(queryLower)) ?? false)) matched = true;
        if (!matched && (candidate.experience?.any((e) => e.toLowerCase().contains(queryLower)) ?? false)) matched = true;
        if (!matched && (candidate.skills?.any((s) => s.toLowerCase().contains(queryLower)) ?? false)) matched = true;

        // If still not matched, try searching resume text if available (inline resumes only)
        if (!matched && candidate.resumeUrl != null && candidate.resumeUrl!.startsWith('inline://')) {
          final id = candidate.resumeUrl!.replaceFirst('inline://', '');
          try {
            String text = '';

            // Prefer already-indexed text stored in the resume document
            final doc = await _db.collection('resumes').doc(id).get();
            if (doc.exists) {
              final data = doc.data()!;
              if (data.containsKey('contentText') && (data['contentText'] as String).trim().isNotEmpty) {
                text = data['contentText'] as String;
                _resumeTextCache[id] = text;
              } else {
                // Fallback: assemble bytes and extract text, then update the doc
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

                text = _extractTextFromPdfBytes(bytes);
                if (text.isNotEmpty) {
                  try {
                    await doc.reference.update({'contentText': text});
                  } catch (e) {
                    debugPrint('ProfileService: Failed to update resume doc with contentText: $e');
                  }
                  _resumeTextCache[id] = text;
                }
              }
            }

            if (text.toLowerCase().contains(queryLower)) matched = true;
          } catch (e) {
            debugPrint('ProfileService: Error reading resume for candidate ${candidate.id}: $e');
          }
        }

        if (matched) filtered.add(candidate);
      }

      debugPrint('ProfileService: Filtered down to ${filtered.length} candidates');
      return filtered;
    } catch (e) {
      debugPrint('ProfileService ERROR filtering candidates: $e');
      throw Exception('Failed to filter candidates: $e');
    }
  }

  // Heuristic PDF text extraction: pulls printable ASCII runs from bytes.
  String _extractTextFromPdfBytes(Uint8List bytes) {
    // First try a robust extractor (Syncfusion). If it fails, fall back to
    // the lightweight heuristic already present.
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
      debugPrint('ProfileService: Syncfusion PDF extraction failed: $e');
    }

    // Fallback: heuristic extraction (latin1 + printable ASCII runs)
    try {
      final s = latin1.decode(bytes, allowInvalid: true);
      final matches = RegExp(r'[\x20-\x7E]{4,}').allMatches(s);
      final buffer = StringBuffer();
      for (final m in matches) {
        buffer.write('${m.group(0)} ');
      }
      return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    } catch (e) {
      debugPrint('ProfileService: PDF heuristic extraction error: $e');
      return '';
    }
  }

  // Get all HR profiles
  Future<List<UserProfile>> getAllHRProfiles() async {
    try {
      debugPrint('ProfileService: Fetching all HR profiles');
      
      final querySnapshot = await _db.collection(collectionName)
          .where('role', isEqualTo: 'hr')
          .get();

      final hrProfiles = querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return UserProfile.fromJson(data);
      }).toList();

      // Sort by createdAt in memory (descending)
      hrProfiles.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.now();
        final bDate = b.createdAt ?? DateTime.now();
        return bDate.compareTo(aDate);
      });

      return hrProfiles;
    } catch (e) {
      debugPrint('ProfileService ERROR fetching HR profiles: $e');
      throw Exception('Failed to fetch HR profiles: $e');
    }
  }

  // Delete profile
  Future<void> deleteProfile(String profileId) async {
    try {
      debugPrint('ProfileService: Deleting profile: $profileId');
      await _db.collection(collectionName).doc(profileId).delete();
      debugPrint('ProfileService: Profile deleted successfully');
    } catch (e) {
      debugPrint('ProfileService ERROR deleting profile: $e');
      throw Exception('Failed to delete profile: $e');
    }
  }
}
