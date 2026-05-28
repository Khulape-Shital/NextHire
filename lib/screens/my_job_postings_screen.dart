import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:autojobmail/controllers/job_posting_controller.dart';
import 'package:autojobmail/screens/add_edit_job_posting_screen.dart';
import 'dart:convert';

class MyJobPostingsScreen extends StatefulWidget {
  const MyJobPostingsScreen({Key? key}) : super(key: key);

  @override
  State<MyJobPostingsScreen> createState() => _MyJobPostingsScreenState();
}

class _MyJobPostingsScreenState extends State<MyJobPostingsScreen> {
  late JobPostingController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<JobPostingController>();
    controller.loadMyJobPostings();
  }

  void _deleteJobPosting(String jobPostingId) {
    Get.dialog(
      AlertDialog(
        title: const Text('Delete Job Posting'),
        content: const Text('Are you sure you want to delete this job posting?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Get.back();
              await controller.deleteJobPosting(jobPostingId);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Job Postings'),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Get.to(() => const AddEditJobPostingScreen());
        },
        child: const Icon(Icons.add),
      ),
      body: Obx(
        () => controller.isLoading.value
            ? const Center(child: CircularProgressIndicator())
            : controller.myJobPostings.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.work_outline, size: 80, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text(
                          'No job postings yet',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () {
                            Get.to(() => const AddEditJobPostingScreen());
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Create First Posting'),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => controller.loadMyJobPostings(),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: controller.myJobPostings.length,
                      itemBuilder: (context, index) {
                        final posting = controller.myJobPostings[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Background Image
                              if (posting.backgroundImageUrl.isNotEmpty)
                                Container(
                                  height: 150,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(12),
                                      topRight: Radius.circular(12),
                                    ),
                                    image: DecorationImage(
                                      image: posting.backgroundImageUrl.startsWith('data:image')
                                          ? MemoryImage(
                                              base64Decode(
                                                posting.backgroundImageUrl.split(',').last,
                                              ),
                                            )
                                          : NetworkImage(posting.backgroundImageUrl) as ImageProvider,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Color.fromRGBO(Colors.black.red, Colors.black.green, Colors.black.blue, 0.4),
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(12),
                                        topRight: Radius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              // Content
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Company Name with Badge
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Color.fromRGBO(Colors.blue.red, Colors.blue.green, Colors.blue.blue, 0.15),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            'YOUR POST',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.blue,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      posting.companyName,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    // Job Role
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Color.fromRGBO(Colors.blue.red, Colors.blue.green, Colors.blue.blue, 0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Icon(Icons.work, size: 20, color: Colors.blue),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            posting.jobRole,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    // Job Location
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Color.fromRGBO(Colors.red.red, Colors.red.green, Colors.red.blue, 0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Icon(Icons.location_on, size: 20, color: Colors.red),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          posting.jobLocation,
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    // Salary
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Color.fromRGBO(Colors.green.red, Colors.green.green, Colors.green.blue, 0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Icon(Icons.attach_money, size: 20, color: Colors.green),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          posting.salary,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    // Company Details
                                    if (posting.companyDetails.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: Colors.grey[50],
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: Colors.grey[200]!, width: 1),
                                        ),
                                        child: Text(
                                          posting.companyDetails,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: 14),
                                    // Action Buttons
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: () {
                                              Get.to(() => AddEditJobPostingScreen(
                                                    existingPosting: posting,
                                                  ));
                                            },
                                            icon: const Icon(Icons.edit, size: 18),
                                            label: const Text('Edit'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.blue,
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(vertical: 10),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: () {
                                              _deleteJobPosting(posting.id!);
                                            },
                                            icon: const Icon(Icons.delete, size: 18),
                                            label: const Text('Delete'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Color.fromRGBO(Colors.red.red, Colors.red.green, Colors.red.blue, 0.8),
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(vertical: 10),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }
}
