import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:autojobmail/controllers/job_posting_controller.dart';
import 'package:autojobmail/controllers/email_composer_controller.dart';
import 'dart:convert';
import 'package:autojobmail/screens/email_compose_screen.dart';

class BrowseJobPostingsScreen extends StatefulWidget {
  const BrowseJobPostingsScreen({Key? key}) : super(key: key);

  @override
  State<BrowseJobPostingsScreen> createState() => _BrowseJobPostingsScreenState();
}

class _BrowseJobPostingsScreenState extends State<BrowseJobPostingsScreen> {
  late JobPostingController controller;
  late TextEditingController searchController;
  String selectedFilterType = 'all'; // all, role, location, company

  @override
  void initState() {
    super.initState();
    controller = Get.find<JobPostingController>();
    searchController = TextEditingController();
    controller.loadAllJobPostings();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _performSearch(String query) {
    if (query.isEmpty) {
      controller.loadAllJobPostings();
      return;
    }

    switch (selectedFilterType) {
      case 'role':
        controller.searchByJobRole(query);
        break;
      case 'location':
        controller.searchByLocation(query);
        break;
      case 'company':
        controller.searchByCompanyName(query);
        break;
      default:
        controller.localSearch(query);
    }
  }

  // Open email composer with recipient email pre-filled
  void _sendEmail(String recruiterEmail) {
    // Initialize EmailComposerController if not already initialized
    if (!Get.isRegistered<EmailComposerController>()) {
      Get.put(EmailComposerController());
    }
    
    Get.to(
      () => EmailComposerScreen(recipientEmail: recruiterEmail),
    );
  }

  // Show recruiter information dialog
  void _showRecruiterInfo(String recruiterEmail) {
    Get.dialog(
      AlertDialog(
        title: const Text('Recruiter Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Email:'),
            const SizedBox(height: 8),
            SelectableText(
              recruiterEmail,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.blue,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
            },
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Get.back();
              _sendEmail(recruiterEmail);
            },
            icon: const Icon(Icons.email, size: 18),
            label: const Text('Send Email'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Browse Job Postings'),
        elevation: 0,
      ),
      body: Obx(
        () => Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: searchController,
                    onChanged: _performSearch,
                    decoration: InputDecoration(
                      hintText: 'Search job postings...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                searchController.clear();
                                controller.loadAllJobPostings();
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('All'),
                          selected: selectedFilterType == 'all',
                          onSelected: (selected) {
                            setState(() {
                              selectedFilterType = 'all';
                              _performSearch(searchController.text);
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          label: const Text('Job Role'),
                          selected: selectedFilterType == 'role',
                          onSelected: (selected) {
                            setState(() {
                              selectedFilterType = 'role';
                              _performSearch(searchController.text);
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          label: const Text('Location'),
                          selected: selectedFilterType == 'location',
                          onSelected: (selected) {
                            setState(() {
                              selectedFilterType = 'location';
                              _performSearch(searchController.text);
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          label: const Text('Company'),
                          selected: selectedFilterType == 'company',
                          onSelected: (selected) {
                            setState(() {
                              selectedFilterType = 'company';
                              _performSearch(searchController.text);
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Job Postings List
            Expanded(
              child: controller.isLoading.value
                  ? const Center(child: CircularProgressIndicator())
                  : controller.allJobPostings.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.work_outline, size: 80, color: Colors.grey),
                              const SizedBox(height: 16),
                              Text(
                                searchController.text.isEmpty
                                    ? 'No job postings available'
                                    : 'No matching job postings found',
                                style: const TextStyle(fontSize: 18, color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => controller.loadAllJobPostings(),
                          child: ListView.builder(
                            padding: const EdgeInsets.all(8),
                            itemCount: controller.allJobPostings.length,
                            itemBuilder: (context, index) {
                              final posting = controller.allJobPostings[index];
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
                                        height: 180,
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          borderRadius: const BorderRadius.only(
                                            topLeft: Radius.circular(4),
                                            topRight: Radius.circular(4),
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
                                          alignment: Alignment.bottomLeft,
                                          padding: const EdgeInsets.all(12),
                                          child: Text(
                                            posting.companyName,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              shadows: [
                                                Shadow(
                                                  blurRadius: 3,
                                                  color: Colors.black54,
                                                  offset: Offset(1, 1),
                                                )
                                              ],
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
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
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
                                              Expanded(
                                                child: Text(
                                                  posting.jobLocation,
                                                  style: const TextStyle(fontSize: 14),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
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
                                          if (posting.jobCriteria.isNotEmpty)
                                            const SizedBox(height: 10),
                                          if (posting.jobCriteria.isNotEmpty)
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: Colors.blue[50],
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(color: Colors.blue[200]!, width: 1),
                                              ),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  const Text(
                                                    'Requirements',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.bold,
                                                      color: Colors.blue,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    posting.jobCriteria,
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(fontSize: 12, height: 1.4),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          const SizedBox(height: 14),
                                          // Action Buttons
                                          Row(
                                            children: [
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  onPressed: () => _sendEmail(posting.recruiterEmail),
                                                  icon: const Icon(Icons.email, size: 18),
                                                  label: const Text('Send Email'),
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
                                              Container(
                                                decoration: BoxDecoration(
                                                  border: Border.all(color: Colors.grey[300]!),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Material(
                                                  color: Colors.transparent,
                                                  child: InkWell(
                                                    onTap: () => _showRecruiterInfo(posting.recruiterEmail),
                                                    borderRadius: BorderRadius.circular(8),
                                                    child: Padding(
                                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.info_outline, size: 18, color: Colors.grey[700]),
                                                          const SizedBox(width: 4),
                                                          Text(
                                                            'Info',
                                                            style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.w500),
                                                          ),
                                                        ],
                                                      ),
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
          ],
        ),
      ),
    );
  }
}
