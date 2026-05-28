import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:autojobmail/controllers/profile_controller.dart';
import 'package:autojobmail/controllers/email_composer_controller.dart';
import 'package:autojobmail/screens/email_compose_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:open_filex/open_filex.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late ProfileController profileController;

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<ProfileController>()) {
      Get.put(ProfileController());
    }
    profileController = Get.find<ProfileController>();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final userProfile = profileController.userProfile.value;

      // If no profile exists, show role selection
      if (userProfile == null) {
        return RoleSelectionScreen(controller: profileController);
      }

      // If profile exists and is HR, show HR profile
      if (userProfile.role == 'hr') {
        return HRProfileViewScreen(controller: profileController);
      }

      // If profile exists and is Candidate, show Candidate profile
      return CandidateProfileViewScreen(controller: profileController);
    });
  }
}

/// Role Selection Screen - for first-time users
class RoleSelectionScreen extends StatefulWidget {
  final ProfileController controller;

  const RoleSelectionScreen({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String? selectedRole;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Your Profile'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            const Text(
              'What are you?',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Select your role to get started',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 40),
            // HR Role Card
            _buildRoleCard(
              context: context,
              icon: Icons.business,
              title: 'HR / Recruiter',
              description: 'Post jobs and view all candidate resumes',
              isSelected: selectedRole == 'hr',
              onTap: () {
                setState(() => selectedRole = 'hr');
              },
            ),
            const SizedBox(height: 20),
            // Candidate Role Card
            _buildRoleCard(
              context: context,
              icon: Icons.person,
              title: 'Job Seeker / Candidate',
              description:
                  'Build your profile and upload your resume to get hired',
              isSelected: selectedRole == 'candidate',
              onTap: () {
                setState(() => selectedRole = 'candidate');
              },
            ),
            const SizedBox(height: 40),
    SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: selectedRole == null
                    ? null
                    : () {
                        if (selectedRole == 'hr') {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) =>
                                  HRProfileFormScreen(controller: widget.controller),
                            ),
                          );
                        } else {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => CandidateProfileFormScreen(
                                  controller: widget.controller),
                            ),
                          );
                        }
                      },
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Continue'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  disabledBackgroundColor: Colors.grey[300],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String description,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? Theme.of(context).primaryColor
                : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? (() { final c = Theme.of(context).primaryColor; return Color.fromRGBO(c.red, c.green, c.blue, 0.1); })()
              : Colors.white,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? Theme.of(context).primaryColor
                    : Colors.grey[200],
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : Colors.grey[600],
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: Theme.of(context).primaryColor,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
}

/// Reusable ResumePicker widget to avoid duplicate file-pick UI/logic.
class ResumePicker extends StatefulWidget {
  final String? initialFileName;
  final void Function(String path, String name) onPicked;
  final bool allowReplaceText;

  const ResumePicker({Key? key, this.initialFileName, required this.onPicked, this.allowReplaceText = true}) : super(key: key);

  @override
  State<ResumePicker> createState() => _ResumePickerState();
}

class _ResumePickerState extends State<ResumePicker> {
  String? fileName;

  @override
  void initState() {
    super.initState();
    fileName = widget.initialFileName;
  }

  Future<void> _pick() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
        withData: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final pickedFile = result.files.single;
        final filePath = pickedFile.path;

        if (filePath == null || filePath.isEmpty) {
          Get.snackbar('Error', 'Invalid file path');
          return;
        }

        final file = File(filePath);
        if (!await file.exists()) {
          Get.snackbar('Error', 'File no longer exists');
          return;
        }

