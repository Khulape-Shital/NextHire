class ResumeModel {
  String? id;
  String fullName;
  String email;
  String phone;
  String address;
  String summary;
  List<Education> education;
  List<Experience> experience;
  List<String> skills;
  List<Project> projects;
  List<String> certifications;
  List<String> languages;
  String? linkedIn;
  String? github;
  String? portfolio;
  String templateType; // Template selection (modern, professional, minimalist, etc.)
  DateTime? createdAt;
  DateTime? updatedAt;

  ResumeModel({
    this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    this.address = '',
    this.summary = '',
    List<Education>? education,
    List<Experience>? experience,
    List<String>? skills,
    List<Project>? projects,
    List<String>? certifications,
    List<String>? languages,
    this.linkedIn,
    this.github,
    this.portfolio,
    this.templateType = 'modern',
    this.createdAt,
    this.updatedAt,
  })  : education = education ?? [],
        experience = experience ?? [],
        skills = skills ?? [],
        projects = projects ?? [],
        certifications = certifications ?? [],
        languages = languages ?? [];

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'address': address,
      'summary': summary,
      'education': education.map((e) => e.toJson()).toList(),
      'experience': experience.map((e) => e.toJson()).toList(),
      'skills': skills,
      'projects': projects.map((p) => p.toJson()).toList(),
      'certifications': certifications,
      'languages': languages,
      'linkedIn': linkedIn,
      'github': github,
      'portfolio': portfolio,
      'templateType': templateType,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory ResumeModel.fromJson(Map<String, dynamic> json) {
    return ResumeModel(
      id: json['id'],
      fullName: json['fullName'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      address: json['address'] ?? '',
      summary: json['summary'] ?? '',
      education: (json['education'] as List<dynamic>?)
              ?.map((e) => Education.fromJson(e))
              .toList() ??
          [],
      experience: (json['experience'] as List<dynamic>?)
              ?.map((e) => Experience.fromJson(e))
              .toList() ??
          [],
      skills: List<String>.from(json['skills'] ?? []),
      projects: (json['projects'] as List<dynamic>?)
              ?.map((p) => Project.fromJson(p))
              .toList() ??
          [],
      certifications: List<String>.from(json['certifications'] ?? []),
      languages: List<String>.from(json['languages'] ?? []),
      linkedIn: json['linkedIn'],
      github: json['github'],
      portfolio: json['portfolio'],
      templateType: json['templateType'] ?? 'modern',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
    );
  }

  ResumeModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? address,
    String? summary,
    List<Education>? education,
    List<Experience>? experience,
    List<String>? skills,
    List<Project>? projects,
    List<String>? certifications,
    List<String>? languages,
    String? linkedIn,
    String? github,
    String? portfolio,
    String? templateType,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ResumeModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      summary: summary ?? this.summary,
      education: education ?? this.education,
      experience: experience ?? this.experience,
      skills: skills ?? this.skills,
      projects: projects ?? this.projects,
      certifications: certifications ?? this.certifications,
      languages: languages ?? this.languages,
      linkedIn: linkedIn ?? this.linkedIn,
      github: github ?? this.github,
      portfolio: portfolio ?? this.portfolio,
      templateType: templateType ?? this.templateType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class Education {
  String degree;
  String institution;
  String fieldOfStudy;
  String startDate;
  String endDate;
  String? grade;
  String? description;

  Education({
    required this.degree,
    required this.institution,
    this.fieldOfStudy = '',
    required this.startDate,
    required this.endDate,
    this.grade,
    this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'degree': degree,
      'institution': institution,
      'fieldOfStudy': fieldOfStudy,
      'startDate': startDate,
      'endDate': endDate,
      'grade': grade,
      'description': description,
    };
  }

  factory Education.fromJson(Map<String, dynamic> json) {
    return Education(
      degree: json['degree'] ?? '',
      institution: json['institution'] ?? '',
      fieldOfStudy: json['fieldOfStudy'] ?? '',
      startDate: json['startDate'] ?? '',
      endDate: json['endDate'] ?? '',
      grade: json['grade'],
      description: json['description'],
    );
  }
}

class Experience {
  String jobTitle;
  String company;
  String location;
  String startDate;
  String endDate;
  bool isCurrentJob;
  List<String> responsibilities;

  Experience({
    required this.jobTitle,
    required this.company,
    this.location = '',
    required this.startDate,
    required this.endDate,
    this.isCurrentJob = false,
    List<String>? responsibilities,
  }) : responsibilities = responsibilities ?? [];

  Map<String, dynamic> toJson() {
    return {
      'jobTitle': jobTitle,
      'company': company,
      'location': location,
      'startDate': startDate,
      'endDate': endDate,
      'isCurrentJob': isCurrentJob,
      'responsibilities': responsibilities,
    };
  }

  factory Experience.fromJson(Map<String, dynamic> json) {
    return Experience(
      jobTitle: json['jobTitle'] ?? '',
      company: json['company'] ?? '',
      location: json['location'] ?? '',
      startDate: json['startDate'] ?? '',
      endDate: json['endDate'] ?? '',
      isCurrentJob: json['isCurrentJob'] ?? false,
      responsibilities: List<String>.from(json['responsibilities'] ?? []),
    );
  }
}

class Project {
  String name;
  String description;
  String? url;
  List<String> technologies;

  Project({
    required this.name,
    required this.description,
    this.url,
    List<String>? technologies,
  }) : technologies = technologies ?? [];

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'url': url,
      'technologies': technologies,
    };
  }

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      url: json['url'],
      technologies: List<String>.from(json['technologies'] ?? []),
    );
  }
}
