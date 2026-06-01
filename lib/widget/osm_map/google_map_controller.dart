import 'dart:convert';

import 'package:driver/constant/constant.dart';
import 'package:driver/utils/utils.dart';
import 'package:driver/widget/osm_map/place_model.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' as latlong;

class GoogleMapPickerController extends GetxController {
  // Store only one picked place instead of multiple
  var pickedPlace = Rxn<PlaceModel>(); // Use Rxn to hold a nullable value
  var searchResults = [].obs;

  Future<void> searchPlace(String query) async {
    if (query.length < 3) {
      searchResults.clear();
      return;
    }

    final url = Uri.parse('https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$query&key=${Constant.mapAPIKey}&components=country:eg');

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status'] == 'OK') {
        searchResults.value = data['predictions'];
      }
    }
  }

  Future<void> selectSearchResult(Map<String, dynamic> place) async {
    final placeId = place['place_id'];
    final url = Uri.parse('https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=${Constant.mapAPIKey}');

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status'] == 'OK') {
        final location = data['result']['geometry']['location'];
        final lat = location['lat'];
        final lng = location['lng'];
        final address = data['result']['formatted_address'];

        pickedPlace.value = PlaceModel(
          coordinates: latlong.LatLng(lat, lng),
          address: address,
        );
        searchResults.clear();
      }
    }
  }

  void addLatLngOnly(LatLng coords) async {
    final address = await _getAddressFromLatLng(coords);
    pickedPlace.value = PlaceModel(coordinates: latlong.LatLng(coords.latitude, coords.longitude), address: address);
  }

  Future<String> _getAddressFromLatLng(LatLng coords) async {
    final url = Uri.parse('https://maps.googleapis.com/maps/api/geocode/json?latlng=${coords.latitude},${coords.longitude}&key=${Constant.mapAPIKey}');

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status'] == 'OK' && data['results'].isNotEmpty) {
        return data['results'][0]['formatted_address'] ?? 'Unknown location';
      }
    }
    return 'Unknown location';
  }

  void clearAll() {
    pickedPlace.value = null; // Clear the selected place
  }

  @override
  void onInit() {
    // TODO: implement onInit
    super.onInit();
    getCurrentLocation();
  }

  void getCurrentLocation() async {
    final Position? location = await Utils.getCurrentLocation();
    addLatLngOnly(LatLng(location?.latitude ?? 0.0, location?.longitude ?? 0.0));
  }
}
