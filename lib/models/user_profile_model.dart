import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { hr, candidate }

const List<String> kCareerFields = [
  'Software Engineering',
  'Data Science / AI',
  'Design / UI-UX',
  'Marketing',
  'Sales',
  'Finance / Accounting',
  'Human Resources',
  'Operations',
  'Product Management',
  'Customer Support',
  'Healthcare',
  'Education',
  'Legal',
  'Other',
];

class UserProfile {
  final String? id;
  final String userId;
  final String email;
  final String name;
  final String role; // 'hr' or 'candidate'

  // Candidate-specific fields
  final String? mobileNumber;
  final String? location;
  final String? field; // career domain/field
  final List<String>? skills; // technical / soft skills
  final List<String>? education;
  final List<String>? experience;
  final String? resumeUrl;
  final bool? wantsAutoHire;
  final double? geminiMatchScore; // AI match score (0-100), transient (not stored)
  final double? atsScore; // ATS score (0-100), transient

  // HR-specific fields
  final String? company;
  final String? jobDescription;
  final List<String>? jobFilters;

  // Common fields
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? profileImageUrl;

  UserProfile({
    this.id,
    required this.userId,
    required this.email,
    required this.name,
    required this.role,
    this.mobileNumber,
    this.location,
    this.field,
    this.skills,
    this.education,
    this.experience,
    this.resumeUrl,
    this.wantsAutoHire = false,
    this.geminiMatchScore,
    this.atsScore,
    this.company,
    this.jobDescription,
    this.jobFilters,
    this.createdAt,
    this.updatedAt,
    this.profileImageUrl,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'email': email,
      'name': name,
      'role': role,
      'mobileNumber': mobileNumber,
      'location': location,
      'field': field,
      'skills': skills ?? [],
      'education': education ?? [],
      'experience': experience ?? [],
      'resumeUrl': resumeUrl,
      'wantsAutoHire': wantsAutoHire,
      'company': company,
      'jobDescription': jobDescription,
      'jobFilters': jobFilters ?? [],
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
      'profileImageUrl': profileImageUrl,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['userId'] ?? '',
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      role: json['role'] ?? 'candidate',
      mobileNumber: json['mobileNumber'],
      location: json['location'],
      field: json['field'],
      skills: List<String>.from(json['skills'] ?? []),
      education: List<String>.from(json['education'] ?? []),
      experience: List<String>.from(json['experience'] ?? []),
      resumeUrl: json['resumeUrl'],
      wantsAutoHire: json['wantsAutoHire'] ?? false,
      company: json['company'],
      jobDescription: json['jobDescription'],
      jobFilters: List<String>.from(json['jobFilters'] ?? []),
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: json['updatedAt'] is Timestamp
          ? (json['updatedAt'] as Timestamp).toDate()
          : null,
      profileImageUrl: json['profileImageUrl'],
    );
  }

  UserProfile copyWith({
    String? id,
    String? userId,
    String? email,
    String? name,
    String? role,
    String? mobileNumber,
    String? location,
    String? field,
    List<String>? skills,
    List<String>? education,
    List<String>? experience,
    String? resumeUrl,
    bool? wantsAutoHire,
    double? geminiMatchScore,
    double? atsScore,
    String? company,
    String? jobDescription,
    List<String>? jobFilters,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? profileImageUrl,
  }) {
    return UserProfile(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      location: location ?? this.location,
      field: field ?? this.field,
      skills: skills ?? this.skills,
      education: education ?? this.education,
      experience: experience ?? this.experience,
      resumeUrl: resumeUrl ?? this.resumeUrl,
      wantsAutoHire: wantsAutoHire ?? this.wantsAutoHire,
      geminiMatchScore: geminiMatchScore ?? this.geminiMatchScore,
      atsScore: atsScore ?? this.atsScore,
      company: company ?? this.company,
      jobDescription: jobDescription ?? this.jobDescription,
      jobFilters: jobFilters ?? this.jobFilters,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
    );
  }

  /// A text summary of this candidate used as Gemini context
  String toCandidateSummary() {
    final buf = StringBuffer();
    buf.writeln('Name: $name');
    buf.writeln('Email: $email');
    if (field != null) buf.writeln('Field: $field');
    if (location != null) buf.writeln('Location: $location');
    if (skills != null && skills!.isNotEmpty) {
      buf.writeln('Skills: ${skills!.join(', ')}');
    }
    if (education != null && education!.isNotEmpty) {
      buf.writeln('Education: ${education!.join('; ')}');
    }
    if (experience != null && experience!.isNotEmpty) {
      buf.writeln('Experience: ${experience!.join('; ')}');
    }
    return buf.toString();
  }

  @override
  String toString() => 'UserProfile(id: $id, name: $name, role: $role)';
}
