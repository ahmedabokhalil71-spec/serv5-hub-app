class CheckInRequestModel {
  const CheckInRequestModel({
    required this.deviceId,
    required this.latitude,
    required this.longitude,
    this.wifiSsid,
    this.wifiBssid,
  });

  final String deviceId;
  final double latitude;
  final double longitude;
  final String? wifiSsid;
  final String? wifiBssid;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'device_id': deviceId,
    'latitude': latitude,
    'longitude': longitude,
    'wifi_ssid': wifiSsid,
    'wifi_bssid': wifiBssid,
  };

  Map<String, dynamic> toCheckOutJson() => toJson();
}
