import 'package:driver/constant/collection_name.dart';
import 'package:driver/constant/constant.dart';
import 'package:driver/constant/send_notification.dart';
import 'package:driver/constant/show_toast_dialog.dart';
import 'package:driver/models/order_model.dart';
import 'package:driver/models/user_model.dart';
import 'package:driver/services/audio_player_service.dart';
import 'package:driver/utils/fire_store_utils.dart';
import 'package:get/get.dart';

class HomeScreenMultipleOrderController extends GetxController {
  Rx<UserModel> driverModel = Constant.userModel!.obs;
  RxBool isLoading = true.obs;
  RxInt selectedTabIndex = 0.obs;

  RxList<dynamic> newOrder = [].obs;
  RxList<dynamic> activeOrder = [].obs;

  @override
  void onInit() {
    // TODO: implement onInt
    getDriver();
    super.onInit();
  }

  Future<void> getDriver() async {
    print("👨‍✈️ HomeScreenMultipleOrderController.getDriver() called");
    
    FireStoreUtils.fireStore.collection(CollectionName.users).doc(FireStoreUtils.getCurrentUid()).snapshots().listen(
      (event) async {
        print("📡 Multiple order controller driver data received");
        if (event.exists) {
          driverModel.value = UserModel.fromJson(event.data()!);
          // Ensure driver id is always set (some databases don't store id inside document fields).
          driverModel.value.id ??= FireStoreUtils.getCurrentUid();
          Constant.userModel = driverModel.value;
          
          print("📋 Before clearing - newOrder: ${newOrder.length}, activeOrder: ${activeOrder.length}");
          newOrder.clear();
          activeOrder.clear();
          
          // 🚫 التحقق من وجود طلب نشط قبل إضافة طلبات جديدة
          if (driverModel.value.inProgressOrderID != null && driverModel.value.inProgressOrderID!.isNotEmpty) {
            print("🚫 Driver has ACTIVE order - blocking new orders");
            print("📋 Adding ${driverModel.value.inProgressOrderID!.length} inProgressOrderID items");
            for (var element in driverModel.value.inProgressOrderID!) {
              activeOrder.add(element);
              print("➕ Added to activeOrder: $element");
            }
            // 📫 لا تضيف طلبات جديدة عند وجود طلب نشط
            print("📫 NEW ORDERS BLOCKED - driver has ${driverModel.value.inProgressOrderID!.length} active order(s)");
          } else {
            print("✅ Driver has NO active orders - can receive new orders");
            
            if (driverModel.value.orderRequestData != null) {
              print("📋 Adding ${driverModel.value.orderRequestData!.length} orderRequestData items");
              for (var element in driverModel.value.orderRequestData!) {
                newOrder.add(element);
                print("➕ Added to newOrder: $element");
              }
            }
          }
          
          print("📊 Final counts - newOrder: ${newOrder.length}, activeOrder: ${activeOrder.length}");
          
          if (driverModel.value.vendorID?.isEmpty == true) {
            print("🔔 Checking for audio playback - vendorID is empty");
            
            // تشغيل الصوت فقط للطلبات الجديدة (إذا لم يكن هناك طلب نشط)
            if (newOrder.isEmpty == true) {
              print("🔇 No new orders - stopping sound");
              await AudioPlayerService.playSound(false);
            } else {
              print("🔊 Found ${newOrder.length} new orders - playing sound");
              await AudioPlayerService.playSound(true);
            }
          } else {
            print("🏪 vendorID is not empty - skipping audio");
          }
        } else {
          print("❌ Driver document does not exist in multiple order controller");
        }
      },
      onError: (error) {
        print("❌ Error in multiple order controller driver stream: $error");
      },
    );
    isLoading.value = false;
    print("🎯 Multiple order controller setup completed");
  }

  Future<void> acceptOrder(OrderModel currentOrder) async {
    await AudioPlayerService.playSound(false);
    ShowToastDialog.showLoader("Please wait".tr);
    driverModel.value.inProgressOrderID ?? [];
    driverModel.value.orderRequestData!.remove(currentOrder.id);
    driverModel.value.inProgressOrderID!.add(currentOrder.id);

    await FireStoreUtils.updateUser(driverModel.value);

    currentOrder.status = Constant.driverAccepted;
    currentOrder.driverID = driverModel.value.id;
    currentOrder.driver = driverModel.value;

    await FireStoreUtils.setOrder(currentOrder);
    ShowToastDialog.closeLoader();
    await SendNotification.sendFcmMessage(Constant.driverAcceptedNotification, currentOrder.author!.fcmToken.toString(), {});
    await SendNotification.sendFcmMessage(Constant.driverAcceptedNotification, currentOrder.vendor!.fcmToken.toString(), {});
  }

  rejectOrder(OrderModel currentOrder) async {
    try {
      await AudioPlayerService.playSound(false);
      ShowToastDialog.showLoader("Rejecting order...".tr);
      
      print("🔄 Rejecting order: ${currentOrder.id}");
      
      // إضافة السائق لقائمة الرفض
      currentOrder.rejectedByDrivers ??= [];
      final driverId = FireStoreUtils.getCurrentUid();
      if (!currentOrder.rejectedByDrivers!.contains(driverId)) {
        currentOrder.rejectedByDrivers!.add(driverId);
      }
      
      // تحديث حالة الطلب
      currentOrder.status = Constant.driverRejected;
      await FireStoreUtils.setOrder(currentOrder);
      print("✅ Order status updated to rejected");
      
      // إزالة الطلب من قائمة السائق
      driverModel.value.orderRequestData!.remove(currentOrder.id);
      await FireStoreUtils.updateUser(driverModel.value);
      print("✅ Order removed from driver's request list");
      
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Order rejected successfully");
      
      print("🎯 Order rejection completed successfully");
    } catch (e) {
      print("❌ Error rejecting order: $e");
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Failed to reject order. Please try again.");
    }
  }
}
