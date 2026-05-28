import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../services/email_service.dart';
import '../services/template_service.dart';
import '../models/email_template.dart';
import '../screens/payment.dart';

class EmailComposerController extends GetxController {
  final toController = TextEditingController();
  final subjectController = TextEditingController();
  final bodyController = TextEditingController();
  final templateNameController = TextEditingController();
  final categoryController = TextEditingController();
  final tagsController = TextEditingController();
  var count = 0;

  final int maxDailyEmails = 3;
  var attachments = <PlatformFile>[].obs;
  Rx<EmailTemplate?> selectedTemplate = Rx<EmailTemplate?>(null);
  late final TemplateService templateService;
  RxList<EmailTemplate> mySavedTemplatesList = <EmailTemplate>[].obs;
  final EmailService _emailService;

  EmailComposerController({EmailService? emailService}) : _emailService = emailService ?? EmailService();

  @override
  void onInit() {
    super.onInit();

    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (e) {
      user = null;
      debugPrint('Firebase not initialized when checking email limit: $e');
    }
    if (user == null) {
      Get.offAllNamed('/login'); // 🔒 Ensure user is authenticated
      return;
    }

    templateService = TemplateService(userId: user.uid); // ✅ Use UID instead of email
    initInitials();

    final initialEmail = Get.arguments?['initialEmail'] as String?;
    if (initialEmail != null) {
      toController.text = initialEmail;
    }
  }

  Future<void> initInitials() async {
    await fetchTemplates();
    final initialTemplate = Get.arguments?['initialTemplate'] as Map<String, dynamic>?;
    if (initialTemplate != null) {
      final initTemp = EmailTemplate.fromJson(initialTemplate);
      subjectController.text = initTemp.subject;
      bodyController.text = initTemp.body;
      attachments.value = initTemp.attachmentPaths
          .map((val) => PlatformFile(name: val.split('/').last, size: 0, path: val))
          .toList();
    }
  }

