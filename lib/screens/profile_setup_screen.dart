import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:autojobmail/controllers/profile_controller.dart';
import 'package:autojobmail/screens/candidate_profile_screen.dart';
import 'package:autojobmail/screens/hr_profile_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({Key? key}) : super(key: key);

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  late ProfileController controller;

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<ProfileController>()) Get.put(ProfileController());
    controller = Get.find<ProfileController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Auto Hiring'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Obx(
        () => controller.userProfile.value != null
            ? _buildProfileExists()
            : _buildRoleSelection(),
      ),
    );
  }

  Widget _buildRoleSelection() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 32),
          // Header icon
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Color.fromRGBO(Colors.blue.red, Colors.blue.green, Colors.blue.blue, 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.work_history,
                size: 56, color: Colors.blue),
          ),
          const SizedBox(height: 24),
          const Text(
            'Choose Your Role',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Select your role to get started with the auto hiring platform',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),

          // HR Card
          _buildRoleCard(
            title: 'HR / Recruiter',
            description:
                'Upload job descriptions, use Gemini AI to rank candidates, and send bulk emails.',
            icon: Icons.business_center_rounded,
            color: Colors.blue,
            features: const [
              'Post job descriptions',
              'AI-powered candidate ranking',
              'Bulk email shortlisted candidates',
              'View resumes instantly',
            ],
            onTap: () => Get.to(() => const HRProfileScreen()),
          ),

          const SizedBox(height: 20),

          // Candidate Card
          _buildRoleCard(
            title: 'Job Seeker / Candidate',
            description:
                'Create your profile, upload your resume, and get discovered by recruiters.',
            icon: Icons.person_rounded,
            color: Colors.green,
            features: const [
              'Upload PDF resume',
              'Set skills, field, education',
              'Toggle visibility to recruiters',
              'Edit or delete profile anytime',
            ],
            onTap: () => Get.to(() => const CandidateProfileScreen()),
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildRoleCard({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required List<String> features,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: (() { final c = color; return Color.fromRGBO(c.red, c.green, c.blue, 0.05); })(),
          border: Border.all(color: (() { final c = color; return Color.fromRGBO(c.red, c.green, c.blue, 0.5); })(), width: 1.5),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 28, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: color),
                  ),
                ),
                Icon(Icons.arrow_forward_ios, color: color, size: 18),
              ],
            ),
            const SizedBox(height: 12),
            Text(description,
                style: TextStyle(fontSize: 13, color: Colors.grey[700])),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: features
                  .map((f) => Chip(
                        label: Text(f,
                            style: TextStyle(fontSize: 11, color: color)),
                        backgroundColor: (() { final c = color; return Color.fromRGBO(c.red, c.green, c.blue, 0.1); })(),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileExists() {
    final profile = controller.userProfile.value!;
    final isHr = profile.role == 'hr';
    final color = isHr ? Colors.blue : Colors.green;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: (() { final c = color; return Color.fromRGBO(c.red, c.green, c.blue, 0.1); })(),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isHr ? Icons.business_center_rounded : Icons.person_rounded,
                size: 56,
                color: color,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isHr ? 'HR Dashboard' : 'Candidate Profile',
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              profile.name,
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
            if (profile.email.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(profile.email,
                  style: const TextStyle(fontSize: 13, color: Colors.grey)),
            ],
            if (isHr && profile.company?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(profile.company!,
                  style: TextStyle(fontSize: 13, color: color)),
            ],
            if (!isHr && profile.field?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(profile.field!,
                  style: TextStyle(fontSize: 13, color: color)),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (isHr) {
                    Get.to(() => const HRProfileScreen());
                  } else {
                    Get.to(() => const CandidateProfileScreen());
                  }
                },
                icon: const Icon(Icons.edit),
                label: Text(
                    isHr ? 'Open HR Dashboard' : 'View / Edit Profile'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
