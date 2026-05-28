import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/resume_model.dart';
import '../services/resume_service.dart';
import 'resume_builder_screen.dart';
import 'template_selection_screen.dart';

class ResumeListScreen extends StatefulWidget {
  const ResumeListScreen({Key? key}) : super(key: key);

  @override
  State<ResumeListScreen> createState() => _ResumeListScreenState();
}

class _ResumeListScreenState extends State<ResumeListScreen> {
  List<ResumeModel> _resumes = [];
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadResumes();
  }
  
  Future<void> _loadResumes() async {
    setState(() => _isLoading = true);
    try {
      _resumes = await ResumeService.getLocalResumes();
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to load resumes: $e',
        backgroundColor: Colors.red.shade100,
        icon: const Icon(Icons.error, color: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _deleteResume(String id, String name) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete Resume'),
        content: Text('Are you sure you want to delete "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      try {
        await ResumeService.deleteLocalResume(id);
        await _loadResumes();
        Get.snackbar(
          'Deleted',
          'Resume deleted successfully',
          backgroundColor: Colors.green.shade100,
          icon: const Icon(Icons.check_circle, color: Colors.green),
        );
      } catch (e) {
        Get.snackbar(
          'Error',
          'Failed to delete resume: $e',
          backgroundColor: Colors.red.shade100,
          icon: const Icon(Icons.error, color: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Resume Builder'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadResumes,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _resumes.isEmpty
              ? _buildEmptyState()
              : _buildResumeList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Get.to(() => const TemplateSelectionScreen());
          _loadResumes(); // Refresh list after returning
        },
        icon: const Icon(Icons.add),
        label: const Text('Create Resume'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
    );
  }
  
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.description_outlined,
              size: 100,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 24),
            Text(
              'No Resumes Yet',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Create your first professional resume and download it as a PDF',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () async {
                await Get.to(() => const TemplateSelectionScreen());
                _loadResumes();
              },
              icon: const Icon(Icons.add),
              label: const Text('Create Your First Resume'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildResumeList() {
    return RefreshIndicator(
      onRefresh: _loadResumes,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _resumes.length,
        itemBuilder: (context, index) {
          final resume = _resumes[index];
          return _buildResumeCard(resume);
        },
      ),
    );
  }
  
  Widget _buildResumeCard(ResumeModel resume) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () async {
          await Get.to(() => ResumeBuilderScreen(existingResume: resume));
          _loadResumes();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(context).primaryColor,
                      child: Text(
                        resume.fullName.isNotEmpty ? resume.fullName[0].toUpperCase() : '?',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          resume.fullName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              resume.email,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).primaryColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                resume.templateType,
                                style: TextStyle(
                                  color: Theme.of(context).primaryColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'edit') {
                        await Get.to(() => ResumeBuilderScreen(existingResume: resume));
                        _loadResumes();
                      } else if (value == 'delete') {
                        _deleteResume(resume.id!, resume.fullName);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, size: 20),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 20, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 24),
              // Stats Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(Icons.school, '${resume.education.length}', 'Education'),
                  _buildStatItem(Icons.work, '${resume.experience.length}', 'Experience'),
                  _buildStatItem(Icons.psychology, '${resume.skills.length}', 'Skills'),
                  _buildStatItem(Icons.folder, '${resume.projects.length}', 'Projects'),
                ],
              ),
              const SizedBox(height: 12),
              // Last Updated
              if (resume.updatedAt != null)
                Text(
                  'Last updated: ${_formatDate(resume.updatedAt!)}',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildStatItem(IconData icon, String count, String label) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        const SizedBox(height: 4),
        Text(
          count,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
        ),
      ],
    );
  }
  
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
