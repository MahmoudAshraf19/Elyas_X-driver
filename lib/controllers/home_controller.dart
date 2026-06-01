import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:driver/constant/collection_name.dart';
import 'package:driver/constant/constant.dart';
import 'package:driver/constant/send_notification.dart';
import 'package:driver/constant/show_toast_dialog.dart';
import 'package:driver/models/user_model.dart';
import 'package:driver/services/audio_player_service.dart';
import 'package:driver/themes/app_them_data.dart';
import 'package:driver/utils/fire_store_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart' as flutterMap;
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' as location;

import '../models/order_model.dart';

class HomeController extends GetxController {
  RxBool isLoading = true.obs;
  flutterMap.MapController osmMapController = flutterMap.MapController();
  RxList<flutterMap.Marker> osmMarkers = <flutterMap.Marker>[].obs;

  RxInt homeTabIndex = 0.obs;

  @override
  void onInit() {
    getArgument();
    setIcons();
    getDriver();
    super.onInit();
  }

  @override
  void onClose() {
    _orderSub?.cancel();
    _driverSub?.cancel();
    super.onClose();
  }

  Rx<OrderModel> orderModel = OrderModel().obs;
  Rx<OrderModel> currentOrder = OrderModel().obs;
  Rx<UserModel> driverModel = UserModel().obs;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _orderSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _driverSub;