        setState(() {
          fileName = pickedFile.name;
        });
        widget.onPicked(filePath, pickedFile.name);
        Get.snackbar('Success', 'Resume selected: ${pickedFile.name}');
      }
    } catch (e) {
      debugPrint('DEBUG ERROR ResumePicker._pick: $e');
      Get.snackbar('Error', 'Failed to pick file: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasFile = fileName != null && fileName!.isNotEmpty;
    return GestureDetector(
      onTap: _pick,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(
            color: hasFile ? Colors.green : Colors.grey[300]!,
            width: hasFile ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: hasFile ? Colors.green.shade50 : Colors.grey[50],
        ),
        child: Column(
          children: [
            if (!hasFile)
              Column(
                children: [
                  Icon(
                    Icons.upload_file,
                    size: 40,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Tap to upload your resume',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'PDF format only',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 40,
                    color: Colors.green,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.allowReplaceText ? (fileName == 'Current Resume Uploaded' ? 'Current Resume' : 'Resume Selected') : 'Resume Selected',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fileName!,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green[700],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// HR Profile Form Screen
class HRProfileFormScreen extends StatefulWidget {
  final ProfileController controller;

  const HRProfileFormScreen({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  State<HRProfileFormScreen> createState() => _HRProfileFormScreenState();
}

class _HRProfileFormScreenState extends State<HRProfileFormScreen> {
  late TextEditingController nameController;
  late TextEditingController companyController;
  late TextEditingController jobDescriptionController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
    companyController = TextEditingController();
    jobDescriptionController = TextEditingController();
  }

  @override
  void dispose() {
    nameController.dispose();
    companyController.dispose();
    jobDescriptionController.dispose();
    super.dispose();
  }

  

  Future<void> _saveHRProfile() async {
    if (nameController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your name');
      return;
    }

    // Create HR profile including job description (if provided)
    await widget.controller.createUserProfile(
      name: nameController.text,
      role: 'hr',
      company: companyController.text.isNotEmpty ? companyController.text : null,
      jobDescription: jobDescriptionController.text.isNotEmpty ? jobDescriptionController.text : null,
    );

    // After creating HR profile, load candidates and run ATS filter when JD present
    await widget.controller.loadCandidateProfiles();
    final jd = jobDescriptionController.text.trim();
    if (jd.isNotEmpty) {
      await widget.controller.atsFilterTop(jd, topN: 1000);
    }

    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HR Profile Setup'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Complete Your Profile',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            // Full Name (Required)
            const Text(
              'Full Name *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                hintText: 'Enter your full name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.person),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 20),
            // Company Name (Optional)
            const Text(
              'Company Name',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: companyController,
              decoration: InputDecoration(
                hintText: 'Enter your company name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.business),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 20),
            // Company Description (Optional)
            const Text(
              'Job Discription',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: jobDescriptionController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Tell candidates about your company and what you look for',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 40),
            // Save Button
            Obx(
              () => SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: widget.controller.isLoading.value ? null : _saveHRProfile,
                  icon: widget.controller.isLoading.value
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: const Text('Save Profile'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Candidate Profile Form Screen with Resume Upload
class CandidateProfileFormScreen extends StatefulWidget {
  final ProfileController controller;

  const CandidateProfileFormScreen({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  State<CandidateProfileFormScreen> createState() =>
      _CandidateProfileFormScreenState();
}

class _CandidateProfileFormScreenState
    extends State<CandidateProfileFormScreen> {
  late TextEditingController nameController;
  late TextEditingController mobileController;
  late TextEditingController locationController;
  late TextEditingController educationController;
  late TextEditingController experienceController;

  List<String> educationList = [];
  List<String> experienceList = [];
  String? selectedResumePath;
  String? resumeFileName;
  bool wantsAutoHire = false;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
    mobileController = TextEditingController();
    locationController = TextEditingController();
    educationController = TextEditingController();
    experienceController = TextEditingController();
  }

  @override
  void dispose() {
    nameController.dispose();
    mobileController.dispose();
    locationController.dispose();
    educationController.dispose();
    experienceController.dispose();
    super.dispose();
  }

  

  void _addEducation() {
    if (educationController.text.isNotEmpty) {
      setState(() {
        educationList.add(educationController.text);
        educationController.clear();
      });
    }
  }

  void _addExperience() {
    if (experienceController.text.isNotEmpty) {
      setState(() {
        experienceList.add(experienceController.text);
        experienceController.clear();
      });
    }
  }

  void _removeEducation(int index) {
    setState(() {
      educationList.removeAt(index);
    });
  }

  void _removeExperience(int index) {
    setState(() {
      experienceList.removeAt(index);
    });
  }

  void _saveCandidateProfile() async {
    // Validate required fields
    if (nameController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your name');
      return;
    }

    if (mobileController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your mobile number');
      return;
    }

    if (selectedResumePath == null || selectedResumePath!.isEmpty) {
      Get.snackbar('Error', 'Please upload your resume');
      return;
    }

    // Upload resume first
    Get.snackbar('Uploading', 'Uploading your resume...');
    final resumeUrl = await widget.controller.uploadResume(selectedResumePath!);

    if (resumeUrl == null) {
      Get.snackbar('Error', 'Failed to upload resume');
      return;
    }

    // Create profile with uploaded resume URL
    widget.controller.createUserProfile(
      name: nameController.text,
      role: 'candidate',
      mobileNumber: mobileController.text,
      location: locationController.text.isNotEmpty ? locationController.text : null,
      education: educationList.isNotEmpty ? educationList : null,
      experience: experienceList.isNotEmpty ? experienceList : null,
      resumeUrl: resumeUrl,
      wantsAutoHire: wantsAutoHire,
    );

    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Candidate Profile Setup'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Complete Your Profile',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Fill in all required fields (*) to complete your profile',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 30),

            // REQUIRED FIELDS SECTION
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info, color: Colors.blue),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Name, Email, Mobile & Resume are required',
                      style: TextStyle(color: Colors.blue),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),

            // Full Name (Required)
            const Text(
              'Full Name *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                hintText: 'Enter your full name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.person),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 20),

            // Email (Auto-filled from auth, but shown for reference)
            const Text(
              'Email *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
                color: Colors.grey[100],
              ),
              child: Row(
                children: [
                  const Icon(Icons.email),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.controller.currentUser?.email ?? 'Not available',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Mobile Number (Required)
            const Text(
              'Mobile Number *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: mobileController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: 'Enter your mobile number',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.phone),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 20),

            // Resume Upload (Required)
            const Text(
              'Upload Resume *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ResumePicker(
              initialFileName: resumeFileName,
              onPicked: (path, name) {
                setState(() {
                  selectedResumePath = path;
                  resumeFileName = name;
                });
              },
            ),
            const SizedBox(height: 20),

            // OPTIONAL FIELDS SECTION
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lightbulb, color: Colors.orange),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Optional: Add education and experience details',
                      style: TextStyle(color: Colors.orange),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),

            // Location (Optional)
            const Text(
              'Location',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: locationController,
              decoration: InputDecoration(
                hintText: 'City, State',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.location_on),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 20),

            // Education (Optional)
            const Text(
              'Education',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: educationController,
                    decoration: InputDecoration(
                      hintText: 'e.g., B.Tech in Computer Science',
                      border:
                          OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _addEducation,
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (educationList.isNotEmpty)
              Column(
                children: List.generate(educationList.length, (index) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            educationList[index],
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => _removeEducation(index),
                          color: Colors.red,
                          constraints: const BoxConstraints(minWidth: 30),
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  );
                }),
              ),
            const SizedBox(height: 20),

            // Experience (Optional)
            const Text(
              'Experience',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: experienceController,
                    decoration: InputDecoration(
                      hintText: 'e.g., Software Developer at ABC Corp (2 years)',
                      border:
                          OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _addExperience,
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (experienceList.isNotEmpty)
              Column(
                children: List.generate(experienceList.length, (index) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            experienceList[index],
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => _removeExperience(index),
                          color: Colors.red,
                          constraints: const BoxConstraints(minWidth: 30),
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  );
                }),
              ),
            const SizedBox(height: 20),

            // Auto-Hire Checkbox
            CheckboxListTile(
              value: wantsAutoHire,
              onChanged: (value) {
                setState(() => wantsAutoHire = value ?? false);
              },
              title: const Text('I want to be considered for auto-hire'),
              subtitle: const Text('HR can directly hire you without applying'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 30),

            // Save Button
            Obx(
              () => SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: widget.controller.isLoading.value
                      ? null
                      : _saveCandidateProfile,
                  icon: widget.controller.isLoading.value
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: const Text('Save Profile'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

/// HR Profile View Screen - Shows profile and candidate list
class HRProfileViewScreen extends StatefulWidget {
  final ProfileController controller;

  const HRProfileViewScreen({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  State<HRProfileViewScreen> createState() => _HRProfileViewScreenState();
}

class _HRProfileViewScreenState extends State<HRProfileViewScreen>
    with SingleTickerProviderStateMixin {
  late TabController tabController;
  late TextEditingController filterController;

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 2, vsync: this);
    filterController = TextEditingController();

    // Load candidates when screen opens
    if (widget.controller.userProfile.value != null &&
        widget.controller.userProfile.value!.role == 'hr') {
      widget.controller.loadCandidateProfiles();
    }
  }

  @override
  void dispose() {
    tabController.dispose();
    filterController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    if (filterController.text.isEmpty) {
      widget.controller.loadCandidateProfiles();
      return;
    }
    widget.controller.filterCandidateProfiles(filterController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HR Dashboard'),
        centerTitle: true,
        elevation: 0,
        bottom: TabBar(
          controller: tabController,
          tabs: const [
            Tab(text: 'My Profile', icon: Icon(Icons.person)),
            Tab(text: 'Candidates', icon: Icon(Icons.group)),
          ],
        ),
      ),
      body: TabBarView(
        controller: tabController,
        children: [
          // My Profile Tab
          _buildProfileTab(),
          // Candidates Tab
          _buildCandidatesTab(),
        ],
      ),
    );
  }

  Widget _buildProfileTab() {
    return Obx(() {
      final profile = widget.controller.userProfile.value;

      if (profile == null) {
        return const Center(child: Text('No profile found'));
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Profile',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildProfileInfo('Name', profile.name),
                  _buildProfileInfo('Email', profile.email),
                  _buildProfileInfo('Role', profile.role.toUpperCase()),
                  if (profile.company != null)
                    _buildProfileInfo('Company', profile.company!),
                  if (profile.jobDescription != null && profile.jobDescription!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Job Description',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Text(
                              profile.jobDescription!,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  _buildProfileInfo(
                    'Created',
                    profile.createdAt != null
                        ? profile.createdAt!.toString().split('.')[0]
                        : 'N/A',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) =>
                              HRProfileEditScreen(controller: widget.controller),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showDeleteConfirmation(context),
                    icon: const Icon(Icons.delete),
                    label: const Text('Delete'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildProfileInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Profile'),
          content: const Text(
            'Are you sure you want to delete your profile? This action cannot be undone. All your profile data will be permanently deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                widget.controller.deleteUserProfile();
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCandidatesTab() {
    return Column(
      children: [
        // Filter Section
        Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Search Candidates',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: filterController,
                      onChanged: (_) => _applyFilters(),
                      decoration: InputDecoration(
                        hintText: 'Search by name, location, skills...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.search),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Candidates List
        Expanded(
          child: Obx(() {
            if (widget.controller.isLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }

            final candidates = widget.controller.filteredCandidates;

            if (candidates.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.people_outline,
                      size: 64,
                      color: Colors.grey[300],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No candidates found',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: candidates.length,
              itemBuilder: (context, index) {
                final candidate = candidates[index];
                return _buildCandidateCard(context, candidate);
              },
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCandidateCard(BuildContext context, dynamic candidate) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(Colors.black.red, Colors.black.green, Colors.black.blue, 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.blue.shade100,
                child: Text(
                  candidate.name[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Name and Contact
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      candidate.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      candidate.email,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Details
          if (candidate.location != null && candidate.location!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(Icons.location_on, size: 18, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Text(
                    candidate.location!,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          if (candidate.mobileNumber != null &&
              candidate.mobileNumber!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(Icons.phone, size: 18, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Text(
                    candidate.mobileNumber!,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          // Education
          if (candidate.education != null && candidate.education!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Education:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...candidate.education!
                      .map(
                        (edu) => Text(
                          '• $edu',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      )
                      .toList(),
                ],
              ),
            ),
          // Experience
          if (candidate.experience != null && candidate.experience!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Experience:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...candidate.experience!
                      .map(
                        (exp) => Text(
                          '• $exp',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      )
                      .toList(),
                ],
              ),
            ),
          const SizedBox(height: 12),
          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.description, size: 18),
                  label: const Text('View Resume'),
                  onPressed: () async {
                    final url = candidate.resumeUrl ?? '';
                    if (url.isEmpty) {
                      Get.snackbar('No Resume', 'Resume not available');
                      return;
                    }

                    try {
                      if (url.startsWith('inline://')) {
                        final id = url.replaceFirst('inline://', '');
                        final file = await widget.controller.getInlineResumeFile(id);
                        if (file == null) {
                          Get.snackbar('Error', 'Could not retrieve resume');
                          return;
                        }
                        try {
                          await OpenFilex.open(file.path);
                        } catch (e) {
                          Get.snackbar('Error', 'Could not open resume file');
                        }
                      } else {
                        final uri = Uri.tryParse(url);
                        if (uri == null) {
                          Get.snackbar('Error', 'Invalid resume URL');
                          return;
                        }
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        } else {
                          Get.snackbar('Error', 'Could not open resume URL');
                        }
                      }
                    } catch (e) {
                      debugPrint('DEBUG: Failed to open resume: $e');
                      Get.snackbar('Error', 'Failed to open resume');
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.contact_mail, size: 18),
                  label: const Text('Contact'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                  ),
                  onPressed: () {
                    final email = candidate.email;
                    if (email.trim().isEmpty) {
                      Get.snackbar('No Email', 'Candidate email not available');
                      return;
                    }

                    if (!Get.isRegistered<EmailComposerController>()) {
                      Get.put(EmailComposerController());
                    }
                    Get.to(() => EmailComposerScreen(recipientEmail: email), arguments: {'initialEmail': email});
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Candidate Profile View Screen
class CandidateProfileViewScreen extends StatefulWidget {
  final ProfileController controller;

  const CandidateProfileViewScreen({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  State<CandidateProfileViewScreen> createState() =>
      _CandidateProfileViewScreenState();
}

class _CandidateProfileViewScreenState extends State<CandidateProfileViewScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) =>
                      CandidateProfileEditScreen(controller: widget.controller),
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'delete') {
                _showDeleteConfirmation(context);
              }
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('Delete Profile', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Obx(() {
        final profile = widget.controller.userProfile.value;

        if (profile == null) {
          return const Center(child: Text('No profile found'));
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Header Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.blue.shade400,
                      Colors.blue.shade600,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Color.fromRGBO(Colors.white.red, Colors.white.green, Colors.white.blue, 0.3),
                      child: Text(
                        profile.name[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            profile.email,
                            style: TextStyle(
                              fontSize: 14,
                              color: Color.fromRGBO(Colors.white.red, Colors.white.green, Colors.white.blue, 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Contact Information
              _buildSectionTitle('Contact Information'),
              const SizedBox(height: 12),
              _buildInfoCard(
                icon: Icons.phone,
                label: 'Mobile',
                value: profile.mobileNumber ?? 'Not provided',
              ),
              const SizedBox(height: 12),
              _buildInfoCard(
                icon: Icons.location_on,
                label: 'Location',
                value: profile.location ?? 'Not provided',
              ),
              const SizedBox(height: 24),

              // Education
              if (profile.education != null && profile.education!.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Education'),
                    const SizedBox(height: 12),
                    ...profile.education!
                        .map((edu) => _buildListItem(edu))
                        .toList(),
                    const SizedBox(height: 24),
                  ],
                ),

              // Experience
              if (profile.experience != null && profile.experience!.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Experience'),
                    const SizedBox(height: 12),
                    ...profile.experience!
                        .map((exp) => _buildListItem(exp))
                        .toList(),
                    const SizedBox(height: 24),
                  ],
                ),

              // Resume Status
              if (profile.resumeUrl != null && profile.resumeUrl!.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Resume'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: Colors.green.shade700, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Resume Uploaded',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Your resume is ready for employers to review',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),

              // Auto-Hire Status
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: profile.wantsAutoHire == true
                      ? Colors.orange.shade50
                      : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: profile.wantsAutoHire == true
                        ? Colors.orange.shade200
                        : Colors.grey.shade200,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      profile.wantsAutoHire == true
                          ? Icons.check_circle
                          : Icons.info,
                      color: profile.wantsAutoHire == true
                          ? Colors.orange
                          : Colors.grey,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Auto-Hire Status',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            profile.wantsAutoHire == true
                                ? 'You are visible to employers for direct hiring'
                                : 'You are not visible for direct hiring',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildListItem(String item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.check, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              item,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Profile'),
          content: const Text(
            'Are you sure you want to delete your profile? This action cannot be undone. All your profile data will be permanently deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                widget.controller.deleteUserProfile();
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}

/// HR Profile Edit Screen
class HRProfileEditScreen extends StatefulWidget {
  final ProfileController controller;

  const HRProfileEditScreen({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  State<HRProfileEditScreen> createState() => _HRProfileEditScreenState();
}

class _HRProfileEditScreenState extends State<HRProfileEditScreen> {
  late TextEditingController nameController;
  late TextEditingController companyController;
  late TextEditingController jobDescriptionController;

  @override
  void initState() {
    super.initState();
    final profile = widget.controller.userProfile.value;
    
    nameController = TextEditingController(text: profile?.name ?? '');
    companyController = TextEditingController(text: profile?.company ?? '');
    jobDescriptionController = TextEditingController(text: profile?.jobDescription ?? '');
  }

  @override
  void dispose() {
    nameController.dispose();
    companyController.dispose();
    jobDescriptionController.dispose();
    super.dispose();
  }

  void _saveChanges() {
    if (nameController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your name');
      return;
    }

    () async {
      await widget.controller.updateUserProfile(
        name: nameController.text,
        company: companyController.text.isNotEmpty ? companyController.text : null,
        jobDescription: jobDescriptionController.text.isNotEmpty ? jobDescriptionController.text : null,
      );

      // After updating HR job description, reload candidates and run ATS filter if JD provided
      await widget.controller.loadCandidateProfiles();
      final jd = jobDescriptionController.text.trim();
      if (jd.isNotEmpty) {
        await widget.controller.atsFilterTop(jd, topN: 1000);
      }

      Get.back();
    }();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit HR Profile'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Update Your Profile',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),

            // Full Name
            const Text(
              'Full Name *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                hintText: 'Enter your full name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.person),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 20),

            // Company Name
            const Text(
              'Company Name',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: companyController,
              decoration: InputDecoration(
                hintText: 'Enter your company name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.business),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 20),

            // Company Description
            const Text(
              'Job Discription',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: jobDescriptionController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Tell candidates about your company and what you look for',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 40),

            // Save Button
            Obx(
              () => SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: widget.controller.isLoading.value ? null : _saveChanges,
                  icon: widget.controller.isLoading.value
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: const Text('Save Changes'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Candidate Profile Edit Screen
class CandidateProfileEditScreen extends StatefulWidget {
  final ProfileController controller;

  const CandidateProfileEditScreen({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  State<CandidateProfileEditScreen> createState() =>
      _CandidateProfileEditScreenState();
}

class _CandidateProfileEditScreenState extends State<CandidateProfileEditScreen> {
  late TextEditingController nameController;
  late TextEditingController mobileController;
  late TextEditingController locationController;
  late TextEditingController educationController;
  late TextEditingController experienceController;

  List<String> educationList = [];
  List<String> experienceList = [];
  String? selectedResumePath;
  String? resumeFileName;
  bool wantsAutoHire = false;
  bool resumeChanged = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.controller.userProfile.value;

    nameController = TextEditingController(text: profile?.name ?? '');
    mobileController = TextEditingController(text: profile?.mobileNumber ?? '');
    locationController = TextEditingController(text: profile?.location ?? '');
    educationController = TextEditingController();
    experienceController = TextEditingController();

    educationList = profile?.education?.toList() ?? [];
    experienceList = profile?.experience?.toList() ?? [];
    wantsAutoHire = profile?.wantsAutoHire ?? false;
    resumeFileName = profile?.resumeUrl != null ? 'Current Resume Uploaded' : null;
  }

  @override
  void dispose() {
    nameController.dispose();
    mobileController.dispose();
    locationController.dispose();
    educationController.dispose();
    experienceController.dispose();
    super.dispose();
  }

  

  void _addEducation() {
    if (educationController.text.isNotEmpty) {
      setState(() {
        educationList.add(educationController.text);
        educationController.clear();
      });
    }
  }

  void _addExperience() {
    if (experienceController.text.isNotEmpty) {
      setState(() {
        experienceList.add(experienceController.text);
        experienceController.clear();
      });
    }
  }

  void _removeEducation(int index) {
    setState(() {
      educationList.removeAt(index);
    });
  }

  void _removeExperience(int index) {
    setState(() {
      experienceList.removeAt(index);
    });
  }

  void _saveChanges() async {
    // Validate required fields
    if (nameController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your name');
      return;
    }

    if (mobileController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your mobile number');
      return;
    }

    String? resumeUrl;

    // Upload new resume if changed
    if (resumeChanged && selectedResumePath != null) {
      Get.snackbar('Uploading', 'Uploading your resume...');
      resumeUrl = await widget.controller.uploadResume(selectedResumePath!);

      if (resumeUrl == null) {
        Get.snackbar('Error', 'Failed to upload resume');
        return;
      }
    }

    // Update profile
    widget.controller.updateUserProfile(
      name: nameController.text,
      mobileNumber: mobileController.text,
      location: locationController.text.isNotEmpty ? locationController.text : null,
      education: educationList.isNotEmpty ? educationList : null,
      experience: experienceList.isNotEmpty ? experienceList : null,
      resumeUrl: resumeUrl,
      wantsAutoHire: wantsAutoHire,
    );

    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Candidate Profile'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Update Your Profile',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Modify your profile information as needed',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 30),

            // Full Name
            const Text(
              'Full Name *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                hintText: 'Enter your full name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.person),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 20),

            // Email (Read-only)
            const Text(
              'Email',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
                color: Colors.grey[100],
              ),
              child: Row(
                children: [
                  const Icon(Icons.email),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.controller.currentUser?.email ?? 'Not available',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Mobile Number
            const Text(
              'Mobile Number *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: mobileController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: 'Enter your mobile number',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.phone),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 20),

            // Resume Upload (Optional to change)
            const Text(
              'Update Resume',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ResumePicker(
              initialFileName: resumeFileName,
              onPicked: (path, name) {
                setState(() {
                  selectedResumePath = path;
                  resumeFileName = name;
                  resumeChanged = true;
                });
              },
            ),
            const SizedBox(height: 20),

            // Location
            const Text(
              'Location',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: locationController,
              decoration: InputDecoration(
                hintText: 'City, State',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.location_on),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 20),

            // Education
            const Text(
              'Education',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: educationController,
                    decoration: InputDecoration(
                      hintText: 'e.g., B.Tech in Computer Science',
                      border:
                          OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _addEducation,
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (educationList.isNotEmpty)
              Column(
                children: List.generate(educationList.length, (index) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            educationList[index],
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => _removeEducation(index),
                          color: Colors.red,
                          constraints: const BoxConstraints(minWidth: 30),
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  );
                }),
              ),
            const SizedBox(height: 20),

            // Experience
            const Text(
              'Experience',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: experienceController,
                    decoration: InputDecoration(
                      hintText: 'e.g., Software Developer at ABC Corp (2 years)',
                      border:
                          OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _addExperience,
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (experienceList.isNotEmpty)
              Column(
                children: List.generate(experienceList.length, (index) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            experienceList[index],
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => _removeExperience(index),
                          color: Colors.red,
                          constraints: const BoxConstraints(minWidth: 30),
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  );
                }),
              ),
            const SizedBox(height: 20),

            // Auto-Hire Checkbox
            CheckboxListTile(
              value: wantsAutoHire,
              onChanged: (value) {
                setState(() => wantsAutoHire = value ?? false);
              },
              title: const Text('I want to be considered for auto-hire'),
              subtitle: const Text('HR can directly hire you without applying'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 30),

            // Save Button
            Obx(
              () => SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: widget.controller.isLoading.value ? null : _saveChanges,
                  icon: widget.controller.isLoading.value
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: const Text('Save Changes'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
