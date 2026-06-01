import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:driver/app/auth_screen/signup_screen.dart';
import 'package:driver/app/dash_board_screen/dash_board_screen.dart';
import 'package:driver/constant/constant.dart';
import 'package:driver/constant/show_toast_dialog.dart';
import 'package:driver/models/user_model.dart';
import 'package:driver/utils/fire_store_utils.dart';
import 'package:driver/utils/notification_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class LoginController extends GetxController {
  Rx<TextEditingController> emailEditingController = TextEditingController().obs;
  Rx<TextEditingController> passwordEditingController = TextEditingController().obs;

  RxBool passwordVisible = true.obs;
  RxBool termsAccepted = false.obs;

  @override
  void onInit() {
    // TODO: implement onInit
    super.onInit();
  }

  loginWithEmailAndPassword() async {
    ShowToastDialog.showLoader("Please wait.".tr);
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailEditingController.value.text.trim(),
        password: passwordEditingController.value.text.trim(),
      );
      UserModel? userModel = await FireStoreUtils.getUserProfile(credential.user!.uid);
      if (userModel?.role == Constant.userRoleDriver) {
        if (userModel?.active == true) {
          userModel?.fcmToken = await NotificationService.getToken();
          await FireStoreUtils.updateUser(userModel!);
          Get.offAll(const DashBoardScreen());
        } else {
          await FirebaseAuth.instance.signOut();
          ShowToastDialog.showToast("This user is disable please contact to administrator".tr);
        }
      } else {
        await FirebaseAuth.instance.signOut();
        ShowToastDialog.showToast("This user is not created in driver application.".tr);
      }
    } on FirebaseAuthException catch (e) {
      ShowToastDialog.closeLoader();
      print(e.code);
      if (e.code == 'user-not-found') {
        ShowToastDialog.showToast("No user found for that email.".tr);
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        ShowToastDialog.showToast("Wrong password provided for that user.".tr);
      } else if (e.code == 'invalid-email') {
        ShowToastDialog.showToast("Invalid Email.".tr);
      }
      return;
    }
    ShowToastDialog.closeLoader();
  }

  Future<void> loginWithGoogle() async {
    print("🔥 === GOOGLE LOGIN START ===");
    ShowToastDialog.showLoader("please wait...".tr);
    print("⏳ === LOADING DIALOG SHOWN ===");

    try {
      print("🚀 === CALLING signInWithGoogle() ===");
      final value = await signInWithGoogle();
      print("📥 === signInWithGoogle() RETURNED: ${value != null ? 'SUCCESS' : 'NULL'} ===");

      ShowToastDialog.closeLoader();
      print("✅ === LOADING DIALOG CLOSED ===");

      if (value != null) {
        print("🎉 === GOOGLE SIGN-IN SUCCESSFUL ===");
        print("👤 User UID: ${value.user!.uid}");
        print("📧 User Email: ${value.user!.email}");
        print("📱 User Display Name: ${value.user!.displayName}");

        print("🔍 === CHECKING USER IN FIRESTORE ===");
        await FireStoreUtils.userExistOrNot(value.user!.uid).then((userExit) async {
          print("📊 === USER EXISTS CHECK: $userExit ===");
          if (userExit == true) {
            print("👋 === WELCOME BACK - EXISTING USER ===");
            ShowToastDialog.showToast("Welcome back!".tr);
            print("📂 === LOADING USER DATA ===");
            UserModel? userModel = await FireStoreUtils.getUserProfile(value.user!.uid);
            print("📋 === USER DATA LOADED: ${userModel != null ? 'SUCCESS' : 'FAILED'} ===");

            if (userModel != null) {
              print("👤 User Role: ${userModel.role}");
              print("✅ User Active: ${userModel.active}");
              print("🎯 Expected Role: ${Constant.userRoleDriver}");

              if (userModel.role == Constant.userRoleDriver) {
                print("✅ === USER ROLE OK: DRIVER ===");
                if (userModel.active == true) {
                  print("🟢 === USER ACTIVE: PROCEEDING TO LOGIN ===");
                  print("🔔 === GETTING FCM TOKEN ===");
                  userModel.fcmToken = await NotificationService.getToken();
                  print("💾 === UPDATING USER IN FIRESTORE ===");
                  await FireStoreUtils.updateUser(userModel);
                  print("🏠 === NAVIGATING TO DASHBOARD ===");
                  Get.offAll(const DashBoardScreen());
                } else {
                  print("🔴 === USER NOT ACTIVE: SIGNING OUT ===");
                  await FirebaseAuth.instance.signOut();
                  ShowToastDialog.showToast("This user is disabled please contact to administrator".tr);
                }
              } else if (userModel.role == Constant.userRoleCustomer) {
                print("🔄 === UPGRADING CUSTOMER TO DRIVER ===");
                userModel.role = Constant.userRoleDriver;
                userModel.active = true;
                userModel.fcmToken = await NotificationService.getToken();
                await FireStoreUtils.updateUser(userModel);
                ShowToastDialog.showToast("Account upgraded to driver successfully!".tr);
                Get.offAll(const DashBoardScreen());
              } else {
                print("❌ === USER ROLE MISMATCH ===");
                print("🔴 Actual Role: ${userModel.role}");
                print("🎯 Expected Role: ${Constant.userRoleDriver}");
                await FirebaseAuth.instance.signOut();
                ShowToastDialog.showToast("This account is not registered as a driver.".tr);
              }
            } else {
              print("❌ === USER DATA IS NULL ===");
              await FirebaseAuth.instance.signOut();
              ShowToastDialog.showToast("User data not found".tr);
            }
          } else {
            print("🆕 === NEW USER DETECTED - GOING TO SIGNUP ===");
            UserModel userModel = UserModel();
            print("📝 === CREATING USER MODEL ===");
            userModel.id = value.user!.uid;
            userModel.email = value.user!.email;
            userModel.firstName = value.user!.displayName?.split(' ').first;
            userModel.lastName = value.user!.displayName?.split(' ').last;
            userModel.provider = 'google';
            userModel.role = Constant.userRoleDriver;
            userModel.active = true;
            print("👤 === USER MODEL CREATED ===");
            print("📱 === FIRST NAME: ${userModel.firstName} ===");
            print("👨 === LAST NAME: ${userModel.lastName} ===");

            print("🚀 === NAVIGATING TO SIGNUP SCREEN ===");
            Get.off(const SignupScreen(), arguments: {
              "userModel": userModel,
              "type": "google",
            });
          }
        });
      } else {
        print("❌ === GOOGLE SIGN-IN FAILED - VALUE IS NULL ===");
      }
    } catch (e) {
      print("💥 === EXCEPTION IN loginWithGoogle(): $e ===");
      ShowToastDialog.closeLoader();
    }
  }

  Future<void> loginWithApple() async {
    ShowToastDialog.showLoader("please wait...".tr);
    await signInWithApple().then((value) async {
      ShowToastDialog.closeLoader();
      if (value != null) {
        Map<String, dynamic> map = value;
        AuthorizationCredentialAppleID appleCredential = map['appleCredential'];
        UserCredential userCredential = map['userCredential'];
        if (userCredential.additionalUserInfo!.isNewUser) {
          UserModel userModel = UserModel();
          userModel.id = userCredential.user!.uid;
          userModel.email = appleCredential.email;
          userModel.firstName = appleCredential.givenName;
          userModel.lastName = appleCredential.familyName;
          userModel.provider = 'apple';

          ShowToastDialog.closeLoader();
          Get.off(const SignupScreen(), arguments: {
            "userModel": userModel,
            "type": "apple",
          });
        } else {
          await FireStoreUtils.userExistOrNot(userCredential.user!.uid).then((userExit) async {
            ShowToastDialog.closeLoader();
            if (userExit == true) {
              UserModel? userModel = await FireStoreUtils.getUserProfile(userCredential.user!.uid);
              if (userModel != null && userModel.role == Constant.userRoleDriver) {
                if (userModel.active == true) {
                  userModel.fcmToken = await NotificationService.getToken();
                  await FireStoreUtils.updateUser(userModel);
                  Get.offAll(const DashBoardScreen());
                } else {
                  await FirebaseAuth.instance.signOut();
                  ShowToastDialog.showToast("This user is disable please contact to administrator".tr);
                }
              } else {
                await FirebaseAuth.instance.signOut();
                // ShowToastDialog.showToast("This user is disable please contact to administrator".tr);
              }
            } else {
              UserModel userModel = UserModel();
              userModel.id = userCredential.user!.uid;
              userModel.email = appleCredential.email;
              userModel.firstName = appleCredential.givenName;
              userModel.lastName = appleCredential.familyName;
              userModel.provider = 'apple';

              Get.off(const SignupScreen(), arguments: {
                "userModel": userModel,
                "type": "apple",
              });
            }
          });
        }
      }
    });
  }

  bool _googleLoginInProgress = false;

  Future<UserCredential?> signInWithGoogle() async {
    if (_googleLoginInProgress) {
      print("⏳ === GOOGLE SIGN-IN ALREADY IN PROGRESS ===");
      return null;
    }

    _googleLoginInProgress = true;

    try {
      print("🔥 === GOOGLE SIGN-IN PROCESS STARTED ===");

      print("🔧 === INITIALIZING GOOGLE SIGN-IN ===");
      final GoogleSignIn googleSignIn = GoogleSignIn.instance;

      await googleSignIn.initialize(
        serverClientId: '277476915365-525ckufni2n0ktj5kecnljk867c5ju9i.apps.googleusercontent.com',
      );

      print("📱 === GOOGLE SIGN-IN INITIALIZED ===");
      print("🐛 === DEBUG: GoogleSignIn initialized successfully ===");
      print("🚀 === ATTEMPTING GOOGLE AUTHENTICATION ===");

      print("🔐 === CALLING googleSignIn.authenticate() ===");
      final GoogleSignInAccount? googleUser = await googleSignIn.authenticate(
        scopeHint: const ['email'],
      );
      print("📥 === authenticate() RETURNED: ${googleUser != null ? 'SUCCESS' : 'NULL'} ===");

      if (googleUser == null) {
        print("❌ === GOOGLE AUTHENTICATION FAILED OR CANCELLED ===");
        return null;
      }

      print("✅ === GOOGLE USER AUTHENTICATED ===");
      print("📧 Email: ${googleUser.email}");
      print("🆔 ID: ${googleUser.id}");
      print("👤 Display Name: ${googleUser.displayName}");
      print("🖼️ Photo URL: ${googleUser.photoUrl}");

      print("🔍 === CHECKING USER IN DATABASE ===");
      UserModel? userModel = await FireStoreUtils.getUserByEmail(googleUser.email);

      if (userModel != null) {
        print("👤 === USER FOUND IN DATABASE ===");
        print("🎭 Role: ${userModel.role}");
        print("🔗 Provider: ${userModel.provider}");

        if (userModel.role == Constant.userRoleDriver || userModel.role == Constant.userRoleCustomer) {
          if (userModel.provider != "google" && userModel.provider != "apple" && userModel.provider != null) {
            print("⚠️ === PROVIDER CONFLICT ===");
            print("🔴 Existing Provider: ${userModel.provider}");
            print("🔵 Attempted Provider: google");
            ShowToastDialog.closeLoader();
            ShowToastDialog.showToast(
              "The account already exists with different sign-in method. Please use your original method.".tr,
            );
            return null;
          }
          print("✅ === PROVIDER OK: CAN PROCEED ===");
        } else {
          print("❌ === INVALID USER ROLE ===");
          print("🔴 Actual Role: ${userModel.role}");
          print("🎯 Expected Role: ${Constant.userRoleDriver}");
          ShowToastDialog.closeLoader();
          ShowToastDialog.showToast("This account is not registered as a driver.".tr);
          return null;
        }
      } else {
        print("🆕 === NEW USER DETECTED ===");
      }

      print("🔑 === GETTING GOOGLE CREDENTIALS ===");
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      print("📋 === GOOGLE AUTH RECEIVED ===");

      if (googleAuth.idToken == null) {
        print("❌ === GOOGLE AUTH TOKENS ARE NULL ===");
        print("🔍 ID Token: ${googleAuth.idToken}");
        return null;
      }

      print("🔐 === CREATING FIREBASE CREDENTIAL ===");
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      print("✅ === FIREBASE CREDENTIAL CREATED ===");

      print("🔥 === SIGNING INTO FIREBASE ===");
      final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      print("🎉 === FIREBASE AUTHENTICATION SUCCESSFUL ===");
      print("👤 Firebase UID: ${userCredential.user?.uid}");
      print("📧 Firebase Email: ${userCredential.user?.email}");
      print("✅ Is Email Verified: ${userCredential.user?.emailVerified}");

      return userCredential;
    } on GoogleSignInException catch (e) {
      print("💥 === GOOGLE SIGN-IN EXCEPTION ===");
      print("❌ Error: $e");
      print("🔍 Error Code: ${e.code}");
      print("📝 Error Message: ${e.toString()}");

      if (e.code == GoogleSignInExceptionCode.canceled) {
        print("🚫 === GOOGLE SIGN-IN CANCELED BY USER ===");
      } else if (e.code == GoogleSignInExceptionCode.clientConfigurationError) {
        print("⚙️ === CLIENT CONFIGURATION ERROR ===");
        print("🔧 Check serverClientId and configuration");
      }
      return null;
    } catch (e) {
      print("💥 === GOOGLE SIGN-IN GENERAL ERROR ===");
      print("❌ Error: $e");
      print("🔍 Error Type: ${e.runtimeType}");
      print("🔍 === POSSIBLE REASONS:");
      print("   🔐 SHA certificate mismatch");
      print("   📱 Google Play Services issues");
      print("   🌐 Network problems");
      print("   ⚙️ Configuration errors");
      print("   🔧 Firebase setup issues");
      return null;
    } finally {
      _googleLoginInProgress = false;
      ShowToastDialog.closeLoader();
      print("🔄 === PROGRESS FLAG RESET ===");
    }
  }

  String sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<Map<String, dynamic>?> signInWithApple() async {
    try {
      final rawNonce = generateNonce();
      final nonce = sha256ofString(rawNonce);

      // Request credential for the currently signed in Apple account.
      AuthorizationCredentialAppleID appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
        // webAuthenticationOptions: WebAuthenticationOptions(clientId: clientID, redirectUri: Uri.parse(redirectURL)),
      );

      final email = appleCredential.email;

      UserModel? userModel = await FireStoreUtils.getUserByEmail(email!);

      if (userModel?.provider != "google" && userModel?.provider != "apple" && userModel?.provider != null) {
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("The account already exists for that email.".tr);
        return null;
      }

      if ((userModel?.provider == "google" || userModel?.provider == "apple") && userModel?.role != Constant.userRoleDriver) {
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("The account already exists for that email.".tr);
        return null;
      }

      // Create an `OAuthCredential` from the credential returned by Apple.
      final oauthCredential = OAuthProvider("apple.com").credential(
        idToken: appleCredential.identityToken,
        rawNonce: rawNonce,
        accessToken: appleCredential.authorizationCode,
      );

      // Sign in the user with Firebase. If the nonce we generated earlier does
      // not match the nonce in `appleCredential.identityToken`, sign in will fail.
      UserCredential userCredential = await FirebaseAuth.instance.signInWithCredential(oauthCredential);
      return {"appleCredential": appleCredential, "userCredential": userCredential};
    } catch (e) {
      debugPrint(e.toString());
    }
    return null;
  }
}
