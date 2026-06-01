import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:driver/app/auth_screen/login_screen.dart';
import 'package:driver/app/dash_board_screen/dash_board_screen.dart';
import 'package:driver/app/on_boarding_screen.dart';
import 'package:driver/constant/constant.dart';
import 'package:driver/controllers/dash_board_controller.dart';
import 'package:driver/models/user_model.dart';
import 'package:driver/utils/fire_store_utils.dart';
import 'package:driver/utils/notification_service.dart';
import 'package:driver/utils/preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    Timer(const Duration(seconds: 3), redirectScreen);
  }

  Future<void> redirectScreen() async {
    try {
      final bool isNotificationClicked =
          Preferences.getBoolean(Preferences.isClickOnNotification);

      if (isNotificationClicked == true) {
        final controller = Get.put(DashBoardController());
        controller.drawerIndex.value = 9;
        Get.offAll(const DashBoardScreen());
        return;
      }

      final bool isOnBoardingFinished =
          Preferences.getBoolean(Preferences.isFinishOnBoardingKey);

      if (isOnBoardingFinished == false) {
        Get.offAll(const OnBoardingScreen());
        return;
      }

      final bool isLogin = await FireStoreUtils.isLogin()
          .timeout(const Duration(seconds: 10));

      if (isLogin != true) {
        await FirebaseAuth.instance.signOut();
        Get.offAll(const LoginScreen());
        return;
      }

      final String currentUid = FireStoreUtils.getCurrentUid();

      final userValue = await FireStoreUtils.getUserProfile(currentUid)
          .timeout(const Duration(seconds: 10));

      if (userValue == null) {
        await FirebaseAuth.instance.signOut();
        Get.offAll(const LoginScreen());
        return;
      }

      final UserModel userModel = userValue;

      if (userModel.role != Constant.userRoleDriver) {
        await FirebaseAuth.instance.signOut();
        Get.offAll(const LoginScreen());
        return;
      }

      if (userModel.active == true) {
        userModel.fcmToken = await NotificationService.getToken();
        await FireStoreUtils.updateUser(userModel)
            .timeout(const Duration(seconds: 10));
        Get.offAll(const DashBoardScreen());
      } else {
        await FirebaseAuth.instance.signOut();
        Get.offAll(const LoginScreen());
      }
    } catch (e, s) {
      debugPrint('Splash redirect error: $e');
      debugPrintStack(stackTrace: s);

      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}

      Get.offAll(const LoginScreen());
    }
  }
}