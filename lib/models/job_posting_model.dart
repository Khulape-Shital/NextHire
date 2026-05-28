import 'package:cloud_firestore/cloud_firestore.dart';

class JobPosting {
  String? id;
  String recruiterEmail;
  String companyName;
  String companyDetails;
  String backgroundImageUrl; // URL to the background image
  String jobRole;
  String jobLocation;
  String jobCriteria;
  String salary;
  DateTime createdAt;
  DateTime updatedAt;

  JobPosting({
    this.id,
    required this.recruiterEmail,
    required this.companyName,
    required this.companyDetails,
    required this.backgroundImageUrl,
    required this.jobRole,
    required this.jobLocation,
    required this.jobCriteria,
    required this.salary,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  // Convert to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'recruiterEmail': recruiterEmail,
      'companyName': companyName,
      'companyDetails': companyDetails,
      'backgroundImageUrl': backgroundImageUrl,
      'jobRole': jobRole,
      'jobLocation': jobLocation,
      'jobCriteria': jobCriteria,
      'salary': salary,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  // Create from JSON from Firestore
  factory JobPosting.fromJson(Map<String, dynamic> json) {
    // Handle Firestore Timestamp objects
    DateTime parseDateTime(dynamic value) {
      if (value is Timestamp) {
        return value.toDate();
      } else if (value is DateTime) {
        return value;
      } else if (value is String) {
        return DateTime.parse(value);
      } else {
        return DateTime.now();
      }
    }

    return JobPosting(
      id: json['id'] as String?,
      recruiterEmail: json['recruiterEmail'] as String,
      companyName: json['companyName'] as String,
      companyDetails: json['companyDetails'] as String,
      backgroundImageUrl: json['backgroundImageUrl'] as String,
      jobRole: json['jobRole'] as String,
      jobLocation: json['jobLocation'] as String,
      jobCriteria: json['jobCriteria'] as String,
      salary: json['salary'] as String,
      createdAt: parseDateTime(json['createdAt']),
      updatedAt: parseDateTime(json['updatedAt']),
    );
  }

  // Copy with method for updates
  JobPosting copyWith({
    String? id,
    String? recruiterEmail,
    String? companyName,
    String? companyDetails,
    String? backgroundImageUrl,
    String? jobRole,
    String? jobLocation,
    String? jobCriteria,
    String? salary,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return JobPosting(
      id: id ?? this.id,
      recruiterEmail: recruiterEmail ?? this.recruiterEmail,
      companyName: companyName ?? this.companyName,
      companyDetails: companyDetails ?? this.companyDetails,
      backgroundImageUrl: backgroundImageUrl ?? this.backgroundImageUrl,
      jobRole: jobRole ?? this.jobRole,
      jobLocation: jobLocation ?? this.jobLocation,
      jobCriteria: jobCriteria ?? this.jobCriteria,
      salary: salary ?? this.salary,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
