


import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_navigation/get_navigation.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';

class RoleSelectionController extends GetxController {
  void selectRole(String role) {
    switch (role.toLowerCase()) {
      case 'doctor':
        Get.toNamed('/doctor-registration');
        break;
      case 'patient':
        Get.toNamed('/patient-registration');
        break;
      case 'nurse':
        Get.toNamed('/nurse-registration');
        break;
      default:
        Get.snackbar('Error', 'Invalid role selected');
    }
  }
}