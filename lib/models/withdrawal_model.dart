import 'package:cloud_firestore/cloud_firestore.dart';

class WithdrawalModel {
  String? amount;
  String? adminNote;
  String? note;
  String? id;
  Timestamp? paidDate;
  String? paymentStatus;
  String? vendorID;
  String? driverID;
  String? withdrawMethod;
  String? orderId;
  String? userId;
  Map<String, dynamic>? worldpayData;
  Timestamp? date;
  String? status;
  String? currency;

  WithdrawalModel({
    this.amount, 
    this.adminNote, 
    this.note, 
    this.id, 
    this.paidDate,
    this.driverID,
    this.paymentStatus, 
    this.vendorID, 
    this.withdrawMethod,
    this.orderId,
    this.userId,
    this.worldpayData,
    this.date,
    this.status,
    this.currency,
  });

  WithdrawalModel.fromJson(Map<String, dynamic> json) {
    amount = json['amount'] == null ? "0.0" : json['amount'].toString();
    adminNote = json['adminNote'];
    note = json['note'];
    id = json['id'];
    paidDate = json['paidDate'];
    paymentStatus = json['paymentStatus'];
    vendorID = json['vendorID'];
    withdrawMethod = json['withdrawMethod'];
    driverID = json['driverID'];
    orderId = json['orderId'];
    userId = json['userId'];
    worldpayData = json['worldpayData'];
    date = json['date'];
    status = json['status'];
    currency = json['currency'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['amount'] = amount;
    data['adminNote'] = adminNote;
    data['note'] = note;
    data['id'] = id;
    data['paidDate'] = paidDate;
    data['paymentStatus'] = paymentStatus;
    data['vendorID'] = vendorID;
    data['driverID'] = driverID;
    data['withdrawMethod'] = withdrawMethod;
    data['orderId'] = orderId;
    data['userId'] = userId;
    data['worldpayData'] = worldpayData;
    data['date'] = date;
    data['status'] = status;
    data['currency'] = currency;
    return data;
  }
}
