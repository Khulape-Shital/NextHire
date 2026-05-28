// bindings.dart
import 'package:autojobmail/controllers/email_composer_controller.dart';
import 'package:get/get.dart';
import 'package:autojobmail/controllers/job_posting_controller.dart';
import 'package:autojobmail/controllers/profile_controller.dart';
import '../controllers/login_controller.dart';

class LoginBinding implements Bindings {
  @override
  void dependencies() {
    Get.put(LoginController());
  }
}

class EmailComposerBinding implements Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => EmailComposerController());
  }
}

class JobPostingBinding implements Bindings {
  @override
  void dependencies() {
    Get.put(JobPostingController());
  }
}

class ProfileBinding implements Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ProfileController());
  }
}
