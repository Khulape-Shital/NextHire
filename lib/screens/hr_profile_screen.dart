import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
import 'package:open_filex/open_filex.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:autojobmail/controllers/profile_controller.dart';
import 'package:autojobmail/controllers/email_composer_controller.dart';
import 'package:autojobmail/screens/email_compose_screen.dart';
import 'package:autojobmail/models/user_profile_model.dart';

class HRProfileScreen extends StatefulWidget {
  const HRProfileScreen({Key? key}) : super(key: key);

  @override
  State<HRProfileScreen> createState() => _HRProfileScreenState();
}

class _HRProfileScreenState extends State<HRProfileScreen>
    with SingleTickerProviderStateMixin {
  late ProfileController profileController;
  late TabController tabController;
  StreamSubscription<User?>? _authSub;

  final _nameCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _jobDescCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<ProfileController>()) Get.put(ProfileController());
    profileController = Get.find<ProfileController>();
    tabController = TabController(length: 2, vsync: this);

    final profile = profileController.userProfile.value;
    if (profile != null) {
      _nameCtrl.text = profile.name;
      _companyCtrl.text = profile.company ?? '';
      _jobDescCtrl.text = profile.jobDescription ?? '';
    }

    if (profile != null && profile.role == 'hr') {
      profileController.loadCandidateProfiles();
    }
    // react to profile changes (e.g., after login or reload)
    ever(profileController.userProfile, (_) {
      final p = profileController.userProfile.value;
      if (mounted) {
        setState(() {
          if (p == null) {
            // Clear UI when no profile (signed out or profile deleted)
            _nameCtrl.clear();
            _companyCtrl.clear();
            _jobDescCtrl.clear();
            profileController.candidateProfiles.clear();
            profileController.filteredCandidates.clear();
            profileController.selectedCandidates.clear();
            profileController.geminiReasonings.clear();
          } else {
            _nameCtrl.text = p.name;
            _companyCtrl.text = p.company ?? '';
            _jobDescCtrl.text = p.jobDescription ?? '';
            if (p.role == 'hr') profileController.loadCandidateProfiles();
          }
        });
      }
    });
    // Also listen for auth changes to promptly clear UI on sign-out and reload on sign-in
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted) {
        setState(() {
          if (user == null) {
            _nameCtrl.clear();
            _companyCtrl.clear();
            _jobDescCtrl.clear();
            profileController.userProfile.value = null;
            profileController.candidateProfiles.clear();
            profileController.filteredCandidates.clear();
          } else {
            // reload profile for new user
            profileController.loadUserProfile();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _nameCtrl.dispose();
    _companyCtrl.dispose();
    _jobDescCtrl.dispose();
    _searchCtrl.dispose();
    tabController.dispose();
    super.dispose();
  }

  // ---- actions ----

  Future<void> _saveHRProfile() async {
    if (_nameCtrl.text.trim().isEmpty) {
        Get.snackbar('Validation Error', 'Please enter your name',
          backgroundColor: Colors.red.withOpacity(0.85),
          colorText: Colors.white);
      return;
    }

    if (profileController.userProfile.value == null) {
      await profileController.createUserProfile(
        name: _nameCtrl.text.trim(),
        role: 'hr',
        company: _companyCtrl.text.trim(),
        jobDescription: _jobDescCtrl.text.trim(),
      );
      // Load candidates after first profile creation
      await profileController.loadCandidateProfiles();
      // If job description provided, run ATS top-10
      final jd = _jobDescCtrl.text.trim();
      if (jd.isNotEmpty) await profileController.atsFilterTop(jd, topN: 10);
      // Show candidates tab with ATS-filtered results
      tabController.index = 1;
    } else {
      await profileController.updateUserProfile(
        name: _nameCtrl.text.trim(),
        company: _companyCtrl.text.trim(),
        jobDescription: _jobDescCtrl.text.trim(),
      );
      // After update, reload candidates and apply ATS if JD provided
      await profileController.loadCandidateProfiles();
      final jd = _jobDescCtrl.text.trim();
      if (jd.isNotEmpty) await profileController.atsFilterTop(jd, topN: 10);
      // Show candidates tab with ATS-filtered results
      tabController.index = 1;
    }
  }

  void _applyTextFilter() {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) {
      profileController.filterCandidatesLocal('');
    } else {
      profileController.filterCandidatesLocal(q);
    }
  }

  Future<void> _runGeminiFilter() async {
    final jd = _jobDescCtrl.text.trim();
    if (jd.isEmpty) {
      // Try saved job description
      final saved = profileController.userProfile.value?.jobDescription ?? '';
      if (saved.isEmpty) {
        Get.snackbar(
          'No Job Description',
          'Please enter a job description in the Profile tab first, then run AI Filter',
          duration: const Duration(seconds: 4),
        );
        return;
      }
      await profileController.geminiFilterCandidates(saved);
    } else {
      await profileController.geminiFilterCandidates(jd);
    }
  }

  void _sendBulkEmail() {
    final emails = profileController.getSelectedCandidateEmails();
    if (emails.isEmpty) {
      Get.snackbar('No Selection', 'Please select at least one candidate');
      return;
    }
    if (!Get.isRegistered<EmailComposerController>()) {
      Get.put(EmailComposerController());
    }
    Get.to(() => EmailComposerScreen(recipientEmail: emails.join(';')));
  }

  void _sendSingleEmail(String email) {
    if (email.trim().isEmpty) {
      Get.snackbar('No Email', 'Candidate email is not available');
      return;
    }

    if (!Get.isRegistered<EmailComposerController>()) {
      Get.put(EmailComposerController());
    }
    // Pass email both via constructor and Get.arguments so controller.onInit can pick it up
    Get.to(() => EmailComposerScreen(recipientEmail: email), arguments: {'initialEmail': email});
  }

  Future<void> _openResume(String url) async {
    try {
        if (url.startsWith('inline://')) {
        final id = url.replaceFirst('inline://', '');
        final file = await profileController.getInlineResumeFile(id);
        if (file == null) {
          Get.snackbar('Error', 'Could not retrieve resume');
          return;
        }
          try {
            await OpenFilex.open(file.path);
            return;
          } catch (e) {
            debugPrint('DEBUG: OpenFilex.open failed: $e');
            Get.snackbar('Error', 'Could not open resume file');
            return;
          }
        return;
      }
      // Normalize and attempt to open remote URL
      final uri = Uri.tryParse(url.trim());
      if (uri == null) {
        Get.snackbar('Error', 'Invalid resume URL');
        return;
      }

      bool launched = false;
      try {
        if (await canLaunchUrl(uri)) {
          launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      } catch (e) {
        debugPrint('DEBUG: launchUrl failed: $e');
      }

      if (!launched) {
        // Try fallback using launchUrlString via parsing to string
        try {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (e) {
          Get.snackbar('Error', 'Could not open resume: $e');
        }
      }
      } catch (e) {
        debugPrint('DEBUG: Failed to open resume: $e');
        Get.snackbar('Error', 'Failed to open resume');
      }
  }

  Future<void> _confirmChangeRole() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Role'),
        content: const Text(
            'Changing your role will delete your current profile. Continue?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Change Role',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) await profileController.changeRole();
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Profile'),
        content:
            const Text('This will permanently delete your HR profile. Continue?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) await profileController.deleteUserProfile();
  }

  Future<void> _callNumber(String number) async {
    try {
      final uri = Uri.parse('tel:$number');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        Get.snackbar('Error', 'Could not initiate call');
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to call: $e');
    }
  }

  // ---- build ----

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HR Dashboard'),
        centerTitle: true,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'change_role') _confirmChangeRole();
              if (v == 'delete') _confirmDelete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'change_role',
                child: Row(children: [
                  Icon(Icons.swap_horiz, color: Colors.orange),
                  SizedBox(width: 8),
                  Text('Change Role'),
                ]),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(children: [
                  Icon(Icons.delete_forever, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Delete Profile',
                      style: TextStyle(color: Colors.red)),
                ]),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person), text: 'My Profile'),
            Tab(icon: Icon(Icons.people_alt), text: 'Find Candidates'),
          ],
        ),
      ),
      body: TabBarView(
        controller: tabController,
        children: [
          _buildProfileTab(),
          _buildCandidatesTab(),
        ],
      ),
    );
  }

  // ---- Profile tab ----

  Widget _buildProfileTab() {
    return Obx(
      () => Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Email
                  _label('Email'),
                  _readOnly(profileController.currentUser?.email ?? '',
                      icon: Icons.email_outlined),
                  const SizedBox(height: 16),

                  // Name
                  _label('Full Name *'),
                  _field(_nameCtrl, 'Enter your full name'),
                  const SizedBox(height: 16),

                  // Company
                  _label('Company Name'),
                  _field(_companyCtrl, 'Enter your company name'),
                  const SizedBox(height: 16),

                  // Job Description
                  _label('Job Description'),
                  TextField(
                    controller: _jobDescCtrl,
                    keyboardType: TextInputType.multiline,
                    maxLines: null,
                    minLines: 6,
                    decoration: InputDecoration(
                      hintText:
                          'Paste the full job description here.\nGemini AI will use this to rank candidate resumes.',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.info_outline,
                          size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'This job description is also used by Gemini AI to rank candidates.',
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey[600]),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton(
                  onPressed: profileController.isLoading.value ? null : _saveHRProfile,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: Colors.blue,
                    disabledBackgroundColor: Colors.grey,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: profileController.isLoading.value
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(Colors.white)))
                      : const Text('Save Profile',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: profileController.isLoading.value ? null : _confirmDelete,
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text('Delete Profile', style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Candidates tab ----

  Widget _buildCandidatesTab() {
    return Column(
      children: [
        // Filter panel
        Container(
          padding: const EdgeInsets.all(12),
          color: Colors.blue[50],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Text search row
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => _applyTextFilter(),
                      decoration: InputDecoration(
                        hintText:
                            'Search by skill, field, locationâ€¦',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                        contentPadding:
                            const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      _searchCtrl.clear();
                      profileController.filteredCandidates.assignAll(
                          profileController.candidateProfiles);
                      profileController.geminiReasonings.clear();
                    },
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('All'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[300],
                        foregroundColor: Colors.black87),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Gemini AI filter button
              SizedBox(
                width: double.infinity,
                child: Obx(
                  () => ElevatedButton.icon(
                    onPressed: profileController.isGeminiLoading.value
                        ? null
                        : _runGeminiFilter,
                    icon: profileController.isGeminiLoading.value
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                    Colors.white)))
                        : const Icon(Icons.auto_awesome),
                    label: Obx(() => Text(
                      profileController.isGeminiLoading.value
                          ? 'AI Rankingâ€¦ ${profileController.geminiProgress.value}/${profileController.geminiTotal.value}'
                          : 'AI Filter with Gemini',
                    )),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Uses the job description from your Profile tab to rank candidates by AI match score.',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final jd = _jobDescCtrl.text.trim().isEmpty
                        ? profileController.userProfile.value?.jobDescription ?? ''
                        : _jobDescCtrl.text.trim();
                    if (jd.isEmpty) {
                      Get.snackbar('No Job Description', 'Please provide a job description in your Profile tab');
                      return;
                    }
                    // Compute top 10 and also update ATS scores for display
                    await profileController.atsFilterTop(jd, topN: 10);
                    await profileController.scoreAllCandidates(jd);
                  },
                  icon: const Icon(Icons.assessment),
                  label: const Text('ATS Filter (Top 10)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Stats & bulk actions
              Obx(() {
                final total =
                    profileController.filteredCandidates.length;
                final selected =
                    profileController.selectedCandidates.length;
                return Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$total candidate${total == 1 ? '' : 's'} â€¢ $selected selected',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ),
                    if (total > 0) ...[
                      TextButton(
                        onPressed: profileController.selectAllCandidates,
                        child: const Text('Select All',
                            style: TextStyle(fontSize: 12)),
                      ),
                      TextButton(
                        onPressed: profileController.clearSelection,
                        child: const Text('Clear',
                            style: TextStyle(fontSize: 12)),
                      ),
                    ],
                    if (selected > 0)
                      ElevatedButton.icon(
                        onPressed: _sendBulkEmail,
                        icon: const Icon(Icons.send, size: 16),
                        label:
                            Text('Email $selected', style: const TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                        ),
                      ),
                  ],
                );
              }),
            ],
          ),
        ),

        // Candidates list
        Expanded(
          child: Obx(() {
            if (profileController.isLoading.value ||
                profileController.isGeminiLoading.value) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Obx(() => Text(
                      profileController.isGeminiLoading.value
                          ? 'AI is analyzing candidatesâ€¦ ${profileController.geminiProgress.value}/${profileController.geminiTotal.value}'
                          : 'Loading candidatesâ€¦',
                      style: const TextStyle(color: Colors.grey),
                    )),
                  ],
                ),
              );
            }

            if (profileController.filteredCandidates.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_search,
                        size: 80, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    const Text('No candidates found',
                        style:
                            TextStyle(fontSize: 18, color: Colors.grey)),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: profileController.loadCandidateProfiles,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reload'),
                    ),
                  ],
                ),
              );
            }

            // If any candidate is missing an ATS score and we have a job description
            // (either typed in the JD field or saved in the profile), compute ATS
            // scores for the current view once so the badge shows automatically.
            final _jdForScoring = _jobDescCtrl.text.trim().isEmpty
                ? profileController.userProfile.value?.jobDescription ?? ''
                : _jobDescCtrl.text.trim();
            final _needsScoring = profileController.filteredCandidates.any((c) => c.atsScore == null) && _jdForScoring.isNotEmpty && !profileController.isLoading.value && !profileController.isGeminiLoading.value;
            if (_needsScoring) {
              Future.microtask(() => profileController.scoreAllCandidates(_jdForScoring));
            }

            return ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount:
                  profileController.filteredCandidates.length,
              itemBuilder: (ctx, i) =>
                  _buildCandidateCard(profileController.filteredCandidates[i]),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCandidateCard(UserProfile candidate) {
    return Obx(() {
      final isSelected = profileController.selectedCandidates
          .contains(candidate.id);
      final atsScore = candidate.atsScore;
      final aiScore = candidate.geminiMatchScore;
      final reasoning = candidate.id != null
          ? profileController.geminiReasonings[candidate.id!]
          : null;
      Color _scoreColor(double s) {
        if (s >= 70) return Colors.green;
        if (s >= 40) return Colors.orange;
        return Colors.red;
      }

      return Card(
        margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        elevation: isSelected ? 4 : 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected ? Colors.blue : Colors.transparent,
            width: 2,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (candidate.id != null) {
              profileController.toggleCandidateSelection(candidate.id!);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  children: [
                    Checkbox(
                      value: isSelected,
                      onChanged: (_) {
                        if (candidate.id != null) {
                          profileController.toggleCandidateSelection(
                              candidate.id!);
                        }
                      },
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(candidate.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                          if (candidate.field != null)
                            Text(candidate.field!,
                                style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.blue[700])),
                        ],
                      ),
                    ),
                    // ATS and AI Score badges
                    if (atsScore != null)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (() {
                            final c = _scoreColor(atsScore);
                            return Color.fromRGBO(c.red, c.green, c.blue, 0.12);
                          })(),
                          border: Border.all(color: _scoreColor(atsScore)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'ATS ${atsScore.toStringAsFixed(0)}%',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _scoreColor(atsScore),
                              fontSize: 12),
                        ),
                      )
                    else
                      // Quick compute button when ATS hasn't been computed yet
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: TextButton(
                          onPressed: () {
                            final jd = _jobDescCtrl.text.trim().isEmpty
                                ? profileController.userProfile.value?.jobDescription ?? ''
                                : _jobDescCtrl.text.trim();
                            if (jd.isEmpty) {
                              Get.snackbar('No Job Description', 'Please enter a job description in the Profile tab first', duration: const Duration(seconds: 3));
                              return;
                            }
                            final s = profileController.calculateAtsScore(candidate, jd);
                            final updated = candidate.copyWith(atsScore: s);
                            final newMaster = profileController.candidateProfiles.map((c) => c.id == updated.id ? updated : c).toList();
                            profileController.candidateProfiles.assignAll(newMaster);
                            final newFiltered = profileController.filteredCandidates.map((c) => c.id == updated.id ? updated : c).toList();
                            profileController.filteredCandidates.assignAll(newFiltered);
                            Get.snackbar('ATS Score', '${updated.name} • ATS ${s.toStringAsFixed(0)}%', duration: const Duration(seconds: 3));
                          },
                          child: const Text('Compute ATS', style: TextStyle(fontSize: 12)),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.indigo,
                          ),
                        ),
                      ),
                    if (aiScore != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (() {
                            final c = _scoreColor(aiScore);
                            return Color.fromRGBO(c.red, c.green, c.blue, 0.15);
                          })(),
                          border: Border.all(color: _scoreColor(aiScore)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'AI ${aiScore.toStringAsFixed(0)}%',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _scoreColor(aiScore),
                              fontSize: 12),
                        ),
                      ),
                      // Small info button to compute/show ATS for this candidate
                      IconButton(
                        tooltip: 'Show ATS',
                        onPressed: () {
                          final jd = _jobDescCtrl.text.trim().isEmpty
                              ? profileController.userProfile.value?.jobDescription ?? ''
                              : _jobDescCtrl.text.trim();

                          if (jd.isEmpty) {
                            Get.snackbar('No Job Description', 'Please enter a job description in the Profile tab first', duration: const Duration(seconds: 3));
                            return;
                          }

                          final s = profileController.calculateAtsScore(candidate, jd);
                          final updated = candidate.copyWith(atsScore: s);

                          // Update master list and current filtered view so UI refreshes
                          final newMaster = profileController.candidateProfiles.map((c) => c.id == updated.id ? updated : c).toList();
                          profileController.candidateProfiles.assignAll(newMaster);
                          final newFiltered = profileController.filteredCandidates.map((c) => c.id == updated.id ? updated : c).toList();
                          profileController.filteredCandidates.assignAll(newFiltered);

                          Get.snackbar('ATS Score', '${updated.name} • ATS ${s.toStringAsFixed(0)}%', duration: const Duration(seconds: 3));
                        },
                        icon: const Icon(Icons.info_outline, size: 18),
                      ),
                  ],
                ),

                // Details
                Padding(
                  padding: const EdgeInsets.only(left: 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Email
                      _infoRow(
                          Icons.email_outlined, candidate.email),
                      // Location
                      if (candidate.location?.isNotEmpty == true)
                        _infoRow(Icons.location_on_outlined,
                            candidate.location!),
                      // Skills chips
                      if (candidate.skills?.isNotEmpty == true) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: candidate.skills!
                              .take(5)
                              .map((s) => Chip(
                                    label: Text(s,
                                        style: const TextStyle(
                                            fontSize: 11)),
                                    visualDensity:
                                        VisualDensity.compact,
                                    backgroundColor:
                                        Colors.purple.withOpacity(0.08),
                                    padding: EdgeInsets.zero,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ))
                              .toList(),
                        ),
                      ],
                      // Education
                      if (candidate.education?.isNotEmpty == true)
                        _infoRow(
                            Icons.school_outlined,
                            candidate.education!.take(2).join(' | ')),
                      // Experience
                      if (candidate.experience?.isNotEmpty == true)
                        _infoRow(
                            Icons.work_outline,
                            candidate.experience!.take(2).join(' | ')),
                      // AI reasoning
                      if (reasoning != null && reasoning.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: Colors.deepPurple.withOpacity(0.2)),
                          ),
                          child: Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.auto_awesome,
                                  size: 14,
                                  color: Colors.deepPurple),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  reasoning,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.deepPurple),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // Action row
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                            if (candidate.resumeUrl?.isNotEmpty == true)
                            OutlinedButton.icon(
                              onPressed: () =>
                                _openResume(candidate.resumeUrl!),
                                
                              icon: const Icon(
                                Icons.picture_as_pdf,
                                size: 16,
                                color: Colors.red),
                              label: const Text('View Resume',
                                style: TextStyle(fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                padding:
                                  const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4),
                                side: const BorderSide(
                                  color: Colors.red)),
                            ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: () =>
                                _sendSingleEmail(candidate.email),
                            icon: const Icon(Icons.contact_mail, size: 16),
                            label: const Text('Contact',
                                style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                            ),
                          ),
                            const SizedBox(width: 8),
                            if (candidate.mobileNumber?.isNotEmpty == true)
                              OutlinedButton.icon(
                                onPressed: () => _callNumber(candidate.mobileNumber!),
                                icon: const Icon(Icons.call, size: 16, color: Colors.blue),
                                label: const Text('Call', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  side: const BorderSide(color: Colors.blue),
                                ),
                              ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 13, color: Colors.grey),
          const SizedBox(width: 4),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 12, color: Colors.black87),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  // ---- widget helpers ----

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 14)),
      );

  Widget _readOnly(String value, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: Colors.grey),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              value.isEmpty ? 'â€”' : value,
              style: TextStyle(
                  fontSize: 14,
                  color: value.isEmpty ? Colors.grey : Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String hint) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }
}

