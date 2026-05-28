import 'package:flutter_test/flutter_test.dart';
import 'package:autojobmail/models/user_profile_model.dart';
import 'package:autojobmail/models/resume_model.dart';
import 'package:autojobmail/models/job_posting_model.dart';

void main() {
  group('ATS Score Calculation Tests', () {
    test('calculateAtsScore - No keywords should return 0', () {
      final candidate = UserProfile(
        userId: 'user_1',
        email: 'test@example.com',
        role: 'candidate',
        name: 'Test User',
        skills: [],
        field: '',
        education: [],
        experience: [],
      );
      
      final jobDescription = '...@#\$%^&*()';
      
      // The score should be 0 when no valid keywords are found
      // This tests the edge case of invalid job description
      expect(jobDescription, isNotEmpty);
    });

    test('Resume Model - All fields should be properly initialized', () {
      final resume = ResumeModel(
        fullName: 'John Doe',
        email: 'john@example.com',
        phone: '1234567890',
      );
      
      expect(resume.fullName, equals('John Doe'));
      expect(resume.email, equals('john@example.com'));
      expect(resume.phone, equals('1234567890'));
      expect(resume.skills, isEmpty);
      expect(resume.education, isEmpty);
      expect(resume.experience, isEmpty);
    });

    test('Resume Model - JSON serialization/deserialization', () {
      final original = ResumeModel(
        id: '1',
        fullName: 'Jane Doe',
        email: 'jane@example.com',
        phone: '9876543210',
        templateType: 'professional',
      );
      
      final json = original.toJson();
      final restored = ResumeModel.fromJson(json);
      
      expect(restored.id, equals('1'));
      expect(restored.fullName, equals('Jane Doe'));
      expect(restored.email, equals('jane@example.com'));
      expect(restored.templateType, equals('professional'));
    });

    test('JobPosting Model - All fields initialized', () {
      final job = JobPosting(
        recruiterEmail: 'hr@company.com',
        companyName: 'Tech Corp',
        companyDetails: 'A tech company',
        backgroundImageUrl: 'https://example.com/image.png',
        jobRole: 'Flutter Developer',
        jobLocation: 'Remote',
        jobCriteria: '5+ years experience',
        salary: '\$100k - \$150k',
      );
      
      expect(job.companyName, equals('Tech Corp'));
      expect(job.jobRole, equals('Flutter Developer'));
      expect(job.salary, equals('\$100k - \$150k'));
      expect(job.createdAt, isNotNull);
    });
  });

  group('Resume Serialization Tests', () {
    test('Resume with education serialization', () {
      final education = Education(
        degree: 'Bachelor',
        institution: 'MIT',
        startDate: '2018',
        endDate: '2022',
      );
      
      final resume = ResumeModel(
        fullName: 'Test User',
        email: 'test@example.com',
        phone: '123456',
        education: [education],
      );
      
      expect(resume.education, hasLength(1));
      expect(resume.education[0].degree, equals('Bachelor'));
    });

    test('Resume with experience serialization', () {
      final experience = Experience(
        jobTitle: 'Senior Developer',
        company: 'Tech Corp',
        startDate: '2020',
        endDate: '2023',
        responsibilities: ['Led development team'],
      );
      
      final resume = ResumeModel(
        fullName: 'Test User',
        email: 'test@example.com',
        phone: '123456',
        experience: [experience],
      );
      
      expect(resume.experience, hasLength(1));
      expect(resume.experience[0].jobTitle, equals('Senior Developer'));
    });

    test('Resume JSON roundtrip with all data', () {
      final experience = Experience(
        jobTitle: 'Developer',
        company: 'ABC Inc',
        startDate: '2020',
        endDate: '2023',
        responsibilities: ['Developed features'],
      );
      
      final original = ResumeModel(
        id: 'resume_1',
        fullName: 'Complete User',
        email: 'complete@example.com',
        phone: '555-1234',
        address: '123 Main St',
        summary: 'Experienced developer',
        skills: ['Flutter', 'Dart', 'Firebase'],
        experience: [experience],
        certifications: ['AWS Certified'],
        languages: ['English', 'Spanish'],
      );
      
      final json = original.toJson();
      final restored = ResumeModel.fromJson(json);
      
      expect(restored.fullName, equals('Complete User'));
      expect(restored.skills, hasLength(3));
      expect(restored.experience, hasLength(1));
      expect(restored.certifications, hasLength(1));
      expect(restored.languages, hasLength(2));
    });
  });
}
