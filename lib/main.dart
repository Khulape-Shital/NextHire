import 'package:autojobmail/screens/home_screen.dart';
import 'package:autojobmail/screens/login_screen.dart';
import 'package:autojobmail/screens/resume_list_screen.dart';
import 'package:autojobmail/screens/settings_screen.dart';
import 'package:autojobmail/screens/splash_screen.dart';
import 'package:autojobmail/screens/add_edit_job_posting_screen.dart';
import 'package:autojobmail/screens/my_job_postings_screen.dart';
import 'package:autojobmail/screens/browse_job_postings_screen.dart';
import 'package:autojobmail/screens/hr_profile_screen.dart';
import 'package:autojobmail/screens/profile_screen.dart';
import 'package:autojobmail/screens/profile_setup_screen.dart';

import 'package:autojobmail/utils/bindings.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:app_links/app_links.dart';
import 'firebase_options.dart';
import 'screens/email_compose_screen.dart';
import 'utils/theme/theme_data.dart';

// Define route names as constants to avoid typos
class Routes {
  static const String login = '/login';
  static const String emailComposer = '/compose';
  static const String home = '/home';
  static const String splash = '/';
  static const String settings = '/smtp-settings';
  static const String aiScreen = '/ai-analyzer';
  static const String resumeBuilder = '/resume-builder';
  static const String myJobPostings = '/my-job-postings';
  static const String browseJobPostings = '/browse-job-postings';
  static const String addEditJobPosting = '/add-edit-job-posting';
  static const String hrProfile = '/hr-profile';
  static const String profile = '/profile';
  static const String profileSetup = '/profile-setup';
}

class AppPages {
  static final pages = [
    GetPage(
      name: Routes.login,
      page: () => LoginView(),
      binding: LoginBinding(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: Routes.emailComposer,
      page: () => EmailComposerScreen(),
      binding: EmailComposerBinding(),
    ),
    GetPage(name: Routes.home, page: () => HomeScreen()),
    GetPage(name: Routes.splash, page: () => SplashScreen()),
    GetPage(name: Routes.settings, page: () => SettingsScreen()),
    GetPage(name: Routes.resumeBuilder, page: () => const ResumeListScreen()),
    GetPage(
      name: Routes.myJobPostings, 
      page: () => const MyJobPostingsScreen(),
      binding: JobPostingBinding(),
    ),
    GetPage(
      name: Routes.browseJobPostings, 
      page: () => const BrowseJobPostingsScreen(),
      binding: JobPostingBinding(),
    ),
    GetPage(
      name: Routes.addEditJobPosting, 
      page: () => const AddEditJobPostingScreen(),
      binding: JobPostingBinding(),
    ),
    GetPage(
      name: Routes.hrProfile, 
      page: () => const HRProfileScreen(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: Routes.profile, 
      page: () => const ProfileScreen(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: Routes.profileSetup,
      page: () => const ProfileSetupScreen(),
      binding: ProfileBinding(),
    ),
  ];
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await dotenv.load(fileName: ".env");
  runApp(const EmailApp());
}

class EmailApp extends StatefulWidget {
  const EmailApp({super.key});

  @override
  State<EmailApp> createState() => _EmailAppState();
}

class _EmailAppState extends State<EmailApp> {
  late final AppLinks _appLinks;
  String? _initialEmail;

  @override
  void initState() {
    super.initState();
    _initializeDeepLinks();
  }

  Future<void> _initializeDeepLinks() async {
    try {
      _appLinks = AppLinks();
      final Uri? initialLink = await _appLinks.getInitialLink();
      if (initialLink != null && initialLink.scheme == 'mailto') {
        if (mounted) {
          setState(() {
            _initialEmail = initialLink.path;
          });
        }
      }

      _appLinks.uriLinkStream.listen((Uri? uri) {
        if (uri != null && uri.scheme == 'mailto') {
          if (mounted) {
            setState(() {
              _initialEmail = uri.path;
            });
            _navigateToEmailComposer(_initialEmail);
          }
        }
      });
    } catch (e) {
      debugPrint('Error initializing deep links: $e');
    }
  }

  void _navigateToEmailComposer(String? email) {
    Get.offAllNamed(Routes.emailComposer, arguments: {'initialEmail': email});
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'AutoMail',
      theme: buildPurpleTheme(),

      initialRoute: Routes.splash,
      // home: SplashScreen(),
      getPages: AppPages.pages,
      defaultTransition: Transition.fadeIn,
    );
  }
}
