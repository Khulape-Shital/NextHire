import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:open_filex/open_filex.dart';
import 'package:autojobmail/controllers/profile_controller.dart';
import 'package:autojobmail/models/user_profile_model.dart';
import 'dart:typed_data';

class CandidateProfileScreen extends StatefulWidget {
  const CandidateProfileScreen({Key? key}) : super(key: key);

  @override
  State<CandidateProfileScreen> createState() => _CandidateProfileScreenState();
}

class _CandidateProfileScreenState extends State<CandidateProfileScreen> {
  late ProfileController controller;

  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _educationCtrl = TextEditingController();
  final _experienceCtrl = TextEditingController();
  final _skillCtrl = TextEditingController();

  String? selectedField;
  bool wantsAutoHire = false;
  List<String> educationList = [];
  List<String> experienceList = [];
  List<String> skillList = [];

  // Resume state
  String? _pendingResumeFileName;
  Uint8List? _pendingResumeBytes;
  String? _uploadedResumeUrl;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ProfileController>();
    _prefill();
    // Update fields when profile loads or changes
    ever(controller.userProfile, (_) {
      if (mounted) setState(() => _prefill());
    });
  }

  void _prefill() {
    final profile = controller.userProfile.value;
    if (profile != null) {
      _nameCtrl.text = profile.name;
      _mobileCtrl.text = profile.mobileNumber ?? '';
      _locationCtrl.text = profile.location ?? '';
      selectedField = profile.field;
      wantsAutoHire = profile.wantsAutoHire ?? false;
      educationList = List<String>.from(profile.education ?? []);
      experienceList = List<String>.from(profile.experience ?? []);
      skillList = List<String>.from(profile.skills ?? []);
      _uploadedResumeUrl = profile.resumeUrl;
    }
  }

  bool get _hasResume =>
      _pendingResumeBytes != null || _uploadedResumeUrl != null;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _locationCtrl.dispose();
    _educationCtrl.dispose();
    _experienceCtrl.dispose();
    _skillCtrl.dispose();
    super.dispose();
  }

  void _addToList(TextEditingController ctrl, List<String> list) {
    final v = ctrl.text.trim();
    if (v.isEmpty) return;
    setState(() {
      list.add(v);
      ctrl.clear();
    });
  }

  void _removeFromList(List<String> list, int index) {
    setState(() => list.removeAt(index));
  }

  Future<void> _pickResume() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
        withData: true, // Ensures bytes are always available (fixes crash on Android/iOS/Web)
      );
      if (result == null) return;
      final file = result.files.single;
      final bytes = file.bytes;
      final name = file.name;
      if (bytes == null || bytes.isEmpty) {
        Get.snackbar('Error', 'Could not read file. Please try again.',
            backgroundColor: Colors.red, colorText: Colors.white);
        return;
      }
      setState(() {
        _pendingResumeBytes = bytes;
        _pendingResumeFileName = name;
      });
    } catch (e) {
      Get.snackbar('Error', 'Failed to pick file: $e',
          backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) {
        Get.snackbar('Validation Error', 'Please enter your full name',
          backgroundColor: Colors.red.withOpacity(0.85),
          colorText: Colors.white);
      return;
    }

    String? finalResumeUrl = _uploadedResumeUrl;

    if (_pendingResumeBytes != null) {
      setState(() => _isUploading = true);
      try {
        final url = await controller.uploadResumeBytes(
          bytes: _pendingResumeBytes!,
          fileName: _pendingResumeFileName ?? 'resume.pdf',
        );
        if (url != null) {
          finalResumeUrl = url;
          setState(() {
            _uploadedResumeUrl = url;
            _pendingResumeBytes = null;
            _pendingResumeFileName = null;
          });
        } else {
          setState(() => _isUploading = false);
          return;
        }
      } catch (e) {
        setState(() => _isUploading = false);
        Get.snackbar('Upload Error', 'Failed to upload resume: $e',
            backgroundColor: Colors.red, colorText: Colors.white);
        return;
      } finally {
        setState(() => _isUploading = false);
      }
    }

    if (controller.userProfile.value == null) {
      await controller.createUserProfile(
        name: _nameCtrl.text.trim(),
        role: 'candidate',
        mobileNumber: _mobileCtrl.text.trim(),
        location: _locationCtrl.text.trim(),
        field: selectedField,
        skills: List<String>.from(skillList),
        education: List<String>.from(educationList),
        experience: List<String>.from(experienceList),
        resumeUrl: finalResumeUrl,
        wantsAutoHire: wantsAutoHire,
      );
    } else {
      await controller.updateUserProfile(
        name: _nameCtrl.text.trim(),
        mobileNumber: _mobileCtrl.text.trim(),
        location: _locationCtrl.text.trim(),
        field: selectedField,
        skills: List<String>.from(skillList),
        education: List<String>.from(educationList),
        experience: List<String>.from(experienceList),
        resumeUrl: finalResumeUrl,
        wantsAutoHire: wantsAutoHire,
      );
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Profile'),
        content: const Text(
            'This will permanently delete your profile. Continue?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) await controller.deleteUserProfile();
  }

  Future<void> _confirmChangeRole() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Role'),
        content: const Text(
            'Changing your role will delete your current profile. You will set up a new one. Continue?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Change Role',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) await controller.changeRole();
  }

  Future<void> _openResume(String url) async {
    try {
      if (url.startsWith('inline://')) {
        final id = url.replaceFirst('inline://', '');
        final file = await controller.getInlineResumeFile(id);
        if (file == null) {
          Get.snackbar('Error', 'Could not retrieve resume');
          return;
        }
        try {
          await OpenFilex.open(file.path);
        } catch (e) {
          Get.snackbar('Error', 'Could not open resume file');
        }
        return;
      }

      final uri = Uri.tryParse(url);
      if (uri == null) return;
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        Get.snackbar('Error', 'Could not open resume URL');
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to open resume: $e');
    }
  }

  // ---- build ----

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Candidate Profile'),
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
      ),
      body: Obx(
        () => Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Email (read-only)
                  _sectionLabel('Email'),
                  _readOnlyField(
                    controller.currentUser?.email ?? '',
                    icon: Icons.email_outlined,
                  ),
                  const SizedBox(height: 16),

                  // Full Name
                  _sectionLabel('Full Name *'),
                  _inputField(_nameCtrl, 'Enter your full name'),
                  const SizedBox(height: 16),

                  // Mobile
                  _sectionLabel('Mobile Number'),
                  _inputField(_mobileCtrl, 'e.g. +91 99999 99999',
                      type: TextInputType.phone),
                  const SizedBox(height: 16),

                  // Location
                  _sectionLabel('Location'),
                  _inputField(_locationCtrl, 'City, State, Country'),
                  const SizedBox(height: 16),

                  // Career Field
                  _sectionLabel('Career Field / Domain'),
                  _buildFieldDropdown(),
                  const SizedBox(height: 16),

                  // Skills
                  _sectionLabel('Skills'),
                  _buildChipListInput(
                    ctrl: _skillCtrl,
                    hint: 'e.g. Flutter, Python, Leadership',
                    items: skillList,
                    chipColor: Colors.purple,
                  ),
                  const SizedBox(height: 16),

                  // Education
                  _sectionLabel('Education'),
                  _buildChipListInput(
                    ctrl: _educationCtrl,
                    hint: 'e.g. B.Tech CS – XYZ University (2022)',
                    items: educationList,
                    chipColor: Colors.blue,
                  ),
                  const SizedBox(height: 16),

                  // Experience
                  _sectionLabel('Experience'),
                  _buildChipListInput(
                    ctrl: _experienceCtrl,
                    hint: 'e.g. 2 yrs Flutter Developer at ABC Corp',
                    items: experienceList,
                    chipColor: Colors.teal,
                  ),
                  const SizedBox(height: 16),

                  // Resume Upload
                  _sectionLabel('Resume (PDF)'),
                  _buildResumeSection(),
                  const SizedBox(height: 16),

                  // Auto-Hire Toggle
                  _buildAutoHireToggle(),
                ],
              ),
            ),

            // Save button
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: ElevatedButton(
                onPressed: controller.isLoading.value ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: Colors.green,
                  disabledBackgroundColor: Colors.grey,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: controller.isLoading.value
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Text(
                        'Save Profile',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- widget helpers ----

  Widget _sectionLabel(String label) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(label,
            style:
                const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      );

  Widget _readOnlyField(String value, {IconData? icon}) {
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
              value.isEmpty ? '—' : value,
              style: TextStyle(
                  fontSize: 14,
                  color: value.isEmpty ? Colors.grey : Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputField(TextEditingController ctrl, String hint,
      {TextInputType type = TextInputType.text}) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      decoration: InputDecoration(
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  Widget _buildFieldDropdown() {
    return DropdownButtonFormField<String>(
      value:
          kCareerFields.contains(selectedField) ? selectedField : null,
      decoration: InputDecoration(
        border:
            OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        hintText: 'Select your career field',
      ),
      items: kCareerFields
          .map((f) => DropdownMenuItem(value: f, child: Text(f)))
          .toList(),
      onChanged: (v) => setState(() => selectedField = v),
    );
  }

  Widget _buildChipListInput({
    required TextEditingController ctrl,
    required String hint,
    required List<String> items,
    required Color chipColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: ctrl,
                decoration: InputDecoration(
                  hintText: hint,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                ),
                onSubmitted: (_) => _addToList(ctrl, items),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _addToList(ctrl, items),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add'),
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 12)),
            ),
          ],
        ),
        if (items.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(items.length, (i) {
              return Chip(
                label: Text(items[i]),
                backgroundColor: chipColor.withOpacity(0.12),
                deleteIconColor: chipColor,
                onDeleted: () => _removeFromList(items, i),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildResumeSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(
            color: _pendingResumeBytes != null
                ? Colors.orange
                : _uploadedResumeUrl != null
                    ? Colors.green
                    : Colors.grey[300]!,
            width: _hasResume ? 1.5 : 1),
        borderRadius: BorderRadius.circular(10),
        color: _pendingResumeBytes != null
            ? Colors.orange.withOpacity(0.04)
            : _uploadedResumeUrl != null
              ? Colors.green.withOpacity(0.04)
                : Colors.grey[50],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isUploading) ...[            
            const Row(
              children: [
                SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: 10),
                Text('Uploading resume…',
                    style: TextStyle(color: Colors.blue)),
              ],
            ),
            const SizedBox(height: 8),
          ] else if (_pendingResumeBytes != null) ...[
            // Pending file ready to upload
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.picture_as_pdf, color: Colors.red, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _pendingResumeFileName ?? 'resume.pdf',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${(_pendingResumeBytes!.length / 1024).toStringAsFixed(1)} KB  •  Will upload on Save',
                          style: TextStyle(fontSize: 11, color: Colors.orange[700]),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red, size: 18),
                    tooltip: 'Remove',
                    onPressed: () => setState(() {
                      _pendingResumeBytes = null;
                      _pendingResumeFileName = null;
                    }),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          ] else if (_uploadedResumeUrl != null) ...[
            // Already uploaded
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withOpacity(0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Resume uploaded successfully',
                        style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w500)),
                  ),
                  TextButton.icon(
                    onPressed: () => _openResume(_uploadedResumeUrl!),
                    icon: const Icon(Icons.open_in_new, size: 15),
                    label: const Text('View', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ] else ...[
            Row(
              children: [
                Icon(Icons.upload_file, color: Colors.grey[400], size: 28),
                const SizedBox(width: 8),
                Text('No resume uploaded yet',
                    style: TextStyle(color: Colors.grey[500], fontSize: 13)),
              ],
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isUploading ? null : _pickResume,
              icon: Icon(
                _hasResume ? Icons.swap_horiz : Icons.upload_file,
                size: 18,
              ),
              label: Text(
                _hasResume ? 'Replace Resume (PDF)' : 'Choose Resume (PDF)',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.blue[700],
                side: BorderSide(color: Colors.blue.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoHireToggle() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
            color: wantsAutoHire ? Colors.green : Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
        color: wantsAutoHire
            ? Colors.green.withOpacity(0.05)
            : Colors.grey[50],
      ),
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            wantsAutoHire
                ? Icons.check_circle
                : Icons.radio_button_unchecked,
            color: wantsAutoHire ? Colors.green : Colors.grey,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Make me visible to recruiters',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  wantsAutoHire
                      ? 'HRs can find and contact you for matching jobs'
                      : 'Your profile is hidden from recruiters',
                  style: TextStyle(
                      fontSize: 12,
                      color: wantsAutoHire
                          ? Colors.green[700]
                          : Colors.grey),
                ),
              ],
            ),
          ),
          Switch(
            value: wantsAutoHire,
            onChanged: (v) => setState(() => wantsAutoHire = v),
            activeColor: Colors.green,
          ),
        ],
      ),
    );
  }
}
