import 'dart:convert';
import 'dart:async';
import 'package:driver/widget/osm_map/place_model.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class OSMMapController extends GetxController {
  final mapController = MapController();
  // Store only one picked place instead of multiple
  var pickedPlace = Rxn<PlaceModel>(); // Use Rxn to hold a nullable value
  var searchResults = [].obs;

  final mapCenter = LatLng(20.5937, 78.9629).obs;
  Timer? _reverseGeocodeDebounce;
  bool _suspendReverseGeocode = false;

  Future<void> searchPlace(String query) async {
    if (query.length < 3) {
      searchResults.clear();
      return;
    }

    final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=$query&format=json&addressdetails=1&limit=10');

    final response = await http.get(url, headers: {
      'User-Agent': 'FlutterMapApp/1.0 (menil.siddhiinfosoft@gmail.com)',
    });

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      searchResults.value = data;
    }
  }

  void selectSearchResult(Map<String, dynamic> place) {
    final lat = double.parse(place['lat']);
    final lon = double.parse(place['lon']);
    final address = place['display_name'];

    // Store only the selected place
    pickedPlace.value = PlaceModel(
      coordinates: LatLng(lat, lon),
      address: address,
    );

    _suspendReverseGeocode = true;
    mapCenter.value = LatLng(lat, lon);
    mapController.move(mapCenter.value, mapController.camera.zoom);
    Future.delayed(const Duration(milliseconds: 400), () {
      _suspendReverseGeocode = false;
    });
    searchResults.clear();
  }

  void addLatLngOnly(LatLng coords) async {
    final address = await getAddressFromLatLng(coords);
    pickedPlace.value = PlaceModel(coordinates: coords, address: address);
  }

  void onMapMoved(LatLng center) {
    mapCenter.value = center;
    if (_suspendReverseGeocode) {
      return;
    }

    _reverseGeocodeDebounce?.cancel();
    _reverseGeocodeDebounce = Timer(const Duration(milliseconds: 550), () async {
      final address = await getAddressFromLatLng(center);
      pickedPlace.value = PlaceModel(coordinates: center, address: address);
    });
  }

  Future<String> getAddressFromLatLng(LatLng coords) async {
    final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?lat=${coords.latitude}&lon=${coords.longitude}&format=json');

    final response = await http.get(url, headers: {
      'User-Agent': 'FlutterMapApp/1.0 (menil.siddhiinfosoft@gmail.com)',
    });

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['display_name'] ?? 'Unknown location';
    } else {
      return 'Unknown location';
    }
  }

  void clearAll() {
    pickedPlace.value = null; // Clear the selected place
  }

  @override
  void onClose() {
    _reverseGeocodeDebounce?.cancel();
    super.onClose();
  }
}
