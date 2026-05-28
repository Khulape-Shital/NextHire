import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:autojobmail/controllers/job_posting_controller.dart';
import 'package:autojobmail/models/job_posting_model.dart';
import 'dart:io';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';

class AddEditJobPostingScreen extends StatefulWidget {
  final JobPosting? existingPosting;

  const AddEditJobPostingScreen({Key? key, this.existingPosting}) : super(key: key);

  @override
  State<AddEditJobPostingScreen> createState() => _AddEditJobPostingScreenState();
}

class _AddEditJobPostingScreenState extends State<AddEditJobPostingScreen> {
  late JobPostingController controller;
  late TextEditingController companyNameController;
  late TextEditingController companyDetailsController;
  late TextEditingController jobRoleController;
  late TextEditingController jobLocationController;
  late TextEditingController jobCriteriaController;
  late TextEditingController salaryController;
  File? selectedImage;

  @override
  void initState() {
    super.initState();
    controller = Get.find<JobPostingController>();

    companyNameController = TextEditingController(text: widget.existingPosting?.companyName ?? '');
    companyDetailsController = TextEditingController(text: widget.existingPosting?.companyDetails ?? '');
    jobRoleController = TextEditingController(text: widget.existingPosting?.jobRole ?? '');
    jobLocationController = TextEditingController(text: widget.existingPosting?.jobLocation ?? '');
    jobCriteriaController = TextEditingController(text: widget.existingPosting?.jobCriteria ?? '');
    salaryController = TextEditingController(text: widget.existingPosting?.salary ?? '');
  }

  @override
  void dispose() {
    companyNameController.dispose();
    companyDetailsController.dispose();
    jobRoleController.dispose();
    jobLocationController.dispose();
    jobCriteriaController.dispose();
    salaryController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        selectedImage = File(pickedFile.path);
      });
    }
  }

  void _submitForm() async {
    if (companyNameController.text.isEmpty ||
        jobRoleController.text.isEmpty ||
        jobLocationController.text.isEmpty ||
        salaryController.text.isEmpty) {
      Get.snackbar('Error', 'Please fill all required fields');
      return;
    }

    if (widget.existingPosting == null && selectedImage == null) {
      Get.snackbar('Error', 'Please select a background image for new posting');
      return;
    }

    if (widget.existingPosting != null) {
      // Update existing posting
      await controller.updateJobPosting(
        jobPostingId: widget.existingPosting!.id!,
        companyName: companyNameController.text,
        companyDetails: companyDetailsController.text,
        jobRole: jobRoleController.text,
        jobLocation: jobLocationController.text,
        jobCriteria: jobCriteriaController.text,
        salary: salaryController.text,
        existingPosting: widget.existingPosting!,
        backgroundImage: selectedImage,
      );
    } else {
      // Create new posting
      await controller.createJobPosting(
        companyName: companyNameController.text,
        companyDetails: companyDetailsController.text,
        jobRole: jobRoleController.text,
        jobLocation: jobLocationController.text,
        jobCriteria: jobCriteriaController.text,
        salary: salaryController.text,
        backgroundImage: selectedImage,
      );
    }

    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingPosting != null ? 'Edit Job Posting' : 'Create Job Posting'),
        elevation: 0,
      ),
      body: Obx(
        () => controller.isLoading.value
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Background Image Upload
                    Container(
                      height: 200,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: selectedImage != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(selectedImage!, fit: BoxFit.cover),
                            )
                          : widget.existingPosting?.backgroundImageUrl != null && widget.existingPosting!.backgroundImageUrl.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: widget.existingPosting!.backgroundImageUrl.startsWith('data:image')
                                      ? Image.memory(
                                          base64Decode(
                                            widget.existingPosting!.backgroundImageUrl.split(',').last,
                                          ),
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) {
                                            return Center(
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  const Icon(Icons.image_not_supported, size: 50),
                                                  const SizedBox(height: 10),
                                                  const Text('No Image'),
                                                  const SizedBox(height: 10),
                                                  ElevatedButton(
                                                    onPressed: _pickImage,
                                                    child: const Text('Upload New Image'),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        )
                                      : Image.network(
                                          widget.existingPosting!.backgroundImageUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) {
                                            return Center(
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  const Icon(Icons.image_not_supported, size: 50),
                                                  const SizedBox(height: 10),
                                                  const Text('No Image'),
                                                  const SizedBox(height: 10),
                                                  ElevatedButton(
                                                    onPressed: _pickImage,
                                                    child: const Text('Upload New Image'),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                )
                              : Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                                      const SizedBox(height: 10),
                                      const Text('No image selected'),
                                      const SizedBox(height: 10),
                                      ElevatedButton(
                                        onPressed: _pickImage,
                                        child: const Text('Upload Image'),
                                      ),
                                    ],
                                  ),
                                ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.image),
                      label: const Text('Change Background Image'),
                    ),
                    const SizedBox(height: 20),
                    // Form Fields
                    _buildTextField('Company Name *', companyNameController),
                    const SizedBox(height: 16),
                    _buildTextField(
                      'Company Details',
                      companyDetailsController,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField('Job Role *', jobRoleController),
                    const SizedBox(height: 16),
                    _buildTextField('Job Location *', jobLocationController),
                    const SizedBox(height: 16),
                    _buildTextField(
                      'Job Criteria',
                      jobCriteriaController,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField('Salary *', salaryController),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _submitForm,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(widget.existingPosting != null ? 'Update Job Posting' : 'Create Job Posting'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }
}
