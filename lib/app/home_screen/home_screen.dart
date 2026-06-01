import 'dart:io';

import 'package:driver/app/chat_screens/chat_screen.dart';
import 'package:driver/app/home_screen/deliver_order_screen.dart';
import 'package:driver/app/home_screen/pickup_order_screen.dart';
import 'package:driver/constant/constant.dart';
import 'package:driver/constant/show_toast_dialog.dart';
import 'package:driver/controllers/dash_board_controller.dart';
import 'package:driver/controllers/home_controller.dart';
import 'package:driver/models/cart_product_model.dart';
import 'package:driver/models/order_model.dart';
import 'package:driver/models/user_model.dart';
import 'package:driver/services/audio_player_service.dart';
import 'package:driver/themes/app_them_data.dart';
import 'package:driver/themes/responsive.dart';
import 'package:driver/themes/round_button_fill.dart';
import 'package:driver/utils/dark_theme_provider.dart';
import 'package:driver/utils/fire_store_utils.dart';
import 'package:driver/utils/utils.dart';
import 'package:driver/widget/my_separator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as flutterMap;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:latlong2/latlong.dart' as location;
import 'package:provider/provider.dart';
import 'package:timelines_plus/timelines_plus.dart';

class HomeScreen extends StatelessWidget {
  final bool? isAppBarShow;

  const HomeScreen({super.key, this.isAppBarShow});

