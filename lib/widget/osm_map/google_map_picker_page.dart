import 'package:driver/themes/app_them_data.dart';
import 'package:driver/themes/round_button_fill.dart';
import 'package:driver/utils/dark_theme_provider.dart';
import 'package:driver/widget/osm_map/google_map_controller.dart';
import 'package:driver/widget/osm_map/place_model.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

class MapPickerPage extends StatefulWidget {
  const MapPickerPage({super.key});

  @override
  State<MapPickerPage> createState() => _MapPickerPageState();
}

class _MapPickerPageState extends State<MapPickerPage> {
  final GoogleMapPickerController mapPickerController = Get.put(GoogleMapPickerController());
  final TextEditingController searchController = TextEditingController();
  GoogleMapController? mapController;
  Set<Marker> markers = {};

  void updateMarker(LatLng latLng) {
    setState(() {
      markers.clear();
      markers.add(
        Marker(
          markerId: const MarkerId('selected_location'),
          position: latLng,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: 'Selected Location',
            snippet: '${latLng.latitude}, ${latLng.longitude}',
          ),
        ),
      );
    });
  }

  @override
  void initState() {
    super.initState();
    // Listen to pickedPlace changes
    ever(mapPickerController.pickedPlace, (PlaceModel? place) {
      if (place != null) {
        updateMarker(LatLng(place.coordinates.latitude, place.coordinates.longitude));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: themeChange.getThem()
            ? AppThemeData.surfaceDark
            : AppThemeData.surface,
        centerTitle: false,
        titleSpacing: 0,
        title: Text(
          "PickUp Location".tr,
          textAlign: TextAlign.start,
          style: TextStyle(
            fontFamily: AppThemeData.medium,
            fontSize: 16,
            color: themeChange.getThem()
                ? AppThemeData.grey50
                : AppThemeData.grey900,
          ),
        ),
      ),
      body: Stack(
        children: [
          Obx(
            () => GoogleMap(
              initialCameraPosition: CameraPosition(
                target: mapPickerController.pickedPlace.value != null
                    ? LatLng(
                        mapPickerController.pickedPlace.value!.coordinates.latitude,
                        mapPickerController.pickedPlace.value!.coordinates.longitude)
                    : const LatLng(20.5937, 78.9629), // Default India center
                zoom: 13,
              ),
              onMapCreated: (GoogleMapController createdController) {
                mapController = createdController;
              },
              onTap: (LatLng latLng) {
                mapPickerController.addLatLngOnly(latLng);
                updateMarker(latLng);
              },
              markers: markers,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
            ),
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Column(
              children: [
                Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(8),
                  child: TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: 'Search location...'.tr,
                      contentPadding: EdgeInsets.all(12),
                      border: InputBorder.none,
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: mapPickerController.searchPlace,
                  ),
                ),
                Obx(() {
                  if (mapPickerController.searchResults.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Container(
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: mapPickerController.searchResults.length,
                      itemBuilder: (context, index) {
                        final place = mapPickerController.searchResults[index];
                        return ListTile(
                          title: Text(place['description'] ?? ''),
                          onTap: () async {
                            await mapPickerController.selectSearchResult(place);
                            final selected = mapPickerController.pickedPlace.value;
                            if (selected != null && mapController != null) {
                              final pos = LatLng(selected.coordinates.latitude, selected.coordinates.longitude);
                              mapController!.animateCamera(
                                CameraUpdate.newCameraPosition(
                                  CameraPosition(
                                    target: pos,
                                    zoom: 15,
                                  ),
                                ),
                              );
                              updateMarker(pos);
                              searchController.text = selected.address;
                            }
                          },
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          Positioned(
            bottom: 120,
            right: 16,
            child: FloatingActionButton(
              heroTag: "current_location",
              onPressed: () async {
                final place = mapPickerController.pickedPlace.value;
                if (place != null && mapController != null) {
                  mapController!.animateCamera(
                    CameraUpdate.newCameraPosition(
                      CameraPosition(
                        target: LatLng(
                          place.coordinates.latitude,
                          place.coordinates.longitude,
                        ),
                        zoom: 15,
                      ),
                    ),
                  );
                }
              },
              backgroundColor: Colors.white,
              elevation: 4,
              child: Icon(Icons.my_location, color: AppThemeData.primary300),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Obx(() {
        return Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                mapPickerController.pickedPlace.value != null
                    ? "Picked Location:".tr
                    : "No Location Picked".tr,
                style: TextStyle(
                  color: themeChange.getThem()
                      ? AppThemeData.primary300
                      : AppThemeData.primary300,
                  fontFamily: AppThemeData.semiBold,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              if (mapPickerController.pickedPlace.value != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Text(
                    "${mapPickerController.pickedPlace.value!.address}\n(${mapPickerController.pickedPlace.value!.coordinates.latitude.toStringAsFixed(5)}, ${mapPickerController.pickedPlace.value!.coordinates.longitude.toStringAsFixed(5)})",
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: RoundedButtonFill(
                      title: "Confirm Location".tr,
                      color: AppThemeData.primary300,
                      textColor: AppThemeData.grey50,
                      height: 5,
                      onPress: () async {
                        final selected = mapPickerController.pickedPlace.value;
                        if (selected != null) {
                          Get.back(
                              result: selected); // Return the selected place
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    icon: const Icon(Icons.delete_forever, color: Colors.red),
                    onPressed: () {
                      mapPickerController.clearAll();
                      setState(() {
                        markers.clear();
                      });
                    }
                  )
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}
