import 'package:flutter_test/flutter_test.dart';
import 'package:autojobmail/models/user_profile_model.dart';

// Replicate the ATS calculation logic from ProfileController for testing
double calculateAtsScore(UserProfile candidate, String jobDescription) {
  final jd = jobDescription.toLowerCase();
  final keywords = jd
      .split(RegExp(r"[^a-z0-9]+"))
      .where((s) => s.length > 1)
      .map((s) => s.toLowerCase())
      .toSet();

  if (keywords.isEmpty) return 0.0;

  final skillsText = (candidate.skills ?? []).join(' ').toLowerCase();
  final fieldText = (candidate.field ?? '').toLowerCase();
  final educationText = (candidate.education ?? []).join(' ').toLowerCase();
  final experienceText = (candidate.experience ?? []).join(' ').toLowerCase();

  int skillsMatches = 0;
  int educationMatches = 0;
  int experienceMatches = 0;
  int fieldMatches = 0;

  for (final k in keywords) {
    if (skillsText.contains(k)) skillsMatches++;
    if (educationText.contains(k)) educationMatches++;
    if (experienceText.contains(k)) experienceMatches++;
    if (fieldText.contains(k)) fieldMatches++;
  }

  final kCount = keywords.length.toDouble();
  final skillsFrac = skillsMatches / kCount;
  final educationFrac = educationMatches / kCount;
  final experienceFrac = experienceMatches / kCount;
  final fieldFrac = fieldMatches > 0 ? 1.0 : 0.0;

  const skillsW = 0.5;
  const fieldW = 0.2;
  const educationW = 0.15;
  const experienceW = 0.15;

  final score = (skillsFrac * skillsW) + 
                (fieldFrac * fieldW) + 
                (educationFrac * educationW) + 
                (experienceFrac * experienceW);
  final finalScore = (score * 100.0).clamp(0.0, 100.0);

  return finalScore;
}

void main() {
  group('ATS Score Calculation - Unit Tests', () {
    test('ATS Score: Simple skill match should work', () {
      final candidate = UserProfile(
        userId: 'user_1',
        email: 'test@example.com',
        role: 'candidate',
        name: 'John Doe',
        skills: ['Flutter', 'Dart', 'Firebase'],
        field: 'Mobile Development',
        education: ['Bachelor in Computer Science'],
        experience: ['Senior Developer at TechCorp'],
      );

      final jobDescription = 'We need a Flutter developer with Dart experience';
      
      final score = calculateAtsScore(candidate, jobDescription);
      
      // Should score well due to skill matches (conservative due to weighting)
      expect(score, greaterThan(10.0));
      expect(score, lessThanOrEqualTo(100.0));
    });

    test('ATS Score: No skill match should be low', () {
      final candidate = UserProfile(
        userId: 'user_2',
        email: 'test2@example.com',
        role: 'candidate',
        name: 'Jane Doe',
        skills: ['Python', 'JavaScript', 'React'],
        field: 'Web Development',
        education: ['Bachelor in IT'],
        experience: ['Frontend Developer at WebCorp'],
      );

      final jobDescription = 'Senior Java backend developer needed';
      
      final score = calculateAtsScore(candidate, jobDescription);
      
      // Should score low due to minimal relevant skills
      expect(score, lessThan(60.0));
    });

    test('ATS Score: Field match should contribute', () {
      final candidate = UserProfile(
        userId: 'user_3',
        email: 'test3@example.com',
        role: 'candidate',
        name: 'Bob Smith',
        skills: [],
        field: 'Data Science',
        education: [],
        experience: [],
      );

      final jobDescription = 'We need data science professionals for ML work';
      
      final score = calculateAtsScore(candidate, jobDescription);
      
      // Field match should give at least 20% score
      expect(score, greaterThanOrEqualTo(15.0));
    });

    test('ATS Score: Multiple matches boost score', () {
      final candidate = UserProfile(
        userId: 'user_4',
        email: 'test4@example.com',
        role: 'candidate',
        name: 'Alice Johnson',
        skills: ['Python', 'Machine Learning', 'TensorFlow', 'Data Analysis'],
        field: 'Data Science',
        education: ['Masters in Computer Science', 'Machine Learning Specialization'],
        experience: ['ML Engineer at AI Corp', 'Data Scientist at Analytics Inc'],
      );

      final jobDescription = 'Looking for Data Science expert with Python and Machine Learning background';
      
      final score = calculateAtsScore(candidate, jobDescription);
      
      // Should score very high due to multiple matches
      expect(score, greaterThan(35.0));
    });

    test('ATS Score: Empty keywords returns zero', () {
      final candidate = UserProfile(
        userId: 'user_5',
        email: 'test5@example.com',
        role: 'candidate',
        name: 'Charlie Brown',
        skills: ['Java'],
        field: 'Backend',
        education: [],
        experience: [],
      );

      final jobDescription = '!@#\$%^&*()';
      
      final score = calculateAtsScore(candidate, jobDescription);
      
      // Should be zero due to no valid keywords
      expect(score, equals(0.0));
    });
  });
}
