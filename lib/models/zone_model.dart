import 'package:cloud_firestore/cloud_firestore.dart';

class ZoneModel {
  List<GeoPoint>? area;
  bool? publish;
  double? latitude;
  String? name;
  String? id;
  double? longitude;

  ZoneModel(
      {this.area,
        this.publish,
        this.latitude,
        this.name,
        this.id,
        this.longitude});

  ZoneModel.fromJson(Map<String, dynamic> json) {
    // Parse area data
    if (json['area'] != null) {
      area = <GeoPoint>[];
      List<dynamic> areaList = json['area'];
      
      for (int i = 0; i < areaList.length; i++) {
        var v = areaList[i];
        
        if (v is GeoPoint) {
          area!.add(v);
        } else if (v is Map<String, dynamic>) {
          if (v.containsKey('value') && v['value'] is Map<String, dynamic>) {
            // Handle Firebase GeoPoint format
            Map<String, dynamic> value = v['value'];
            double latitude = (value['_latitude'] is num) ? 
                (value['_latitude'] as num).toDouble() : 0.0;
            double longitude = (value['_longitude'] is num) ? 
                (value['_longitude'] as num).toDouble() : 0.0;
            area!.add(GeoPoint(latitude, longitude));
          } else if (v.containsKey('latitude') && v.containsKey('longitude')) {
            // Handle direct latitude/longitude format
            double lat = (v['latitude'] is num) ? 
                (v['latitude'] as num).toDouble() : 0.0;
            double lng = (v['longitude'] is num) ? 
                (v['longitude'] as num).toDouble() : 0.0;
            area!.add(GeoPoint(lat, lng));
          }
        }
      }
    }

    publish = json['publish'];
    name = json['name'];
    id = json['id'];
    
    // Handle latitude conversion
    if (json['latitude'] != null) {
      if (json['latitude'] is num) {
        latitude = (json['latitude'] as num).toDouble();
      } else if (json['latitude'] is String) {
        latitude = double.tryParse(json['latitude']) ?? 0.0;
      } else {
        latitude = 0.0;
      }
    } else {
      latitude = 0.0;
    }
    
    // Handle longitude conversion
    if (json['longitude'] != null) {
      if (json['longitude'] is num) {
        longitude = (json['longitude'] as num).toDouble();
      } else if (json['longitude'] is String) {
        longitude = double.tryParse(json['longitude']) ?? 0.0;
      } else {
        longitude = 0.0;
      }
    } else {
      longitude = 0.0;
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (area != null) {
      data['area'] = area!.map((v) => v).toList();
    }
    data['publish'] = publish;
    data['latitude'] = latitude;
    data['name'] = name;
    data['id'] = id;
    data['longitude'] = longitude;
    return data;
  }
}
