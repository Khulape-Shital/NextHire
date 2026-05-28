import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import '../models/resume_model.dart';
import '../services/pdf_resume_service.dart';
import '../services/resume_service.dart';
import '../services/file_download_service.dart';
import '../utils/web_download_stub.dart' if (dart.library.html) '../utils/web_download.dart';

class ResumePreviewScreen extends StatefulWidget {
  final ResumeModel resume;
  
  const ResumePreviewScreen({Key? key, required this.resume}) : super(key: key);

  @override
  State<ResumePreviewScreen> createState() => _ResumePreviewScreenState();
}

class _ResumePreviewScreenState extends State<ResumePreviewScreen> {
  bool _isLoading = false;
  Uint8List? _pdfBytes;
  
  @override
  void initState() {
    super.initState();
    _generatePdf();
  }
  
  Future<void> _generatePdf() async {
    setState(() => _isLoading = true);
    try {
      _pdfBytes = await PdfResumeService.generateResumePdf(widget.resume);
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to generate PDF: $e',
        backgroundColor: Colors.red.shade100,
        icon: const Icon(Icons.error, color: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _downloadPdf() async {
    if (_pdfBytes == null) {
      await _generatePdf();
    }
    if (_pdfBytes == null) return;
    setState(() => _isLoading = true);
    try {
      final fileName = '${widget.resume.fullName.replaceAll(' ', '_')}_Resume.pdf';
      if (kIsWeb) {
        // Web download
        await downloadPdfWeb(_pdfBytes!, fileName);
        Get.snackbar(
          'Success',
          'Resume PDF downloaded successfully!',
          backgroundColor: Colors.green.shade100,
          icon: const Icon(Icons.check_circle, color: Colors.green),
        );
      } else {
        // Mobile/Desktop download using FileDownloadService
        // Always request permission before download
        final hasPermission = await FileDownloadService.requestStoragePermission();
        String filePath = '';
        try {
          filePath = await FileDownloadService.downloadFile(_pdfBytes!, fileName);
          Get.snackbar(
            'Success',
            hasPermission
                ? 'Resume saved to Downloads folder!\n$filePath'
                : 'Resume saved to app folder (permission denied).\n$filePath',
            backgroundColor: Colors.green.shade100,
            icon: const Icon(Icons.check_circle, color: Colors.green),
            duration: const Duration(seconds: 6),
            mainButton: TextButton(
              onPressed: () async {
                // Try to open the PDF file
                await _openPdfFile(filePath);
              },
              child: const Text('Open'),
            ),
          );
          debugPrint('PDF downloaded to: $filePath');
        } on Exception catch (e) {
          Get.snackbar(
            'Download Failed',
            'Error: ${e.toString()}',
            backgroundColor: Colors.orange.shade100,
            icon: const Icon(Icons.warning, color: Colors.orange),
            duration: const Duration(seconds: 5),
          );
        }
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to download PDF: $e',
        backgroundColor: Colors.red.shade100,
        icon: const Icon(Icons.error, color: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openPdfFile(String filePath) async {
    // Use open_filex or similar package to open the PDF file
    try {
      // ignore: unused_import
      import 'package:open_filex/open_filex.dart' as open_filex;
      await open_filex.OpenFilex.open(filePath);
    } catch (e) {
      Get.snackbar('Error', 'Could not open PDF: $e');
    }
  }
  
  Future<void> _saveAndDownload() async {
    setState(() => _isLoading = true);
    try {
      // Save resume data
      await ResumeService.saveResumeLocally(widget.resume);
      // Download PDF
      await _downloadPdf();
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to save: $e',
        backgroundColor: Colors.red.shade100,
        icon: const Icon(Icons.error, color: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Resume Preview'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _isLoading ? null : _downloadPdf,
            tooltip: 'Download PDF',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Generating PDF...'),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Preview Card
                  _buildPreviewCard(),
                  const SizedBox(height: 24),
                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _downloadPdf,
                          icon: const Icon(Icons.download),
                          label: const Text('Download PDF'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            backgroundColor: Theme.of(context).primaryColor,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _saveAndDownload,
                          icon: const Icon(Icons.save),
                          label: const Text('Save & Download'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit Resume'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
  
  Widget _buildPreviewCard() {
    final resume = widget.resume;
    
    return Card(
      elevation: 4,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Center(
              child: Text(
                resume.fullName.toUpperCase(),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 8),
            
            // Contact Info
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                children: [
                  if (resume.email.isNotEmpty)
                    _buildContactItem(Icons.email, resume.email),
                  if (resume.phone.isNotEmpty)
                    _buildContactItem(Icons.phone, resume.phone),
                  if (resume.address.isNotEmpty)
                    _buildContactItem(Icons.location_on, resume.address),
                ],
              ),
            ),
            
            const Divider(height: 32),
            
            // Summary
            if (resume.summary.isNotEmpty) ...[
              _buildSectionTitle('Professional Summary'),
              Text(resume.summary, style: const TextStyle(height: 1.5)),
              const SizedBox(height: 16),
            ],
            
            // Experience
            if (resume.experience.isNotEmpty) ...[
              _buildSectionTitle('Experience'),
              ...resume.experience.map((exp) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          exp.jobTitle,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${exp.startDate} - ${exp.isCurrentJob ? 'Present' : exp.endDate}',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      ],
                    ),
                    Text(
                      '${exp.company}${exp.location.isNotEmpty ? ', ${exp.location}' : ''}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    if (exp.responsibilities.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      ...exp.responsibilities.map((r) => Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Text('• $r', style: const TextStyle(fontSize: 13)),
                      )),
                    ],
                  ],
                ),
              )),
              const SizedBox(height: 8),
            ],
            
            // Education
            if (resume.education.isNotEmpty) ...[
              _buildSectionTitle('Education'),
              ...resume.education.map((edu) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          edu.degree,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${edu.startDate} - ${edu.endDate}',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      ],
                    ),
                    Text(
                      '${edu.institution}${edu.fieldOfStudy.isNotEmpty ? ' - ${edu.fieldOfStudy}' : ''}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    if (edu.grade != null && edu.grade!.isNotEmpty)
                      Text('Grade: ${edu.grade}', style: const TextStyle(fontSize: 12)),
                  ],
                ),
              )),
              const SizedBox(height: 8),
            ],
            
            // Skills
            if (resume.skills.isNotEmpty) ...[
              _buildSectionTitle('Skills'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: resume.skills.map((skill) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: (() { final c = Theme.of(context).primaryColor; return Color.fromRGBO(c.red, c.green, c.blue, 0.1); })(),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(skill, style: const TextStyle(fontSize: 12)),
                )).toList(),
              ),
              const SizedBox(height: 16),
            ],
            
            // Projects
            if (resume.projects.isNotEmpty) ...[
              _buildSectionTitle('Projects'),
              ...resume.projects.map((project) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(project.description, style: const TextStyle(fontSize: 13)),
                    if (project.technologies.isNotEmpty)
                      Text(
                        'Tech: ${project.technologies.join(', ')}',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                      ),
                  ],
                ),
              )),
              const SizedBox(height: 8),
            ],
            
            // Certifications
            if (resume.certifications.isNotEmpty) ...[
              _buildSectionTitle('Certifications'),
              ...resume.certifications.map((cert) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(Icons.verified, size: 16, color: Colors.green.shade700),
                    const SizedBox(width: 8),
                    Text(cert),
                  ],
                ),
              )),
              const SizedBox(height: 8),
            ],
            
            // Languages
            if (resume.languages.isNotEmpty) ...[
              _buildSectionTitle('Languages'),
              Wrap(
                spacing: 16,
                children: resume.languages.map((lang) => Text(lang)).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).primaryColor,
          letterSpacing: 1,
        ),
      ),
    );
  }
  
  Widget _buildContactItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
      ],
    );
  }
}