  Future<void> pickFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result != null) {
      attachments.addAll(result.files);
    }
  }

  void removeAttachment(PlatformFile file) {
    attachments.remove(file);
  }

  Future<void> saveAsTemplate() async {
    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (e) {
      user = null;
      debugPrint('Firebase not initialized when unlocking limit: $e');
    }
    if (user == null) {
      Get.snackbar('Not Logged In', 'Please login to save templates.',
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    final attachmentPaths = attachments
        .map((file) => file.path!)
        .where((path) => path.isNotEmpty)
        .toList();

    final template = EmailTemplate(
      id: const Uuid().v4(),
      name: templateNameController.text,
      subject: subjectController.text,
      body: bodyController.text,
      attachmentPaths: attachmentPaths,
      tags: tagsController.text.split(',').map((e) => e.trim()).toList(),
      category: categoryController.text,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await templateService.saveTemplate(template);
    Get.back();
    Get.snackbar('Success', 'Template saved successfully',
        backgroundColor: Colors.green, colorText: Colors.white);
  }

  // Uses a 12-hour rolling window. Prefer server-side (Firestore) storage,
  // fallback to SharedPreferences when Firestore is not available.
  Future<bool> canSendEmailToday() async {
    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (e) {
      user = null;
      debugPrint('Firebase not initialized when checking email limit: $e');
    }
    final now = DateTime.now();

    try {
      if (user != null) {
        final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
        final doc = await docRef.get();

        final data = doc.data() ?? {};
        // Unlimited email check
        final bool unlimited = data['email_unlimited'] == true;
        if (unlimited) return true;
        final Timestamp? unlockedTs = data['email_unlocked_until'];
        if (unlockedTs != null) {
          final unlockedUntil = unlockedTs.toDate();
          if (now.isBefore(unlockedUntil)) return true;
        }

        final Timestamp? windowStartTs = data['email_window_start'];
        int count = (data['email_send_count'] as int?) ?? 0;

        if (windowStartTs == null || now.difference(windowStartTs.toDate()).inHours >= 12) {
          // reset window
          await docRef.set({
            'email_window_start': Timestamp.fromDate(now),
            'email_send_count': 1,
          }, SetOptions(merge: true));
          return true;
        }

        if (count >= maxDailyEmails) return false;

        // increment
        await docRef.set({'email_send_count': count + 1}, SetOptions(merge: true));
        return true;
      }
    } catch (e) {
      // Firestore may not be available; fall back to local prefs below.
      debugPrint('Firestore email limit check failed: $e');
    }

    // Fallback: SharedPreferences (local, per-device)
    final prefs = await SharedPreferences.getInstance();
    // Unlimited email check (local)
    final unlimitedLocal = prefs.getBool('email_unlimited') ?? false;
    if (unlimitedLocal) return true;

    final windowStartStr = prefs.getString('email_window_start') ?? '';
    final unlockedUntilStr = prefs.getString('email_unlocked_until') ?? '';

    if (unlockedUntilStr.isNotEmpty) {
      final unlockedUntil = DateTime.parse(unlockedUntilStr);
      if (now.isBefore(unlockedUntil)) return true;
    }

    if (windowStartStr.isEmpty) {
      await prefs.setString('email_window_start', now.toIso8601String());
      await prefs.setInt('email_send_count', 1);
      return true;
    }

    final windowStart = DateTime.parse(windowStartStr);
    int count = prefs.getInt('email_send_count') ?? 0;

    if (now.difference(windowStart).inHours >= 12) {
      await prefs.setString('email_window_start', now.toIso8601String());
      await prefs.setInt('email_send_count', 1);
      return true;
    }

    if (count >= maxDailyEmails) return false;

    await prefs.setInt('email_send_count', count + 1);
    return true;
  }

  Future<void> _unlockEmailLimitFor12Hours() async {
    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (e) {
      user = null;
      debugPrint('Firebase not initialized when unlocking limit: $e');
    }
    final now = DateTime.now();
    final until = now.add(Duration(hours: 12));

    try {
      if (user != null) {
        final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
        await docRef.set({'email_unlocked_until': Timestamp.fromDate(until)}, SetOptions(merge: true));
        return;
      }
    } catch (e) {
      debugPrint('Firestore unlock failed: $e');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('email_unlocked_until', until.toIso8601String());
  }

  Future<void> unlockEmailUnlimited() async {
    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (e) {
      user = null;
      debugPrint('Firebase not initialized when unlocking unlimited: $e');
    }
    try {
      if (user != null) {
        final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
        await docRef.set({'email_unlimited': true}, SetOptions(merge: true));
        return;
      }
    } catch (e) {
      debugPrint('Firestore unlock unlimited failed: $e');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('email_unlimited', true);
  }

  Future<void> sendEmail() async {
    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (e) {
      user = null;
      debugPrint('Firebase not initialized when sending email: $e');
    }
    if (user == null) {
      Get.snackbar('Not Logged In', 'Please login to send emails.',
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    final canSend = await canSendEmailToday();

    if (!canSend) {
      final result = await Get.to(() => RazorpayPaymentPage());
      if (result == true) {
        // If user pays for unlimited, unlock permanently
        await unlockEmailUnlimited();
        // If you want to support both 12-hour and unlimited, add logic here
        // await _unlockEmailLimitFor12Hours();
        // proceed to send (don't recurse to avoid double increments)
      } else {
        Get.snackbar('Limit Reached',
            'Payment was not completed; email limit remains in effect.',
            backgroundColor: Colors.red, colorText: Colors.white);
        return;
      }
    }

    try {
      final recipients = toController.text.split(',').map((e) => e.trim()).toList();

      await _emailService.sendEmail(
        to: recipients.join(','),
        subject: subjectController.text,
        body: bodyController.text,
        attachments: attachments,
      );

      Get.snackbar('Success', 'Email sent successfully',
          backgroundColor: Colors.green, colorText: Colors.white);
    } catch (e) {
      Get.snackbar('Error', 'Failed to send email: $e',
          backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  Future<void> fetchTemplates() async {
    mySavedTemplatesList.value = await templateService.getAllTemplates();
  }
}
