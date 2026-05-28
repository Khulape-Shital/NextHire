import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/resume_model.dart';
import '../services/resume_service.dart';
import 'resume_preview_screen.dart';

class ResumeBuilderScreen extends StatefulWidget {
  final ResumeModel? existingResume;
  final String? selectedTemplate;
  
  const ResumeBuilderScreen({
    Key? key,
    this.existingResume,
    this.selectedTemplate,
  }) : super(key: key);

  @override
  State<ResumeBuilderScreen> createState() => _ResumeBuilderScreenState();
}

class _ResumeBuilderScreenState extends State<ResumeBuilderScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  
  // Personal Info Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _summaryController = TextEditingController();
  final _linkedInController = TextEditingController();
  final _githubController = TextEditingController();
  final _portfolioController = TextEditingController();
  
  // Lists for dynamic sections
  List<Education> _educationList = [];
  List<Experience> _experienceList = [];
  List<String> _skillsList = [];
  List<Project> _projectsList = [];
  List<String> _certificationsList = [];
  List<String> _languagesList = [];
  
  bool _isLoading = false;
  String? _resumeId;
  String? _selectedTemplate;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _selectedTemplate = widget.selectedTemplate ?? 'modern';
    
    if (widget.existingResume != null) {
      _loadExistingResume();
    }
  }
  
  void _loadExistingResume() {
    final resume = widget.existingResume!;
    _resumeId = resume.id;
    _selectedTemplate = resume.templateType;
    _nameController.text = resume.fullName;
    _emailController.text = resume.email;
    _phoneController.text = resume.phone;
    _addressController.text = resume.address;
    _summaryController.text = resume.summary;
    _linkedInController.text = resume.linkedIn ?? '';
    _githubController.text = resume.github ?? '';
    _portfolioController.text = resume.portfolio ?? '';
    _educationList = List.from(resume.education);
    _experienceList = List.from(resume.experience);
    _skillsList = List.from(resume.skills);
    _projectsList = List.from(resume.projects);
    _certificationsList = List.from(resume.certifications);
    _languagesList = List.from(resume.languages);
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _summaryController.dispose();
    _linkedInController.dispose();
    _githubController.dispose();
    _portfolioController.dispose();
    super.dispose();
  }
  
  ResumeModel _buildResumeModel() {
    return ResumeModel(
      id: _resumeId,
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      address: _addressController.text.trim(),
      summary: _summaryController.text.trim(),
      linkedIn: _linkedInController.text.trim(),
      github: _githubController.text.trim(),
      portfolio: _portfolioController.text.trim(),
      education: _educationList,
      experience: _experienceList,
      skills: _skillsList,
      projects: _projectsList,
      certifications: _certificationsList,
      languages: _languagesList,
      templateType: _selectedTemplate ?? 'modern',
    );
  }
  
  Future<void> _saveResume() async {
    if (!_formKey.currentState!.validate()) {
      Get.snackbar(
        'Validation Error',
        'Please fill in all required fields',
        backgroundColor: Colors.red.shade100,
        icon: const Icon(Icons.error, color: Colors.red),
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      final resume = _buildResumeModel();
      await ResumeService.saveResumeLocally(resume);
      
      Get.snackbar(
        'Success',
        'Resume saved successfully!',
        backgroundColor: Colors.green.shade100,
        icon: const Icon(Icons.check_circle, color: Colors.green),
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to save resume: $e',
        backgroundColor: Colors.red.shade100,
        icon: const Icon(Icons.error, color: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _previewResume() async {
    if (_nameController.text.isEmpty || _emailController.text.isEmpty) {
      Get.snackbar(
        'Missing Information',
        'Please fill in at least your name and email',
        backgroundColor: Colors.orange.shade100,
        icon: const Icon(Icons.warning, color: Colors.orange),
      );
      return;
    }
    
    final resume = _buildResumeModel();
    Get.to(() => ResumePreviewScreen(resume: resume));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingResume != null ? 'Edit Resume' : 'Resume Builder'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isLoading ? null : _saveResume,
            tooltip: 'Save Resume',
          ),
          IconButton(
            icon: const Icon(Icons.preview),
            onPressed: _previewResume,
            tooltip: 'Preview & Download',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.person), text: 'Personal'),
            Tab(icon: Icon(Icons.school), text: 'Education'),
            Tab(icon: Icon(Icons.work), text: 'Experience'),
            Tab(icon: Icon(Icons.psychology), text: 'Skills'),
            Tab(icon: Icon(Icons.folder), text: 'Projects'),
            Tab(icon: Icon(Icons.more_horiz), text: 'More'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPersonalInfoTab(),
                  _buildEducationTab(),
                  _buildExperienceTab(),
                  _buildSkillsTab(),
                  _buildProjectsTab(),
                  _buildMoreTab(),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _previewResume,
        icon: const Icon(Icons.picture_as_pdf),
        label: const Text('Preview PDF'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
    );
  }
  
  Widget _buildPersonalInfoTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Basic Information', Icons.person),
          const SizedBox(height: 16),
          TextFormField(
            controller: _nameController,
            decoration: _inputDecoration('Full Name *', Icons.badge),
            validator: (value) => value?.isEmpty == true ? 'Name is required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            decoration: _inputDecoration('Email *', Icons.email),
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value?.isEmpty == true) return 'Email is required';
              if (!GetUtils.isEmail(value!)) return 'Enter a valid email';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _phoneController,
            decoration: _inputDecoration('Phone Number', Icons.phone),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _addressController,
            decoration: _inputDecoration('Address / Location', Icons.location_on),
          ),
          const SizedBox(height: 24),
          _buildSectionHeader('Professional Summary', Icons.description),
          const SizedBox(height: 16),
          TextFormField(
            controller: _summaryController,
            decoration: _inputDecoration('Write a brief summary about yourself...', Icons.notes),
            maxLines: 5,
            maxLength: 500,
          ),
          const SizedBox(height: 24),
          _buildSectionHeader('Social Links', Icons.link),
          const SizedBox(height: 16),
          TextFormField(
            controller: _linkedInController,
            decoration: _inputDecoration('LinkedIn Profile URL', Icons.link),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _githubController,
            decoration: _inputDecoration('GitHub Profile URL', Icons.code),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _portfolioController,
            decoration: _inputDecoration('Portfolio Website URL', Icons.web),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
  
  Widget _buildEducationTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSectionHeader('Education', Icons.school),
          const SizedBox(height: 16),
          ..._educationList.asMap().entries.map((entry) {
            return _buildEducationCard(entry.key, entry.value);
          }),
          const SizedBox(height: 16),
          _buildAddButton('Add Education', () => _showAddEducationDialog()),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
  
  Widget _buildEducationCard(int index, Education edu) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    edu.degree,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      onPressed: () => _showAddEducationDialog(editIndex: index),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                      onPressed: () {
                        setState(() => _educationList.removeAt(index));
                      },
                    ),
                  ],
                ),
              ],
            ),
            Text(edu.institution, style: const TextStyle(color: Colors.grey)),
            if (edu.fieldOfStudy.isNotEmpty)
              Text(edu.fieldOfStudy, style: const TextStyle(color: Colors.grey)),
            Text('${edu.startDate} - ${edu.endDate}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            if (edu.grade != null && edu.grade!.isNotEmpty)
              Text('Grade: ${edu.grade}', style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
  
  Widget _buildExperienceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSectionHeader('Work Experience', Icons.work),
          const SizedBox(height: 16),
          ..._experienceList.asMap().entries.map((entry) {
            return _buildExperienceCard(entry.key, entry.value);
          }),
          const SizedBox(height: 16),
          _buildAddButton('Add Experience', () => _showAddExperienceDialog()),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
  
  Widget _buildExperienceCard(int index, Experience exp) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    exp.jobTitle,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      onPressed: () => _showAddExperienceDialog(editIndex: index),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                      onPressed: () {
                        setState(() => _experienceList.removeAt(index));
                      },
                    ),
                  ],
                ),
              ],
            ),
            Text(exp.company, style: const TextStyle(color: Colors.grey)),
            if (exp.location.isNotEmpty)
              Text(exp.location, style: const TextStyle(color: Colors.grey)),
            Text(
              '${exp.startDate} - ${exp.isCurrentJob ? 'Present' : exp.endDate}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            if (exp.responsibilities.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...exp.responsibilities.map((r) => Padding(
                padding: const EdgeInsets.only(left: 8, top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ', style: TextStyle(fontSize: 12)),
                    Expanded(child: Text(r, style: const TextStyle(fontSize: 12))),
                  ],
                ),
              )),
            ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildSkillsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSectionHeader('Skills', Icons.psychology),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _skillsList.asMap().entries.map((entry) {
              return Chip(
                label: Text(entry.value),
                deleteIcon: const Icon(Icons.close, size: 18),
                onDeleted: () {
                  setState(() => _skillsList.removeAt(entry.key));
                },
                backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          _buildAddButton('Add Skill', () => _showAddItemDialog(
            'Add Skill',
            'Enter skill name',
            (value) => setState(() => _skillsList.add(value)),
          )),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
  
  Widget _buildProjectsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSectionHeader('Projects', Icons.folder),
          const SizedBox(height: 16),
          ..._projectsList.asMap().entries.map((entry) {
            return _buildProjectCard(entry.key, entry.value);
          }),
          const SizedBox(height: 16),
          _buildAddButton('Add Project', () => _showAddProjectDialog()),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
  
  Widget _buildProjectCard(int index, Project project) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    project.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      onPressed: () => _showAddProjectDialog(editIndex: index),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                      onPressed: () {
                        setState(() => _projectsList.removeAt(index));
                      },
                    ),
                  ],
                ),
              ],
            ),
            Text(project.description, style: const TextStyle(fontSize: 14)),
            if (project.url != null && project.url!.isNotEmpty)
              Text(project.url!, style: TextStyle(color: Colors.blue.shade700, fontSize: 12)),
            if (project.technologies.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: project.technologies.map((tech) => Chip(
                  label: Text(tech, style: const TextStyle(fontSize: 10)),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                )).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildMoreTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Certifications
          _buildSectionHeader('Certifications', Icons.verified),
          const SizedBox(height: 16),
          ..._certificationsList.asMap().entries.map((entry) {
            return ListTile(
              leading: const Icon(Icons.verified, color: Colors.green),
              title: Text(entry.value),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () {
                  setState(() => _certificationsList.removeAt(entry.key));
                },
              ),
            );
          }),
          _buildAddButton('Add Certification', () => _showAddItemDialog(
            'Add Certification',
            'Enter certification name',
            (value) => setState(() => _certificationsList.add(value)),
          )),
          
          const SizedBox(height: 24),
          
          // Languages
          _buildSectionHeader('Languages', Icons.language),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _languagesList.asMap().entries.map((entry) {
              return Chip(
                label: Text(entry.value),
                deleteIcon: const Icon(Icons.close, size: 18),
                onDeleted: () {
                  setState(() => _languagesList.removeAt(entry.key));
                },
                backgroundColor: Colors.blue.shade50,
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          _buildAddButton('Add Language', () => _showAddItemDialog(
            'Add Language',
            'Enter language (e.g., English - Fluent)',
            (value) => setState(() => _languagesList.add(value)),
          )),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
  
  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).primaryColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
          ),
        ),
      ],
    );
  }
  
  Widget _buildAddButton(String label, VoidCallback onPressed) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
  
  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: Colors.grey.shade50,
    );
  }
  
  void _showAddItemDialog(String title, String hint, Function(String) onAdd) {
    final controller = TextEditingController();
    
    Get.dialog(
      AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            border: const OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                onAdd(controller.text.trim());
                Get.back();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
  
  void _showAddEducationDialog({int? editIndex}) {
    final degreeController = TextEditingController();
    final institutionController = TextEditingController();
    final fieldController = TextEditingController();
    final startController = TextEditingController();
    final endController = TextEditingController();
    final gradeController = TextEditingController();
    
    if (editIndex != null) {
      final edu = _educationList[editIndex];
      degreeController.text = edu.degree;
      institutionController.text = edu.institution;
      fieldController.text = edu.fieldOfStudy;
      startController.text = edu.startDate;
      endController.text = edu.endDate;
      gradeController.text = edu.grade ?? '';
    }
    
    Get.dialog(
      AlertDialog(
        title: Text(editIndex != null ? 'Edit Education' : 'Add Education'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: degreeController,
                decoration: const InputDecoration(labelText: 'Degree *', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: institutionController,
                decoration: const InputDecoration(labelText: 'Institution *', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: fieldController,
                decoration: const InputDecoration(labelText: 'Field of Study', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: startController,
                      decoration: const InputDecoration(labelText: 'Start Date *', border: OutlineInputBorder(), hintText: 'e.g., 2020'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: endController,
                      decoration: const InputDecoration(labelText: 'End Date *', border: OutlineInputBorder(), hintText: 'e.g., 2024'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: gradeController,
                decoration: const InputDecoration(labelText: 'Grade/GPA', border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (degreeController.text.isNotEmpty && 
                  institutionController.text.isNotEmpty &&
                  startController.text.isNotEmpty &&
                  endController.text.isNotEmpty) {
                final edu = Education(
                  degree: degreeController.text.trim(),
                  institution: institutionController.text.trim(),
                  fieldOfStudy: fieldController.text.trim(),
                  startDate: startController.text.trim(),
                  endDate: endController.text.trim(),
                  grade: gradeController.text.trim(),
                );
                setState(() {
                  if (editIndex != null) {
                    _educationList[editIndex] = edu;
                  } else {
                    _educationList.add(edu);
                  }
                });
                Get.back();
              }
            },
            child: Text(editIndex != null ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }
  
  void _showAddExperienceDialog({int? editIndex}) {
    final titleController = TextEditingController();
    final companyController = TextEditingController();
    final locationController = TextEditingController();
    final startController = TextEditingController();
    final endController = TextEditingController();
    final responsibilitiesController = TextEditingController();
    bool isCurrentJob = false;
    
    if (editIndex != null) {
      final exp = _experienceList[editIndex];
      titleController.text = exp.jobTitle;
      companyController.text = exp.company;
      locationController.text = exp.location;
      startController.text = exp.startDate;
      endController.text = exp.endDate;
      isCurrentJob = exp.isCurrentJob;
      responsibilitiesController.text = exp.responsibilities.join('\n');
    }
    
    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(editIndex != null ? 'Edit Experience' : 'Add Experience'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Job Title *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: companyController,
                    decoration: const InputDecoration(labelText: 'Company *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationController,
                    decoration: const InputDecoration(labelText: 'Location', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: startController,
                          decoration: const InputDecoration(labelText: 'Start Date *', border: OutlineInputBorder(), hintText: 'e.g., Jan 2022'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: endController,
                          enabled: !isCurrentJob,
                          decoration: InputDecoration(
                            labelText: 'End Date',
                            border: const OutlineInputBorder(),
                            hintText: isCurrentJob ? 'Present' : 'e.g., Dec 2023',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: isCurrentJob,
                    onChanged: (value) {
                      setDialogState(() {
                        isCurrentJob = value ?? false;
                        if (isCurrentJob) endController.clear();
                      });
                    },
                    title: const Text('I currently work here'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: responsibilitiesController,
                    decoration: const InputDecoration(
                      labelText: 'Responsibilities (one per line)',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    maxLines: 4,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  if (titleController.text.isNotEmpty && 
                      companyController.text.isNotEmpty &&
                      startController.text.isNotEmpty) {
                    final responsibilities = responsibilitiesController.text
                        .split('\n')
                        .where((r) => r.trim().isNotEmpty)
                        .map((r) => r.trim())
                        .toList();
                    
                    final exp = Experience(
                      jobTitle: titleController.text.trim(),
                      company: companyController.text.trim(),
                      location: locationController.text.trim(),
                      startDate: startController.text.trim(),
                      endDate: isCurrentJob ? '' : endController.text.trim(),
                      isCurrentJob: isCurrentJob,
                      responsibilities: responsibilities,
                    );
                    setState(() {
                      if (editIndex != null) {
                        _experienceList[editIndex] = exp;
                      } else {
                        _experienceList.add(exp);
                      }
                    });
                    Get.back();
                  }
                },
                child: Text(editIndex != null ? 'Update' : 'Add'),
              ),
            ],
          );
        },
      ),
    );
  }
  
  void _showAddProjectDialog({int? editIndex}) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final urlController = TextEditingController();
    final techController = TextEditingController();
    
    if (editIndex != null) {
      final project = _projectsList[editIndex];
      nameController.text = project.name;
      descriptionController.text = project.description;
      urlController.text = project.url ?? '';
      techController.text = project.technologies.join(', ');
    }
    
    Get.dialog(
      AlertDialog(
        title: Text(editIndex != null ? 'Edit Project' : 'Add Project'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Project Name *', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description *',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: urlController,
                decoration: const InputDecoration(labelText: 'Project URL', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: techController,
                decoration: const InputDecoration(
                  labelText: 'Technologies (comma separated)',
                  border: OutlineInputBorder(),
                  hintText: 'e.g., Flutter, Firebase, REST API',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty && descriptionController.text.isNotEmpty) {
                final technologies = techController.text
                    .split(',')
                    .where((t) => t.trim().isNotEmpty)
                    .map((t) => t.trim())
                    .toList();
                
                final project = Project(
                  name: nameController.text.trim(),
                  description: descriptionController.text.trim(),
                  url: urlController.text.trim(),
                  technologies: technologies,
                );
                setState(() {
                  if (editIndex != null) {
                    _projectsList[editIndex] = project;
                  } else {
                    _projectsList.add(project);
                  }
                });
                Get.back();
              }
            },
            child: Text(editIndex != null ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }
}
