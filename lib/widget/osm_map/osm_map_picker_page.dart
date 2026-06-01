import 'dart:io';

import 'package:driver/widget/osm_map/map_controller.dart';
import 'package:driver/widget/osm_map/place_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

class OsmMapPickerPage extends StatefulWidget {
  const OsmMapPickerPage({super.key});

  @override
  State<OsmMapPickerPage> createState() => _OsmMapPickerPageState();
}

class _OsmMapPickerPageState extends State<OsmMapPickerPage> {
  final OSMMapController controller = Get.put(OSMMapController());
  final TextEditingController searchController = TextEditingController();
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    searchController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
    _getUserLocation();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _getUserLocation() async {
    setState(() {
      isLoading = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final coords = LatLng(position.latitude, position.longitude);
      final address = await controller.getAddressFromLatLng(coords);
      controller.pickedPlace.value = PlaceModel(coordinates: coords, address: address);
      controller.mapController.move(coords, 15);
      controller.mapCenter.value = coords;
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          if (isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Getting your location...',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Obx(() {
            final initialCenter = controller.pickedPlace.value != null
                ? controller.pickedPlace.value!.coordinates
                : controller.mapCenter.value;

            return FlutterMap(
              mapController: controller.mapController,
              options: MapOptions(
                initialCenter: initialCenter,
                initialZoom: 15,
                onPositionChanged: (position, hasGesture) {
                  controller.onMapMoved(position.center);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c'],
                  userAgentPackageName: Platform.isAndroid ? 'com.flexweb.driver' : 'com.flexweb.driver',
                ),
              ],
            );
          }),
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Transform.translate(
                  offset: const Offset(0, -18),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        bottom: 8,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      Icon(
                        Icons.location_pin,
                        size: 48,
                        color: Colors.red.shade600,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 12,
            right: 12,
            child: Column(
              children: [
                Row(
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () => Get.back(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.12),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.arrow_back, color: Colors.black87),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 12,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 8),
                            const Icon(Icons.search, color: Colors.black54),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: searchController,
                                decoration: InputDecoration(
                                  hintText: 'Search location...'.tr,
                                  border: InputBorder.none,
                                  isDense: true,
                                  hintStyle: const TextStyle(color: Colors.black45),
                                ),
                                onChanged: controller.searchPlace,
                              ),
                            ),
                            Obx(() {
                              final hasText = searchController.text.trim().isNotEmpty;
                              final hasResults = controller.searchResults.isNotEmpty;
                              if (!hasText && !hasResults) {
                                return const SizedBox(width: 8);
                              }
                              return IconButton(
                                onPressed: () {
                                  searchController.clear();
                                  controller.searchResults.clear();
                                  FocusScope.of(context).unfocus();
                                },
                                icon: const Icon(Icons.close, color: Colors.black54),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Obx(() {
                  if (controller.searchResults.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Container(
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.18),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: controller.searchResults.length,
                      itemBuilder: (context, index) {
                        final place = controller.searchResults[index];
                        final title = (place['display_name'] ?? '').toString();
                        return InkWell(
                          onTap: () {
                            controller.selectSearchResult(Map<String, dynamic>.from(place));
                            searchController.text = title;
                            FocusScope.of(context).unfocus();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(Icons.location_on_outlined, color: Colors.black54),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.2),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          Positioned(
            right: 12,
            bottom: 170,
            child: Column(
              children: [
                _RightFab(
                  heroTag: 'layers',
                  onTap: () {},
                  icon: Icons.layers_outlined,
                ),
                const SizedBox(height: 10),
                _RightFab(
                  heroTag: 'my_location',
                  onTap: _getUserLocation,
                  icon: Icons.my_location,
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      IconButton(
                        onPressed: () {
                          controller.mapController.move(
                            controller.mapController.camera.center,
                            controller.mapController.camera.zoom + 1,
                          );
                        },
                        icon: const Icon(Icons.add, color: Colors.black87),
                      ),
                      Container(height: 1, width: 36, color: Colors.black12),
                      IconButton(
                        onPressed: () {
                          controller.mapController.move(
                            controller.mapController.camera.center,
                            controller.mapController.camera.zoom - 1,
                          );
                        },
                        icon: const Icon(Icons.remove, color: Colors.black87),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Obx(() {
        final selected = controller.pickedPlace.value;

        return SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.16),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  selected?.address ?? '...',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 42,
                  width: 56,
                  child: ElevatedButton(
                    onPressed: selected == null
                        ? null
                        : () {
                            Get.back(result: selected);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.green,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(color: Colors.green.withOpacity(0.35)),
                      ),
                    ),
                    child: const Icon(Icons.check, size: 22),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _RightFab extends StatelessWidget {
  const _RightFab({
    required this.heroTag,
    required this.onTap,
    required this.icon,
  });

  final String heroTag;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: heroTag,
      onPressed: onTap,
      backgroundColor: Colors.white,
      elevation: 4,
      mini: true,
      child: Icon(icon, color: Colors.black87),
    );
  }
}
