// lib/services/gemini_resume_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:autojobmail/models/user_profile_model.dart';

class CandidateMatchResult {
  final UserProfile candidate;
  final double score; // 0–100
  final String reasoning;

  CandidateMatchResult({
    required this.candidate,
    required this.score,
    required this.reasoning,
  });
}

class GeminiResumeService {
  final String _apiKey = dotenv.env['AIzaSyAIzqJe-IthdC2xjFLh3rXvn4D6TV6T84I'] ?? '';
  static const _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  /// Asks Gemini to score a single candidate against a job description.
  /// Returns a score 0-100 and brief reasoning.
  Future<CandidateMatchResult> scoreCandidateAgainstJob({
    required UserProfile candidate,
    required String jobDescription,
  }) async {
    final candidateSummary = candidate.toCandidateSummary();

    final prompt = '''
You are an expert HR recruiter AI. 
Evaluate the following candidate profile against the job description and return a JSON object only — no markdown, no extra text.

Job Description:
$jobDescription

Candidate Profile:
$candidateSummary

Return ONLY a valid JSON object with these exact keys:
{
  "score": <integer 0 to 100 representing match percentage>,
  "reasoning": "<one or two sentence explanation>"
}
''';

    try {
      final url = Uri.parse('$_baseUrl?key=$_apiKey');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.2,
            'maxOutputTokens': 256,
          },
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text =
            data['candidates'][0]['content']['parts'][0]['text'] as String;

        // Strip any markdown code fences if present
        final cleaned = text
            .replaceAll(RegExp(r'```json\s*'), '')
            .replaceAll(RegExp(r'```\s*'), '')
            .trim();

        final json = jsonDecode(cleaned) as Map<String, dynamic>;
        final score = (json['score'] as num).toDouble().clamp(0.0, 100.0);
        final reasoning = json['reasoning'] as String? ?? '';

        return CandidateMatchResult(
          candidate: candidate.copyWith(geminiMatchScore: score),
          score: score,
          reasoning: reasoning,
        );
      } else {
        debugPrint('GeminiResumeService ERROR: ${response.statusCode} ${response.body}');
        return CandidateMatchResult(
          candidate: candidate,
          score: 0,
          reasoning: 'API error: ${response.statusCode}',
        );
      }
    } catch (e) {
      debugPrint('GeminiResumeService ERROR scoring candidate: $e');
      return CandidateMatchResult(
        candidate: candidate,
        score: 0,
        reasoning: 'Error: $e',
      );
    }
  }

  /// Scores all candidates and sorts by descending match score.
  Future<List<CandidateMatchResult>> rankCandidates({
    required List<UserProfile> candidates,
    required String jobDescription,
    void Function(int done, int total)? onProgress,
  }) async {
    final results = <CandidateMatchResult>[];

    for (int i = 0; i < candidates.length; i++) {
      final result = await scoreCandidateAgainstJob(
        candidate: candidates[i],
        jobDescription: jobDescription,
      );
      results.add(result);
      onProgress?.call(i + 1, candidates.length);
    }

    results.sort((a, b) => b.score.compareTo(a.score));
    return results;
  }

  /// Quick text-based filter (fallback when no Gemini key).
  List<UserProfile> textFilter(List<UserProfile> candidates, String query) {
    if (query.trim().isEmpty) return candidates;
    final q = query.toLowerCase();
    return candidates.where((c) {
      return c.name.toLowerCase().contains(q) ||
          (c.location?.toLowerCase().contains(q) ?? false) ||
          (c.field?.toLowerCase().contains(q) ?? false) ||
          (c.skills?.any((s) => s.toLowerCase().contains(q)) ?? false) ||
          (c.education?.any((e) => e.toLowerCase().contains(q)) ?? false) ||
          (c.experience?.any((e) => e.toLowerCase().contains(q)) ?? false);
    }).toList();
  }
}