  void getArgument() {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      orderModel.value = argumentData['orderModel'];
    }
  }

  Future<void> acceptOrder() async {
    try {
      print("✅ acceptOrder() started");
      await AudioPlayerService.playSound(false);
      ShowToastDialog.showLoader("Please wait".tr);

      // تهيئة القوائم إذا كانت فارغة
      driverModel.value.inProgressOrderID ??= [];
      driverModel.value.orderRequestData ??= [];

      // إزالة من قائمة الطلبات المعلقة
      driverModel.value.orderRequestData!.remove(currentOrder.value.id);
      print("📝 Removed from orderRequestData: ${currentOrder.value.id}");

      // إضافة إلى قائمة الطلبات الجارية
      if (!driverModel.value.inProgressOrderID!
          .contains(currentOrder.value.id)) {
        driverModel.value.inProgressOrderID!.add(currentOrder.value.id);
        print("📝 Added to inProgressOrderID: ${currentOrder.value.id}");
      }

      await FireStoreUtils.updateUser(driverModel.value);
      print("✅ Driver data updated successfully");

      currentOrder.value.status = Constant.driverAccepted;
      currentOrder.value.driverID = driverModel.value.id;
      currentOrder.value.driver = driverModel.value;

      await FireStoreUtils.setOrder(currentOrder.value);
      print("✅ Order status updated to: ${currentOrder.value.status}");

      homeTabIndex.value = 1;

      ShowToastDialog.closeLoader();

      // إرسال الإخطارات
      if (currentOrder.value.author?.fcmToken != null) {
        await SendNotification.sendFcmMessage(
            Constant.driverAcceptedNotification,
            currentOrder.value.author!.fcmToken.toString(), {});
      }
      if (currentOrder.value.vendor?.fcmToken != null) {
        await SendNotification.sendFcmMessage(
            Constant.driverAcceptedNotification,
            currentOrder.value.vendor!.fcmToken.toString(), {});
      }
      print("✅ acceptOrder() completed successfully");
    } catch (e) {
      print("❌ Error in acceptOrder: $e");
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Failed to accept order. Please try again.");
    }
  }

  rejectOrder() async {
    try {
      await AudioPlayerService.playSound(false);
      ShowToastDialog.showLoader("Rejecting order...".tr);

      print("🔄 Rejecting order: ${currentOrder.value.id}");

      // تهيئة القوائم إذا كانت فارغة
      currentOrder.value.rejectedByDrivers ??= [];
      driverModel.value.orderRequestData ??= [];

      final driverId = FireStoreUtils.getCurrentUid();
      if (!currentOrder.value.rejectedByDrivers!.contains(driverId)) {
        currentOrder.value.rejectedByDrivers!.add(driverId);
        print("✅ Driver added to rejection list");
      }

      // تحديث حالة الطلب
      currentOrder.value.status = Constant.driverRejected;
      await FireStoreUtils.setOrder(currentOrder.value);
      print("✅ Order status updated to: ${currentOrder.value.status}");

      // إزالة الطلب من قائمة السائق
      if (driverModel.value.orderRequestData!.contains(currentOrder.value.id)) {
        driverModel.value.orderRequestData!.remove(currentOrder.value.id);
        await FireStoreUtils.updateUser(driverModel.value);
        print("✅ Order removed from driver's request list");
      }

      // مسح البيانات الحالية
      currentOrder.value = OrderModel();
      await clearMap();

      homeTabIndex.value = 0;

      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Order rejected successfully".tr);

      // إعادة تحميل الطلبات
      getCurrentOrder();

      // العودة للشاشة السابقة إذا كان متعدد الطلبات
      if (Constant.singleOrderReceive == false) {
        Get.back();
      }

      print("🎯 Order rejection completed successfully");
    } catch (e) {
      print("❌ Error rejecting order: $e");
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Failed to reject order. Please try again.".tr);
    }
  }

  clearMap() async {
    await AudioPlayerService.playSound(false);
    if (Constant.selectedMapType != 'osm') {
      markers.clear();
      polyLines.clear();
    } else {
      osmMarkers.clear();
      routePoints.clear();
      // osmMapController = flutterMap.MapController();
    }
    update();
  }

  Future<void> getCurrentOrder() async {
    print("🔍 getCurrentOrder() called");
    print("📋 singleOrderReceive: ${Constant.singleOrderReceive}");
    print("📋 currentOrder.id: ${currentOrder.value.id}");
    print("📋 orderRequestData: ${driverModel.value.orderRequestData}");
    print("📋 inProgressOrderID: ${driverModel.value.inProgressOrderID}");

    if (currentOrder.value.id != null &&
        !driverModel.value.orderRequestData!.contains(currentOrder.value.id) &&
        !driverModel.value.inProgressOrderID!.contains(currentOrder.value.id)) {
      print("🗑️ Clearing current order - not in driver lists");
      currentOrder.value = OrderModel();
      await clearMap();
      await AudioPlayerService.playSound(false);
      update();
    } else if (Constant.singleOrderReceive == true) {
      print("📱 Single order receive mode - ACTIVE");

      // 🚫 الأولوية للطلبات النشطة - منع تلقي طلبات جديدة
      if (driverModel.value.inProgressOrderID != null &&
          driverModel.value.inProgressOrderID!.isNotEmpty) {
        print("🚚 Driver has ACTIVE order - checking in-progress orders");
        print("📫 NEW ORDERS WILL BE BLOCKED until current order is completed");
        _orderSub?.cancel();
        _orderSub = FireStoreUtils.fireStore
            .collection(CollectionName.restaurantOrders)
            .where('status',
                whereNotIn: [Constant.orderCancelled, Constant.driverRejected])
            .where('id',
                isEqualTo:
                    driverModel.value.inProgressOrderID?.first.toString())
            .snapshots()
            .listen(
              (event) async {
                print(
                    "📦 In-progress order snapshot: ${event.docs.length} docs");
                if (event.docs.isNotEmpty) {
                  currentOrder.value =
                      OrderModel.fromJson(event.docs.first.data());
                  print(
                      "📦 Found in-progress order: ${currentOrder.value.id} with status: ${currentOrder.value.status}");
                  // If order is completed/cancelled, clear and return to New
                  if (currentOrder.value.status == Constant.orderCompleted ||
                      currentOrder.value.status == Constant.orderCancelled) {
                    final finishedId = currentOrder.value.id;
                    print(
                        "✅ Order finished ($finishedId) - clearing driver inProgress and returning to New tab");
                    // Remove from inProgress list
                    if (finishedId != null &&
                        driverModel.value.inProgressOrderID
                                ?.contains(finishedId) ==
                            true) {
                      driverModel.value.inProgressOrderID?.remove(finishedId);
                      await FireStoreUtils.updateUser(driverModel.value);
                    }
                    currentOrder.value = OrderModel();
                    await AudioPlayerService.playSound(false);
                    await clearMap();
                    homeTabIndex.value = 0;
                    update();
                  } else {
                    homeTabIndex.value = 1;
                    changeData();
                    update();
                  }
                } else {
                  print(
                      "❌ No in-progress order found - order might be completed");
                  currentOrder.value = OrderModel();
                  await AudioPlayerService.playSound(false);
                  await clearMap();
                  homeTabIndex.value = 0;
                  update();
                }
              },
            );
      } else if (driverModel.value.orderRequestData != null &&
          driverModel.value.orderRequestData!.isNotEmpty) {
        print("🔔 Driver has NO active orders - checking for NEW orders");
        print(
            "📋 New orders count: ${driverModel.value.orderRequestData!.length}");
        print(
            "📋 First new order ID: ${driverModel.value.orderRequestData!.first}");
        _orderSub?.cancel();
        _orderSub = FireStoreUtils.fireStore
            .collection(CollectionName.restaurantOrders)
            .where('id',
                isEqualTo: driverModel.value.orderRequestData!.first.toString())
            .snapshots()
            .listen(
          (event) async {
            print("📦 New order snapshot: ${event.docs.length} docs");
            if (event.docs.isNotEmpty) {
              final orderData = event.docs.first.data();
              currentOrder.value = OrderModel.fromJson(orderData);
              print(
                  "📦 Found new order: ${currentOrder.value.id} with status: ${currentOrder.value.status}");

              // 🚫 Hard filter: if this driver already rejected this order, remove it from requests and do not show it.
              final currentDriverId = FireStoreUtils.getCurrentUid();
              final rejectedList = currentOrder.value.rejectedByDrivers ?? [];
              if (rejectedList.contains(currentDriverId)) {
                print(
                    "🚫 Order is in rejectedByDrivers for this driver ($currentDriverId). Removing from driver.orderRequestData.");
                driverModel.value.orderRequestData
                    ?.remove(currentOrder.value.id);
                await FireStoreUtils.updateUser(driverModel.value);
                currentOrder.value = OrderModel();
                await clearMap();
                homeTabIndex.value = 0;
                update();
                return;
              }

              // تحقق من أن الطلب لم يتم رفضه من قبل
              if (orderData['status'] != Constant.orderCancelled &&
                  orderData['status'] != Constant.driverRejected &&
                  driverModel.value.orderRequestData
                          ?.contains(currentOrder.value.id) ==
                      true) {
                print(
                    "✅ Order is VALID and in driver's request list - calling changeData()");
                homeTabIndex.value = 0;
                changeData();
                update();
              } else {
                print(
                    "❌ Order not valid or not in driver's request list - clearing");
                currentOrder.value = OrderModel();
                await clearMap();
                homeTabIndex.value = 0;
                update();
              }
            } else {
              print("❌ No new order found");
              currentOrder.value = OrderModel();
              await AudioPlayerService.playSound(false);
              await clearMap();
              homeTabIndex.value = 0;
              update();
            }
          },
        );
      } else {
        print("📭 No orders found for this driver");
        currentOrder.value = OrderModel();
        await clearMap();
        homeTabIndex.value = 0;
        update();
      }
    } else if (orderModel.value.id != null) {
      _orderSub?.cancel();
      _orderSub = FireStoreUtils.fireStore
          .collection(CollectionName.restaurantOrders)
          .where('status',
              whereNotIn: [Constant.orderCancelled, Constant.driverRejected])
          .where('id', isEqualTo: orderModel.value.id.toString())
          .snapshots()
          .listen(
            (event) async {
              if (event.docs.isNotEmpty) {
                currentOrder.value =
                    OrderModel.fromJson(event.docs.first.data());
                homeTabIndex.value =
                    currentOrder.value.status == Constant.driverPending ? 0 : 1;
                changeData();
                update();
              } else {
                currentOrder.value = OrderModel();
                await AudioPlayerService.playSound(false);
                await clearMap();
                homeTabIndex.value = 0;
                update();
              }
            },
          );
    } else {
      print("📭 No orders available for display");
      currentOrder.value = OrderModel();
      await clearMap();
      update();
    }
  }

  RxBool isChange = false.obs;

  Future<void> changeData() async {
    print("🔊 changeData() called");
    print("📦 currentOrder.id: ${currentOrder.value.id}");
    print("📦 currentOrder.status: ${currentOrder.value.status}");
    print("📦 driverPending status: ${Constant.driverPending}");

    if (Constant.mapType == "inappmap") {
      if (Constant.selectedMapType == "osm") {
        getOSMPolyline();
      } else {
        getDirections();
      }
    }

    // 🔍 منطق الصوت
    // ممنوع تشغيل الإنذار لو السائق عنده أوردر شغال (inProgressOrderID) حتى لو وصل pending بالغلط.
    final hasActiveOrder =
        (driverModel.value.inProgressOrderID ?? []).isNotEmpty;
    if (currentOrder.value.status == Constant.driverPending &&
        !hasActiveOrder) {
      print(
          "🔔 ORDER IS PENDING AND DRIVER HAS NO ACTIVE ORDER - PLAYING SOUND");
      await AudioPlayerService.playSound(true);
    } else {
      print(
          "🔇 STOPPING SOUND (either not pending or driver has active order)");
      await AudioPlayerService.playSound(false);
    }
  }

  void getDriver() {
    print("👨‍✈️ getDriver() called - setting up driver data listener");
    _driverSub?.cancel();
    _driverSub = FireStoreUtils.fireStore
        .collection(CollectionName.users)
        .doc(FireStoreUtils.getCurrentUid())
        .snapshots()
        .listen(
      (event) async {
        print("📡 Driver data received");
        if (event.exists) {
          driverModel.value = UserModel.fromJson(event.data()!);
          // Ensure driver id is always set (some databases don't store id inside document fields).
          driverModel.value.id ??= FireStoreUtils.getCurrentUid();
          print("✅ Driver data loaded: ${driverModel.value.id}");
          print(
              "📋 Driver orderRequestData: ${driverModel.value.orderRequestData}");
          print(
              "📋 Driver inProgressOrderID: ${driverModel.value.inProgressOrderID}");
          print("📋 Driver isActive: ${driverModel.value.isActive}");

          if (driverModel.value.id != null) {
            isLoading.value = false;
            update();
            changeData();
            getCurrentOrder();
            print("🎯 Driver setup completed - getCurrentOrder() called");
          } else {
            print("⚠️ Driver ID is null");
          }
        } else {
          print("❌ Driver document does not exist");
        }
      },
      onError: (error) {
        print("❌ Error in driver stream: $error");
      },
    );
  }

  GoogleMapController? mapController;

  Rx<PolylinePoints> polylinePoints =
      PolylinePoints(apiKey: Constant.mapAPIKey).obs;
  RxMap<PolylineId, Polyline> polyLines = <PolylineId, Polyline>{}.obs;
  RxMap<String, Marker> markers = <String, Marker>{}.obs;

  BitmapDescriptor? departureIcon;
  BitmapDescriptor? destinationIcon;
  BitmapDescriptor? taxiIcon;

  setIcons() async {
    if (Constant.selectedMapType == 'google') {
      final Uint8List departure = await Constant()
          .getBytesFromAsset('assets/images/location_black3x.png', 100);
      final Uint8List destination = await Constant()
          .getBytesFromAsset('assets/images/location_orange3x.png', 100);
      final Uint8List driver = await Constant()
          .getBytesFromAsset('assets/images/food_delivery.png', 120);

      departureIcon = BitmapDescriptor.fromBytes(departure);
      destinationIcon = BitmapDescriptor.fromBytes(destination);
      taxiIcon = BitmapDescriptor.fromBytes(driver);
    }
  }

  getDirections() async {
    if (currentOrder.value.id != null) {
      if (currentOrder.value.status != Constant.driverPending) {
        if (currentOrder.value.status == Constant.orderShipped ||
            currentOrder.value.status == Constant.driverAccepted) {
          final bool isCustomOrder = currentOrder.value.isCustomOrder == true ||
              currentOrder.value.vendorID == 'custom-order';
          final double pickupLat = isCustomOrder
              ? double.tryParse(
                      currentOrder.value.purchaseLocationLatitude ?? '') ??
                  0.0
              : (currentOrder.value.vendor?.latitude ?? 0.0);
          final double pickupLng = isCustomOrder
              ? double.tryParse(
                      currentOrder.value.purchaseLocationLongitude ?? '') ??
                  0.0
              : (currentOrder.value.vendor?.longitude ?? 0.0);

          List<LatLng> polylineCoordinates = [];

          PolylineResult result = await polylinePoints.value
              .getRouteBetweenCoordinates(
                  request: PolylineRequest(
                      origin: PointLatLng(
                          driverModel.value.location!.latitude ?? 0.0,
                          driverModel.value.location!.longitude ?? 0.0),
                      destination: PointLatLng(pickupLat, pickupLng),
                      mode: TravelMode.driving));
          if (result.points.isNotEmpty) {
            for (var point in result.points) {
              polylineCoordinates.add(LatLng(point.latitude, point.longitude));
            }
          }

          markers.remove("Departure");
          markers['Departure'] = Marker(
              markerId: const MarkerId('Departure'),
              infoWindow: const InfoWindow(title: "Departure"),
              position: LatLng(pickupLat, pickupLng),
              icon: departureIcon!);
          // ignore: invalid_use_of_protected_member
          if (markers.value.containsKey("Destination")) {
            markers.remove("Destination");
          }
          // markers['Destination'] = Marker(
          //     markerId: const MarkerId('Destination'),
          //     infoWindow: const InfoWindow(title: "Destination"),
          //     position: LatLng(currentOrder.value.address!.location!.latitude ?? 0.0, currentOrder.value.address!.location!.longitude ?? 0.0),
          //     icon: destinationIcon!);

          markers.remove("Driver");
          markers['Driver'] = Marker(
              markerId: const MarkerId('Driver'),
              infoWindow: const InfoWindow(title: "Driver"),
              position: LatLng(driverModel.value.location!.latitude ?? 0.0,
                  driverModel.value.location!.longitude ?? 0.0),
              icon: taxiIcon!,
              rotation: double.parse(driverModel.value.rotation.toString()));

          addPolyLine(polylineCoordinates);
        } else if (currentOrder.value.status == Constant.orderInTransit) {
          List<LatLng> polylineCoordinates = [];

          PolylineResult result = await polylinePoints.value
              .getRouteBetweenCoordinates(
                  request: PolylineRequest(
                      origin: PointLatLng(
                          driverModel.value.location!.latitude ?? 0.0,
                          driverModel.value.location!.longitude ?? 0.0),
                      destination: PointLatLng(
                          currentOrder.value.address!.location!.latitude ?? 0.0,
                          currentOrder.value.address!.location!.longitude ??
                              0.0),
                      mode: TravelMode.driving));

          if (result.points.isNotEmpty) {
            for (var point in result.points) {
              polylineCoordinates.add(LatLng(point.latitude, point.longitude));
            }
          }
          // ignore: invalid_use_of_protected_member
          if (markers.value.containsKey("Departure")) {
            markers.remove("Departure");
          }
          // markers['Departure'] = Marker(
          //     markerId: const MarkerId('Departure'),
          //     infoWindow: const InfoWindow(title: "Departure"),
          //     position: LatLng(currentOrder.value.vendor!.latitude ?? 0.0, currentOrder.value.vendor!.longitude ?? 0.0),
          //     icon: departureIcon!);

          markers.remove("Destination");
          markers['Destination'] = Marker(
              markerId: const MarkerId('Destination'),
              infoWindow: const InfoWindow(title: "Destination"),
              position: LatLng(
                  currentOrder.value.address!.location!.latitude ?? 0.0,
                  currentOrder.value.address!.location!.longitude ?? 0.0),
              icon: destinationIcon!);

          markers.remove("Driver");
          markers['Driver'] = Marker(
              markerId: const MarkerId('Driver'),
              infoWindow: const InfoWindow(title: "Driver"),
              position: LatLng(driverModel.value.location!.latitude ?? 0.0,
                  driverModel.value.location!.longitude ?? 0.0),
              icon: taxiIcon!,
              rotation: double.parse(driverModel.value.rotation.toString()));
          addPolyLine(polylineCoordinates);
        }
      } else {
        final bool isCustomOrder = currentOrder.value.isCustomOrder == true ||
            currentOrder.value.vendorID == 'custom-order';
        final double pickupLat = isCustomOrder
            ? double.tryParse(
                    currentOrder.value.purchaseLocationLatitude ?? '') ??
                0.0
            : (currentOrder.value.vendor?.latitude ?? 0.0);
        final double pickupLng = isCustomOrder
            ? double.tryParse(
                    currentOrder.value.purchaseLocationLongitude ?? '') ??
                0.0
            : (currentOrder.value.vendor?.longitude ?? 0.0);

        List<LatLng> polylineCoordinates = [];

        PolylineResult result = await polylinePoints.value
            .getRouteBetweenCoordinates(
                request: PolylineRequest(
                    origin: PointLatLng(
                        currentOrder.value.author!.location!.latitude ?? 0.0,
                        currentOrder.value.author!.location!.longitude ?? 0.0),
                    destination: PointLatLng(pickupLat, pickupLng),
                    mode: TravelMode.driving));

        if (result.points.isNotEmpty) {
          for (var point in result.points) {
            polylineCoordinates.add(LatLng(point.latitude, point.longitude));
          }
        }

        markers.remove("Departure");
        markers['Departure'] = Marker(
            markerId: const MarkerId('Departure'),
            infoWindow: const InfoWindow(title: "Departure"),
            position: LatLng(pickupLat, pickupLng),
            icon: departureIcon!);

        markers.remove("Destination");
        markers['Destination'] = Marker(
            markerId: const MarkerId('Destination'),
            infoWindow: const InfoWindow(title: "Destination"),
            position: LatLng(
                currentOrder.value.address!.location!.latitude ?? 0.0,
                currentOrder.value.address!.location!.longitude ?? 0.0),
            icon: destinationIcon!);

        markers.remove("Driver");
        markers['Driver'] = Marker(
            markerId: const MarkerId('Driver'),
            infoWindow: const InfoWindow(title: "Driver"),
            position: LatLng(driverModel.value.location!.latitude ?? 0.0,
                driverModel.value.location!.longitude ?? 0.0),
            icon: taxiIcon!,
            rotation: double.parse(driverModel.value.rotation.toString()));
        addPolyLine(polylineCoordinates);
      }
    }
  }

  void addPolyLine(List<LatLng> polylineCoordinates) {
    // mapOsmController.clearAllRoads();
    PolylineId id = const PolylineId("poly");
    Polyline polyline = Polyline(
      polylineId: id,
      color: AppThemeData.secondary300,
      points: polylineCoordinates,
      width: 8,
      geodesic: true,
    );
    polyLines[id] = polyline;
    update();
    updateCameraLocation(polylineCoordinates.first, mapController);
  }

  Future<void> updateCameraLocation(
    LatLng source,
    GoogleMapController? mapController,
  ) async {
    mapController!.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: source,
          zoom: currentOrder.value.id == null ||
                  currentOrder.value.status == Constant.driverPending
              ? 16
              : 20,
          bearing: double.parse(driverModel.value.rotation.toString()),
        ),
      ),
    );
  }

  void animateToSource() {
    osmMapController.move(
        location.LatLng(driverModel.value.location!.latitude ?? 0.0,
            driverModel.value.location!.longitude ?? 0.0),
        16);
  }

  Rx<location.LatLng> source =
      location.LatLng(21.1702, 72.8311).obs; // Start (e.g., Surat)
  Rx<location.LatLng> current =
      location.LatLng(21.1800, 72.8400).obs; // Moving marker
  Rx<location.LatLng> destination =
      location.LatLng(21.2000, 72.8600).obs; // Destination

  setOsmMapMarker() {
    osmMarkers.value = [
      flutterMap.Marker(
        point: current.value,
        width: 45,
        height: 45,
        rotate: true,
        child: Image.asset('assets/images/food_delivery.png'),
      ),
      flutterMap.Marker(
        point: source.value,
        width: 40,
        height: 40,
        child: Image.asset('assets/images/location_black3x.png'),
      ),
      flutterMap.Marker(
        point: destination.value,
        width: 40,
        height: 40,
        child: Image.asset('assets/images/location_orange3x.png'),
      )
    ];
  }

  void getOSMPolyline() async {
    try {
      if (currentOrder.value.id != null) {
        if (currentOrder.value.status != Constant.driverPending) {
          print(
              "Order Status :: ${currentOrder.value.status} :: OrderId :: ${currentOrder.value.id}} ::");
          if (currentOrder.value.status == Constant.orderShipped) {
            current.value = location.LatLng(
                driverModel.value.location!.latitude ?? 0.0,
                driverModel.value.location!.longitude ?? 0.0);
            destination.value = location.LatLng(
              currentOrder.value.vendor!.latitude ?? 0.0,
              currentOrder.value.vendor!.longitude ?? 0.0,
            );
            animateToSource();
            fetchRoute(current.value, destination.value).then((value) {
              setOsmMapMarker();
            });
          } else if (currentOrder.value.status == Constant.orderInTransit) {
            print(
                ":::::::::::::${currentOrder.value.status}::::::::::::::::::44");
            current.value = location.LatLng(
                driverModel.value.location!.latitude ?? 0.0,
                driverModel.value.location!.longitude ?? 0.0);
            destination.value = location.LatLng(
              currentOrder.value.address!.location!.latitude ?? 0.0,
              currentOrder.value.address!.location!.longitude ?? 0.0,
            );
            setOsmMapMarker();
            fetchRoute(current.value, destination.value).then((value) {
              setOsmMapMarker();
            });
            animateToSource();
          }
        } else {
          print("====>5");
          current.value = location.LatLng(
              currentOrder.value.author!.location!.latitude ?? 0.0,
              currentOrder.value.author!.location!.longitude ?? 0.0);

          destination.value = location.LatLng(
              currentOrder.value.vendor!.latitude ?? 0.0,
              currentOrder.value.vendor!.longitude ?? 0.0);
          animateToSource();
          fetchRoute(current.value, destination.value).then((value) {
            setOsmMapMarker();
          });
          animateToSource();
        }
      }
    } catch (e) {
      print('Error: $e');
    }
  }

  RxList<location.LatLng> routePoints = <location.LatLng>[].obs;
  Future<void> fetchRoute(
      location.LatLng source, location.LatLng destination) async {
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/${source.longitude},${source.latitude};${destination.longitude},${destination.latitude}?overview=full&geometries=geojson',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      final geometry = decoded['routes'][0]['geometry']['coordinates'];

      routePoints.clear();
      for (var coord in geometry) {
        final lon = coord[0];
        final lat = coord[1];
        routePoints.add(location.LatLng(lat, lon));
      }
    } else {
      print("Failed to get route: ${response.body}");
    }
  }
}
