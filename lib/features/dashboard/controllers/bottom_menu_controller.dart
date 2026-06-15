import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:pulse_hear/features/dashboard/screens/dashboard_screen.dart';
import 'package:pulse_hear/util/images.dart';

import 'package:pulse_hear/common_widgets/confirmation_dialog_widget.dart';

class BottomMenuController extends GetxController implements GetxService {
  int _currentTab = 0;
  int get currentTab => _currentTab;

  void resetNavBar() {
    _currentTab = 0;
  }

  void setTabIndex(int index) {
    _currentTab = index;
    update();
  }

  void navigateToDashboard() {
    _currentTab = 0;
    Get.offAll(() => const DashboardScreen());
  }

  void exitApp() {
    Get.dialog(
        ConfirmationDialogWidget(
          icon: Images.logo,
          description: 'do_you_want_to_exit_the_app'.tr,
          onYesPressed: () => SystemNavigator.pop(),
        ),
        barrierDismissible: false);
  }
}
