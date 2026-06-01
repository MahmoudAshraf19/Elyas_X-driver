class WorldpayModel {
  bool? isEnabled;
  bool? isLiveMode;
  bool? isWithdrawEnabled;
  String? merchantId;
  String? secretKey;

  WorldpayModel({
    this.isEnabled,
    this.isLiveMode,
    this.isWithdrawEnabled,
    this.merchantId,
    this.secretKey,
  });

  WorldpayModel.fromJson(Map<String, dynamic> json) {
    isEnabled = json['isEnabled'] ?? false;
    isLiveMode = json['isLiveMode'] ?? false;
    isWithdrawEnabled = json['isWithdrawEnabled'] ?? false;
    merchantId = json['merchantId'] ?? '';
    secretKey = json['secretKey'] ?? '';
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['isEnabled'] = isEnabled;
    data['isLiveMode'] = isLiveMode;
    data['isWithdrawEnabled'] = isWithdrawEnabled;
    data['merchantId'] = merchantId;
    data['secretKey'] = secretKey;
    return data;
  }
}