  static double _d(Object? v) => double.tryParse('${v ?? ''}') ?? 0.0;

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX(
      init: HomeController(),
      builder: (controller) {
        final bool hasNew = controller.currentOrder.value.id != null &&
            controller.currentOrder.value.status == Constant.driverPending;
        final bool hasLive = controller.currentOrder.value.id != null &&
            controller.currentOrder.value.status != Constant.driverPending;

        // Tabs remain user-controllable. We no longer force-lock Live.
        return Scaffold(
          appBar: isAppBarShow == true
              ? AppBar(
                  backgroundColor: themeChange.getThem()
                      ? AppThemeData.grey900
                      : AppThemeData.grey50,
                  centerTitle: false,
                  iconTheme: const IconThemeData(
                      color: AppThemeData.grey900, size: 20),
                  title: Text(
                    "Order".tr,
                    style: TextStyle(
                        color: themeChange.getThem()
                            ? AppThemeData.grey50
                            : AppThemeData.grey900,
                        fontSize: 18,
                        fontFamily: AppThemeData.medium),
                  ),
                )
              : null,
          body: controller.isLoading.value
              ? Constant.loader()
              : Constant.userModel?.vendorID?.isEmpty == true &&
                      Constant.isDriverVerification == true &&
                      Constant.userModel!.isDocumentVerify == false
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            decoration: ShapeDecoration(
                              color: themeChange.getThem()
                                  ? AppThemeData.grey700
                                  : AppThemeData.grey200,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(120),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: SvgPicture.asset(
                                  "assets/icons/ic_document.svg"),
                            ),
                          ),
                          const SizedBox(
                            height: 12,
                          ),
                          Text(
                            "Document Verification in Pending".tr,
                            style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey100
                                    : AppThemeData.grey800,
                                fontSize: 22,
                                fontFamily: AppThemeData.semiBold),
                          ),
                          const SizedBox(
                            height: 5,
                          ),
                          Text(
                            "Your documents are being reviewed. We will notify you once the verification is complete."
                                .tr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey50
                                    : AppThemeData.grey500,
                                fontSize: 16,
                                fontFamily: AppThemeData.bold),
                          ),
                          const SizedBox(
                            height: 20,
                          ),
                          RoundedButtonFill(
                            title: "View Status".tr,
                            width: 55,
                            height: 5.5,
                            color: AppThemeData.secondary300,
                            textColor: AppThemeData.grey50,
                            onPress: () async {
                              DashBoardController dashBoardController =
                                  Get.put(DashBoardController());
                              dashBoardController.drawerIndex.value = 4;
                            },
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                          child: Container(
                            decoration: ShapeDecoration(
                              color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => controller.homeTabIndex.value = 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: ShapeDecoration(
                                        color: controller.homeTabIndex.value == 0 ? AppThemeData.driverApp500 : Colors.transparent,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      child: Text(
                                        "New".tr,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: AppThemeData.semiBold,
                                          color: controller.homeTabIndex.value == 0
                                              ? AppThemeData.grey50
                                              : (themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => controller.homeTabIndex.value = 1,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: ShapeDecoration(
                                        color: controller.homeTabIndex.value == 1 ? AppThemeData.driverApp500 : Colors.transparent,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      child: Text(
                                        "Live".tr,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: AppThemeData.semiBold,
                                          color: controller.homeTabIndex.value == 1
                                              ? AppThemeData.grey50
                                              : (themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: controller.homeTabIndex.value == 0
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: controller.currentOrder.value.id != null && controller.currentOrder.value.status == Constant.driverPending
                                      ? ListView(
                                          children: [
                                            const SizedBox(height: 10),
                                            _buildNewOrderCard(themeChange, controller),
                                            const SizedBox(height: 10),
                                          ],
                                        )
                                      : Center(
                                          child: Text(
                                            "No new orders".tr,
                                            style: TextStyle(
                                              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                              fontFamily: AppThemeData.medium,
                                            ),
                                          ),
                                        ),
                                )
                              : Constant.mapType == "inappmap"
                                  ? Constant.selectedMapType == "osm"
                                      ? Obx(() => flutterMap.FlutterMap(
                                            mapController: controller.osmMapController,
                                            options: flutterMap.MapOptions(
                                              initialCenter: location.LatLng(
                                                  controller.driverModel.value
                                                          .location?.latitude ??
                                                      20.5937,
                                                  controller.driverModel.value
                                                          .location?.longitude ??
                                                  controller
                                                          .driverModel
                                                          .value
                                                          .location
                                                          ?.longitude ??
                                                      78.9629),
                                              initialZoom: 12,
                                            ),
                                            children: [
                                              flutterMap.TileLayer(
                                                urlTemplate:
                                                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                                userAgentPackageName:
                                                    Platform.isAndroid
                                                        ? 'com.flexweb.driver'
                                                        : 'com.flexweb.driver',
                                              ),
                                              flutterMap.MarkerLayer(
                                                  markers: controller
                                                              .currentOrder
                                                              .value
                                                              .id ==
                                                          null
                                                      ? []
                                                      : controller.osmMarkers),
                                              if (controller
                                                      .routePoints.isNotEmpty &&
                                                  controller.currentOrder.value
                                                          .id !=
                                                      null)
                                                flutterMap.PolylineLayer(
                                                  polylines: [
                                                    flutterMap.Polyline(
                                                      points: controller
                                                          .routePoints,
                                                      strokeWidth: 7.0,
                                                      color: AppThemeData
                                                          .secondary300,
                                                    ),
                                                  ],
                                                ),
                                            ],
                                          ))
                                      : GoogleMap(
                                          onMapCreated: (mapController) {
                                            controller.mapController =
                                                mapController;
                                            controller.mapController!
                                                .animateCamera(
                                              CameraUpdate.newCameraPosition(
                                                CameraPosition(
                                                    target: LatLng(
                                                        Constant.locationDataFinal
                                                                ?.latitude ??
                                                            0.0,
                                                        Constant.locationDataFinal
                                                                ?.longitude ??
                                                            0.0),
                                                    zoom: 15,
                                                    bearing: double.tryParse(
                                                              '${controller.driverModel.value.rotation ?? '0.0'}') ??
                                                          0.0),
                                              ),
                                            );
                                          },
                                          myLocationEnabled: true,
                                          myLocationButtonEnabled: true,
                                          mapType: MapType.normal,
                                          zoomControlsEnabled: true,
                                          polylines: Set<Polyline>.of(
                                              controller.polyLines.values),
                                          markers:
                                              controller.markers.values.toSet(),
                                          initialCameraPosition: CameraPosition(
                                            zoom: 15,
                                            target: LatLng(
                                                controller.driverModel.value
                                                        .location?.latitude ??
                                                    0.0,
                                                controller.driverModel.value
                                                        .location?.longitude ??
                                                    0.0),
                                          ),
                                        )
                                  : Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          SvgPicture.asset(
                                              "assets/images/ic_location_map.svg"),
                                          const SizedBox(
                                            height: 10,
                                          ),
                                          Text(
                                            "${'Navigate with'.tr} ${Constant.mapType == "google" ? "Google Map" : Constant.mapType == "googleGo" ? "Google Go" : Constant.mapType == "waze" ? "Waze Map" : Constant.mapType == "mapswithme" ? "MapsWithMe Map" : Constant.mapType == "yandexNavi" ? "VandexNavi Map" : Constant.mapType == "yandexMaps" ? "Vandex Map" : ""}",
                                            style: TextStyle(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey50
                                                    : AppThemeData.grey900,
                                                fontSize: 22,
                                                fontFamily:
                                                    AppThemeData.semiBold),
                                          ),
                                          Text(
                                            "${'Easily find your destination with a single tap redirect to'.tr}  ${Constant.mapType == "google" ? "Google Map" : Constant.mapType == "googleGo" ? "Google Go" : Constant.mapType == "waze" ? "Waze Map" : Constant.mapType == "mapswithme" ? "MapsWithMe Map" : Constant.mapType == "yandexNavi" ? "VandexNavi Map" : Constant.mapType == "yandexMaps" ? "Vandex Map" : ""} ${'for seamless navigation.'.tr}",
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey50
                                                    : AppThemeData.grey900,
                                                fontSize: 16,
                                                fontFamily:
                                                    AppThemeData.regular),
                                          ),
                                          const SizedBox(
                                            height: 30,
                                          ),
                                          RoundedButtonFill(
                                            title:
                                                "${'Redirect'} ${Constant.mapType == "google" ? "Google Map" : Constant.mapType == "googleGo" ? "Google Go" : Constant.mapType == "waze" ? "Waze Map" : Constant.mapType == "mapswithme" ? "MapsWithMe Map" : Constant.mapType == "yandexNavi" ? "VandexNavi Map" : Constant.mapType == "yandexMaps" ? "Vandex Map" : ""}"
                                                    .tr,
                                            width: 55,
                                            height: 5.5,
                                            color: AppThemeData.driverApp500,
                                            textColor: AppThemeData.grey50,
                                            onPress: () async {
                                              if (controller
                                                      .currentOrder.value.id !=
                                                  null) {
                                                if (controller.currentOrder
                                                        .value.status !=
                                                    Constant.driverPending) {
                                                  if (controller.currentOrder
                                                              .value.status ==
                                                          Constant
                                                              .orderShipped ||
                                                      controller.currentOrder
                                                              .value.status ==
                                                          Constant
                                                              .driverAccepted) {
                                                    final bool isCustomOrder =
                                                        controller
                                                                    .currentOrder
                                                                    .value
                                                                    .isCustomOrder ==
                                                                true ||
                                                            controller
                                                                    .currentOrder
                                                                    .value
                                                                    .vendorID ==
                                                                'custom-order';
                                                    final double pickupLat = isCustomOrder
                                                        ? double.tryParse(controller
                                                                    .currentOrder
                                                                    .value
                                                                    .purchaseLocationLatitude ??
                                                                '') ??
                                                            0.0
                                                        : (controller
                                                                .currentOrder
                                                                .value
                                                                .vendor
                                                                ?.latitude ??
                                                            0.0);
                                                    final double pickupLng = isCustomOrder
                                                        ? double.tryParse(controller
                                                                    .currentOrder
                                                                    .value
                                                                    .purchaseLocationLongitude ??
                                                                '') ??
                                                            0.0
                                                        : (controller
                                                                .currentOrder
                                                                .value
                                                                .vendor
                                                                ?.longitude ??
                                                            0.0);
                                                    Utils.redirectMap(
                                                        name: "Pickup".tr,
                                                        latitude: pickupLat,
                                                        longLatitude:
                                                            pickupLng);
                                                  } else if (controller
                                                          .currentOrder
                                                          .value
                                                          .status ==
                                                      Constant.orderInTransit) {
                                                    Utils.redirectMap(
                                                        name: controller
                                                            .currentOrder
                                                            .value
                                                            .author!
                                                            .firstName
                                                            .toString(),
                                                        latitude: controller
                                                                .currentOrder
                                                                .value
                                                                .address!
                                                                .location!
                                                                .latitude ??
                                                            0.0,
                                                        longLatitude: controller
                                                                .currentOrder
                                                                .value
                                                                .address!
                                                                .location!
                                                                .longitude ??
                                                            0.0);
                                                  }
                                                }
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                        ),
                        if (controller.homeTabIndex.value == 1 && hasLive)
                          buildOrderActionsCard(themeChange, controller),
                      ],
                    ),
        );
      },
    );
  }

  Widget _buildNewOrderCard(DarkThemeProvider themeChange, HomeController controller) {
    final order = controller.currentOrder.value;
    final bool isCustomOrder = order.isCustomOrder == true || order.vendorID == 'custom-order';

    final double pickupLat = isCustomOrder ? double.tryParse(order.purchaseLocationLatitude ?? '') ?? 0.0 : (order.vendor?.latitude ?? 0.0);
    final double pickupLng = isCustomOrder ? double.tryParse(order.purchaseLocationLongitude ?? '') ?? 0.0 : (order.vendor?.longitude ?? 0.0);
    final double dropLat = order.address?.location?.latitude ?? 0.0;
    final double dropLng = order.address?.location?.longitude ?? 0.0;

    final double distanceKm = Geolocator.distanceBetween(pickupLat, pickupLng, dropLat, dropLng) / 1000;

    return Container(
      decoration: ShapeDecoration(
        color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: ShapeDecoration(
                    color: AppThemeData.primary50,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: SvgPicture.asset(
                      "assets/icons/ic_building.svg",
                      colorFilter: const ColorFilter.mode(AppThemeData.primary300, BlendMode.srcIn),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCustomOrder ? "Custom Order".tr : (order.vendor?.title ?? ""),
                        style: TextStyle(
                          fontFamily: AppThemeData.semiBold,
                          fontSize: 16,
                          color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isCustomOrder ? (order.purchaseLocationAddress ?? "") : (order.vendor?.location ?? ""),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppThemeData.medium,
                          fontSize: 13,
                          color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              decoration: ShapeDecoration(
                color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Deliver to :".tr,
                      style: TextStyle(
                        fontFamily: AppThemeData.medium,
                        fontSize: 13,
                        color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order.address?.getFullAddress() ?? "",
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppThemeData.semiBold,
                        fontSize: 14,
                        color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                      ),
                    ),
                    if (isCustomOrder && (order.orderDetails != null && order.orderDetails!.trim().isNotEmpty)) ...[
                      const SizedBox(height: 10),
                      Text(
                        "Custom Order Details".tr,
                        style: TextStyle(
                          fontFamily: AppThemeData.medium,
                          fontSize: 13,
                          color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.orderDetails ?? "",
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppThemeData.regular,
                          fontSize: 14,
                          color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Trip Distance".tr,
                    style: TextStyle(
                      fontFamily: AppThemeData.regular,
                      color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                      fontSize: 14,
                    ),
                  ),
                ),
                Text(
                  "${distanceKm.toStringAsFixed(2)} ${Constant.distanceType}",
                  style: TextStyle(
                    fontFamily: AppThemeData.semiBold,
                    color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: RoundedButtonFill(
                    title: "Reject".tr,
                    width: 24,
                    height: 5.2,
                    borderRadius: 10,
                    color: AppThemeData.driverApp600,
                    textColor: AppThemeData.grey50,
                    onPress: () {
                      controller.rejectOrder();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RoundedButtonFill(
                    title: "Accept".tr,
                    width: 24,
                    height: 5.2,
                    borderRadius: 10,
                    color: AppThemeData.driverApp500,
                    textColor: AppThemeData.grey50,
                    onPress: () {
                      controller.acceptOrder();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  showDriverBottomSheet(themeChange, HomeController controller) {
    final bool isCustomOrder =
        controller.currentOrder.value.isCustomOrder == true ||
            controller.currentOrder.value.vendorID == 'custom-order';
    final double pickupLat = isCustomOrder
        ? double.tryParse(
                controller.currentOrder.value.purchaseLocationLatitude ?? '') ??
            0.0
        : (controller.currentOrder.value.vendor?.latitude ?? 0.0);
    final double pickupLng = isCustomOrder
        ? double.tryParse(
                controller.currentOrder.value.purchaseLocationLongitude ??
                    '') ??
            0.0
        : (controller.currentOrder.value.vendor?.longitude ?? 0.0);

    double distanceInMeters = Geolocator.distanceBetween(
        pickupLat,
        pickupLng,
        controller.currentOrder.value.address!.location!.latitude ?? 0.0,
        controller.currentOrder.value.address!.location!.longitude ?? 0.0);
    double kilometer = distanceInMeters / 1000;
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        decoration: ShapeDecoration(
          color: themeChange.getThem()
              ? AppThemeData.grey900
              : AppThemeData.grey50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Timeline.tileBuilder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                theme: TimelineThemeData(
                  nodePosition: 0,
                  // indicatorPosition: 0,
                ),
                builder: TimelineTileBuilder.connected(
                  contentsAlign: ContentsAlign.basic,
                  indicatorBuilder: (context, index) {
                    return index == 0
                        ? Container(
                            decoration: ShapeDecoration(
                              color: AppThemeData.primary50,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(120),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: SvgPicture.asset(
                                "assets/icons/ic_building.svg",
                                colorFilter: const ColorFilter.mode(
                                    AppThemeData.primary300, BlendMode.srcIn),
                              ),
                            ),
                          )
                        : Container(
                            decoration: ShapeDecoration(
                              color: AppThemeData.driverApp50,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(120),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: SvgPicture.asset(
                                "assets/icons/ic_location.svg",
                                colorFilter: ColorFilter.mode(
                                    AppThemeData.driverApp300, BlendMode.srcIn),
                              ),
                            ),
                          );
                  },
                  connectorBuilder: (context, index, connectorType) {
                    return const DashedLineConnector(
                      color: AppThemeData.grey300,
                      gap: 3,
                    );
                  },
                  contentsBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 10),
                      child: index == 0
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isCustomOrder
                                      ? "Custom Order".tr
                                      : "${controller.currentOrder.value.vendor?.title ?? ''}",
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    fontFamily: AppThemeData.semiBold,
                                    fontSize: 16,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey50
                                        : AppThemeData.grey900,
                                  ),
                                ),
                                Text(
                                  isCustomOrder
                                      ? (controller.currentOrder.value
                                              .purchaseLocationAddress ??
                                          '')
                                      : "${controller.currentOrder.value.vendor?.location ?? ''}",
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    fontFamily: AppThemeData.medium,
                                    fontSize: 14,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey300
                                        : AppThemeData.grey600,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "${'Deliver to :'.tr} ${controller.currentOrder.value.author?.fullName()}"
                                      .tr,
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    fontFamily: AppThemeData.semiBold,
                                    fontSize: 16,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey50
                                        : AppThemeData.grey900,
                                  ),
                                ),
                                Text(
                                  controller.currentOrder.value.address!
                                      .getFullAddress(),
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    fontFamily: AppThemeData.medium,
                                    fontSize: 14,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey300
                                        : AppThemeData.grey600,
                                  ),
                                ),
                              ],
                            ),
                    );
                  },
                  itemCount: 2,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: MySeparator(
                    color: themeChange.getThem()
                        ? AppThemeData.grey700
                        : AppThemeData.grey200),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      "Trip Distance".tr,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: AppThemeData.regular,
                        color: themeChange.getThem()
                            ? AppThemeData.grey300
                            : AppThemeData.grey600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Text(
                    "${(double.tryParse(kilometer.toString()) ?? 0.0).toStringAsFixed(2)} ${Constant.distanceType}",
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      fontFamily: AppThemeData.semiBold,
                      color: themeChange.getThem()
                          ? AppThemeData.grey50
                          : AppThemeData.grey900,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              Visibility(
                visible:
                    (controller.driverModel.value.vendorID?.isEmpty == true),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        "Delivery Charge".tr,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontFamily: AppThemeData.regular,
                          color: themeChange.getThem()
                              ? AppThemeData.grey300
                              : AppThemeData.grey600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    controller.currentOrder.value.isFreeDelivery == true
                        ? Text(
                            'Free Delivery'.tr,
                            textAlign: TextAlign.start,
                            style: TextStyle(
                              fontFamily: AppThemeData.regular,
                              color: AppThemeData.success400,
                              fontSize: 16,
                            ),
                          )
                        : Text(
                            Constant.amountShow(
                                amount: controller
                                    .currentOrder.value.deliveryCharge),
                            textAlign: TextAlign.start,
                            style: TextStyle(
                              fontFamily: AppThemeData.semiBold,
                              color: themeChange.getThem()
                                  ? AppThemeData.grey50
                                  : AppThemeData.grey900,
                              fontSize: 16,
                            ),
                          ),
                  ],
                ),
              ),
              ((controller.currentOrder.value.tipAmount == null ||
                          controller.currentOrder.value.tipAmount!.isEmpty ||
                          HomeScreen._d(controller.currentOrder.value.tipAmount
                                  .toString()) <=
                              0) ||
                      controller.orderModel.value.isFreeDelivery == true)
                  ? const SizedBox()
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            "Tips".tr,
                            textAlign: TextAlign.start,
                            style: TextStyle(
                              fontFamily: AppThemeData.regular,
                              color: themeChange.getThem()
                                  ? AppThemeData.grey300
                                  : AppThemeData.grey600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Text(
                          Constant.amountShow(
                              amount: controller.currentOrder.value.tipAmount),
                          textAlign: TextAlign.start,
                          style: TextStyle(
                            fontFamily: AppThemeData.semiBold,
                            color: themeChange.getThem()
                                ? AppThemeData.grey50
                                : AppThemeData.grey900,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
              if (controller.currentOrder.value.isFreeDelivery == true)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: MySeparator(
                          color: themeChange.getThem()
                              ? AppThemeData.grey700
                              : AppThemeData.grey200),
                    ),
                    Text(
                      "${Constant.amountShow(amount: controller.currentOrder.value.deliveryCharge)} Delivery charge for this order will be paid by the admin."
                          .tr,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: AppThemeData.regular,
                        color: AppThemeData.danger300,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                  ],
                ),
              const SizedBox(
                height: 10,
              ),
              Row(
                children: [
                  Expanded(
                    child: RoundedButtonFill(
                      title: "Reject".tr,
                      width: 24,
                      height: 5.5,
                      borderRadius: 10,
                      color: AppThemeData.driverApp600,
                      textColor: AppThemeData.grey50,
                      onPress: () {
                        controller.rejectOrder();
                      },
                    ),
                  ),
                  const SizedBox(
                    width: 10,
                  ),
                  Expanded(
                    child: RoundedButtonFill(
                      title: "Accept".tr,
                      width: 24,
                      height: 5.5,
                      borderRadius: 10,
                      color: AppThemeData.driverApp500,
                      textColor: AppThemeData.grey50,
                      onPress: () {
                        controller.acceptOrder();
                      },
                    ),
                  )
                ],
              ),
              const SizedBox(
                height: 10,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Container buildOrderActionsCard(themeChange, HomeController controller) {
    double totalAmount = 0.0;
    double subTotal = 0.0;
    double taxAmount = 0.0;
    double specialDiscount = 0.0;

    final bool isCustomOrder =
        controller.currentOrder.value.isCustomOrder == true ||
            controller.currentOrder.value.vendorID == 'custom-order';

    for (var element
        in (controller.currentOrder.value.products ?? <CartProductModel>[])) {
      if (HomeScreen._d(element.discountPrice) <= 0) {
        subTotal = subTotal +
            HomeScreen._d(element.price) * HomeScreen._d(element.quantity) +
            (HomeScreen._d(element.extrasPrice) * HomeScreen._d(element.quantity));
      } else {
        subTotal = subTotal +
            HomeScreen._d(element.discountPrice) * HomeScreen._d(element.quantity) +
            (HomeScreen._d(element.extrasPrice) * HomeScreen._d(element.quantity));
      }
    }

    if (controller.currentOrder.value.taxSetting != null) {
      for (var element in controller.currentOrder.value.taxSetting!) {
        taxAmount = taxAmount +
            Constant.calculateTax(
                amount:
                    (subTotal - HomeScreen._d(controller.currentOrder.value.discount))
                        .toString(),
                taxModel: element);
      }
    }

    if (controller.currentOrder.value.specialDiscount != null &&
        controller.currentOrder.value.specialDiscount!['special_discount'] !=
            null) {
      specialDiscount = HomeScreen._d(controller.currentOrder.value
          .specialDiscount!['special_discount']
          .toString());
    }

    totalAmount = subTotal -
        HomeScreen._d(controller.currentOrder.value.discount) -
        specialDiscount +
        taxAmount +
        HomeScreen._d(controller.currentOrder.value.deliveryCharge) +
        HomeScreen._d(controller.currentOrder.value.tipAmount);

    return Container(
      color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                controller.currentOrder.value.status == Constant.orderShipped ||
                        controller.currentOrder.value.status ==
                            Constant.driverAccepted
                    ? Row(
                        children: [
                          Container(
                            decoration: ShapeDecoration(
                              color: AppThemeData.primary50,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(120),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: SvgPicture.asset(
                                "assets/icons/ic_building.svg",
                                colorFilter: const ColorFilter.mode(
                                    AppThemeData.primary300, BlendMode.srcIn),
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 10,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isCustomOrder
                                      ? "Custom Order".tr
                                      : "${controller.currentOrder.value.vendor?.title ?? ''}",
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    fontFamily: AppThemeData.semiBold,
                                    fontSize: 16,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey50
                                        : AppThemeData.grey900,
                                  ),
                                ),
                                Text(
                                  isCustomOrder
                                      ? (controller.currentOrder.value
                                              .purchaseLocationAddress ??
                                          '')
                                      : "${controller.currentOrder.value.vendor?.location ?? ''}",
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    fontFamily: AppThemeData.medium,
                                    fontSize: 14,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey300
                                        : AppThemeData.grey600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(
                            width: 10,
                          ),
                          isCustomOrder
                              ? const SizedBox()
                              : InkWell(
                                  onTap: () {
                                    Constant.makePhoneCall(controller
                                        .currentOrder.value.vendor!.phonenumber
                                        .toString());
                                  },
                                  child: Container(
                                    width: 38,
                                    height: 38,
                                    decoration: ShapeDecoration(
                                      shape: RoundedRectangleBorder(
                                        side: BorderSide(
                                            width: 1,
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey700
                                                : AppThemeData.grey200),
                                        borderRadius:
                                            BorderRadius.circular(120),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: SvgPicture.asset(
                                          "assets/icons/ic_phone_call.svg"),
                                    ),
                                  ),
                                ),
                        ],
                      )
                    : Timeline.tileBuilder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        theme: TimelineThemeData(
                          nodePosition: 0,
                          // indicatorPosition: 0,
                        ),
                        builder: TimelineTileBuilder.connected(
                          contentsAlign: ContentsAlign.basic,
                          indicatorBuilder: (context, index) {
                            return index == 0
                                ? Container(
                                    decoration: ShapeDecoration(
                                      color: AppThemeData.primary50,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(120),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: SvgPicture.asset(
                                        "assets/icons/ic_building.svg",
                                        colorFilter: const ColorFilter.mode(
                                            AppThemeData.primary300,
                                            BlendMode.srcIn),
                                      ),
                                    ),
                                  )
                                : Container(
                                    decoration: ShapeDecoration(
                                      color: AppThemeData.driverApp50,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(120),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: SvgPicture.asset(
                                        "assets/icons/ic_location.svg",
                                        colorFilter: ColorFilter.mode(
                                            AppThemeData.driverApp300,
                                            BlendMode.srcIn),
                                      ),
                                    ),
                                  );
                          },
                          connectorBuilder: (context, index, connectorType) {
                            return const DashedLineConnector(
                              color: AppThemeData.grey300,
                              gap: 3,
                            );
                          },
                          contentsBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 10),
                              child: index == 0
                                  ? Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                isCustomOrder
                                                    ? "Custom Order".tr
                                                    : "${controller.currentOrder.value.vendor?.title ?? ''}",
                                                textAlign: TextAlign.start,
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppThemeData.semiBold,
                                                  fontSize: 16,
                                                  color: themeChange.getThem()
                                                      ? AppThemeData.grey50
                                                      : AppThemeData.grey900,
                                                ),
                                              ),
                                              Text(
                                                isCustomOrder
                                                    ? (controller
                                                            .currentOrder
                                                            .value
                                                            .purchaseLocationAddress ??
                                                        '')
                                                    : "${controller.currentOrder.value.vendor?.location ?? ''}",
                                                textAlign: TextAlign.start,
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppThemeData.medium,
                                                  fontSize: 14,
                                                  color: themeChange.getThem()
                                                      ? AppThemeData.grey300
                                                      : AppThemeData.grey600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(width: 5),
                                        InkWell(
                                          onTap: () {
                                            Constant.makePhoneCall(controller
                                                .currentOrder
                                                .value
                                                .vendor!
                                                .phonenumber
                                                .toString());
                                          },
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: ShapeDecoration(
                                              shape: RoundedRectangleBorder(
                                                side: BorderSide(
                                                    width: 1,
                                                    color: themeChange.getThem()
                                                        ? AppThemeData.grey700
                                                        : AppThemeData.grey200),
                                                borderRadius:
                                                    BorderRadius.circular(120),
                                              ),
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.all(8.0),
                                              child: SvgPicture.asset(
                                                "assets/icons/ic_phone_call.svg",
                                                color:
                                                    AppThemeData.driverApp200,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                "${'Deliver to :'.tr} ${controller.currentOrder.value.author!.fullName()}"
                                                    .tr,
                                                textAlign: TextAlign.start,
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppThemeData.semiBold,
                                                  fontSize: 16,
                                                  color: themeChange.getThem()
                                                      ? AppThemeData.grey50
                                                      : AppThemeData.grey900,
                                                ),
                                              ),
                                              Text(
                                                controller
                                                    .currentOrder.value.address!
                                                    .getFullAddress(),
                                                textAlign: TextAlign.start,
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppThemeData.medium,
                                                  fontSize: 14,
                                                  color: themeChange.getThem()
                                                      ? AppThemeData.grey300
                                                      : AppThemeData.grey600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(height: 5),
                                        Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            InkWell(
                                              onTap: () async {
                                                ShowToastDialog.showLoader(
                                                    "Please wait".tr);

                                                UserModel? customer =
                                                    await FireStoreUtils
                                                        .getUserProfile(
                                                            controller
                                                                .currentOrder
                                                                .value
                                                                .authorID
                                                                .toString());
                                                UserModel? driver =
                                                    await FireStoreUtils
                                                        .getUserProfile(
                                                            FireStoreUtils
                                                                .getCurrentUid());

                                                ShowToastDialog.closeLoader();

                                                Get.to(const ChatScreen(),
                                                    arguments: {
                                                      "senderName":
                                                          '${driver!.fullName()}',
                                                      "senderId": driver.id,
                                                      "senderProfileUrl": driver
                                                              .profilePictureURL ??
                                                          "",
                                                      "receivedName":
                                                          customer!.fullName(),
                                                      "receivedId": customer.id,
                                                      "receivedProfileUrl":
                                                          customer.profilePictureURL ??
                                                              "",
                                                      "orderId": controller
                                                          .currentOrder
                                                          .value
                                                          .id,
                                                      "token":
                                                          customer.fcmToken,
                                                      "chatType": Constant
                                                          .userRoleDriver,
                                                    });
                                              },
                                              child: Container(
                                                width: 40,
                                                height: 40,
                                                decoration: ShapeDecoration(
                                                  shape: RoundedRectangleBorder(
                                                    side: BorderSide(
                                                        width: 1,
                                                        color: themeChange
                                                                .getThem()
                                                            ? AppThemeData
                                                                .grey700
                                                            : AppThemeData
                                                                .grey200),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            120),
                                                  ),
                                                ),
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.all(8.0),
                                                  child: SvgPicture.asset(
                                                    "assets/icons/ic_wechat.svg",
                                                    color: AppThemeData
                                                        .driverApp200,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            SizedBox(height: 5),
                                            InkWell(
                                              onTap: () {
                                                Constant.makePhoneCall(
                                                    "${controller.currentOrder.value.author!.countryCode}${controller.currentOrder.value.author!.phoneNumber}");
                                              },
                                              child: Container(
                                                width: 40,
                                                height: 40,
                                                decoration: ShapeDecoration(
                                                  shape: RoundedRectangleBorder(
                                                    side: BorderSide(
                                                        width: 1,
                                                        color: themeChange
                                                                .getThem()
                                                            ? AppThemeData
                                                                .grey700
                                                            : AppThemeData
                                                                .grey200),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            120),
                                                  ),
                                                ),
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.all(8.0),
                                                  child: SvgPicture.asset(
                                                    "assets/icons/ic_phone_call.svg",
                                                    color: AppThemeData
                                                        .driverApp200,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      ],
                                    ),
                            );
                          },
                          itemCount: 2,
                        ),
                      ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: MySeparator(
                      color: themeChange.getThem()
                          ? AppThemeData.grey700
                          : AppThemeData.grey200),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        "Payment Type".tr,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontFamily: AppThemeData.regular,
                          color: themeChange.getThem()
                              ? AppThemeData.grey300
                              : AppThemeData.grey600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Text(
                      controller.currentOrder.value.paymentMethod!
                                  .toLowerCase() ==
                              "cod"
                          ? "Cash on delivery"
                          : "Online",
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: AppThemeData.semiBold,
                        color: themeChange.getThem()
                            ? AppThemeData.grey50
                            : AppThemeData.grey900,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(
                  height: 5,
                ),
                controller.currentOrder.value.paymentMethod!.toLowerCase() ==
                        "cod"
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              "Collect Payment from customer".tr,
                              textAlign: TextAlign.start,
                              style: TextStyle(
                                fontFamily: AppThemeData.regular,
                                color: themeChange.getThem()
                                    ? AppThemeData.grey300
                                    : AppThemeData.grey600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          controller.currentOrder.value.isFreeDelivery == true
                              ? Text(
                                  Constant.amountShow(
                                      amount: (totalAmount -
                                              double.parse(
                                                  '${controller.currentOrder.value.deliveryCharge ?? 0.0}'))
                                          .toString()),
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    fontFamily: AppThemeData.semiBold,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey50
                                        : AppThemeData.grey900,
                                    fontSize: 16,
                                  ),
                                )
                              : Text(
                                  Constant.amountShow(
                                      amount: totalAmount.toString()),
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    fontFamily: AppThemeData.semiBold,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey50
                                        : AppThemeData.grey900,
                                    fontSize: 16,
                                  ),
                                ),
                        ],
                      )
                    : const SizedBox(),
                const SizedBox(
                  height: 5,
                ),
                ((controller.currentOrder.value.tipAmount == null ||
                            controller.currentOrder.value.tipAmount!.isEmpty ||
                            double.parse(controller.currentOrder.value.tipAmount
                                    .toString()) <=
                                0) ||
                        controller.currentOrder.value.isFreeDelivery == true)
                    ? const SizedBox()
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              "Tips".tr,
                              textAlign: TextAlign.start,
                              style: TextStyle(
                                fontFamily: AppThemeData.regular,
                                color: themeChange.getThem()
                                    ? AppThemeData.grey300
                                    : AppThemeData.grey600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Text(
                            Constant.amountShow(
                                amount:
                                    controller.currentOrder.value.tipAmount),
                            textAlign: TextAlign.start,
                            style: TextStyle(
                              fontFamily: AppThemeData.semiBold,
                              color: themeChange.getThem()
                                  ? AppThemeData.grey50
                                  : AppThemeData.grey900,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                if (controller.currentOrder.value.isFreeDelivery == true)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: MySeparator(
                            color: themeChange.getThem()
                                ? AppThemeData.grey700
                                : AppThemeData.grey200),
                      ),
                      Text(
                        "${Constant.amountShow(amount: controller.currentOrder.value.deliveryCharge)} Delivery charge for this order will be paid by the admin."
                            .tr,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontFamily: AppThemeData.regular,
                          color: AppThemeData.danger300,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(
                        height: 5,
                      ),
                    ],
                  ),
                const SizedBox(
                  height: 10,
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () async {
              if (controller.currentOrder.value.status ==
                      Constant.orderShipped ||
                  controller.currentOrder.value.status ==
                      Constant.driverAccepted) {
                Get.to(const PickupOrderScreen(), arguments: {
                  "orderModel": controller.currentOrder.value
                })?.then((v) async {
                  if (v == true) {
                    OrderModel? ordermodel = await FireStoreUtils.getOrderById(
                        controller.currentOrder.value.id!);
                    if (ordermodel?.id != null) {
                      controller.currentOrder.value = ordermodel!;
                    }
                    controller.update();
                  }
                });
              } else {
                Get.to(const DeliverOrderScreen(), arguments: {
                  "orderModel": controller.currentOrder.value
                })!
                    .then(
                  (value) async {
                    if (value == true) {
                      await AudioPlayerService.playSound(false);
                      controller.driverModel.value.inProgressOrderID!
                          .remove(controller.currentOrder.value.id);
                      await FireStoreUtils.updateUser(
                          controller.driverModel.value);
                      controller.currentOrder.value = OrderModel();
                      controller.clearMap();
                      if (Constant.singleOrderReceive == false) {
                        Get.back();
                      }
                    }
                  },
                );
              }
            },
            child: Container(
              color: AppThemeData.driverApp500,
              width: Responsive.width(100, Get.context!),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  controller.currentOrder.value.status ==
                              Constant.orderShipped ||
                          controller.currentOrder.value.status ==
                              Constant.driverAccepted
                      ? "Reached restaurant for Pickup".tr
                      : controller.driverModel.value.vendorID?.isEmpty == true
                          ? "Reached the Customers Door Steps".tr
                          : "Order Delivered".tr,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: themeChange.getThem()
                        ? AppThemeData.grey900
                        : AppThemeData.grey900,
                    fontSize: 16,
                    fontFamily: AppThemeData.semiBold,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
