import 'package:driver/constant/constant.dart';
import 'package:driver/models/order_model.dart';
import 'package:get/get.dart';

class OrderDetailsController extends GetxController {
  RxBool isLoading = true.obs;

  double _d(Object? v) => double.tryParse('${v ?? ''}') ?? 0.0;

  @override
  void onInit() {
    // TODO: implement onInit
    getArgument();
    super.onInit();
  }

  Rx<OrderModel> orderModel = OrderModel().obs;

  getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      orderModel.value = argumentData['orderModel'];
    }
    calculatePrice();
    update();
  }

  RxDouble subTotal = 0.0.obs;
  RxDouble specialDiscountAmount = 0.0.obs;
  RxDouble taxAmount = 0.0.obs;
  RxDouble totalAmount = 0.0.obs;

  calculatePrice() async {
    subTotal.value = 0.0;
    specialDiscountAmount.value = 0.0;
    taxAmount.value = 0.0;
    totalAmount.value = 0.0;

    final products = orderModel.value.products ?? [];
    for (var element in products) {
      final qty = _d(element.quantity);
      final extras = _d(element.extrasPrice);
      final price = _d(element.price);
      final discountPrice = _d(element.discountPrice);
      if (discountPrice <= 0) {
        subTotal.value = subTotal.value + (price * qty) + (extras * qty);
      } else {
        subTotal.value = subTotal.value + (discountPrice * qty) + (extras * qty);
      }
    }

    if (orderModel.value.specialDiscount != null &&
        orderModel.value.specialDiscount!['special_discount'] != null) {
      specialDiscountAmount.value =
          _d(orderModel.value.specialDiscount!['special_discount']);
    }

    final discount = _d(orderModel.value.discount);
    if (orderModel.value.taxSetting != null) {
      for (var element in orderModel.value.taxSetting!) {
        taxAmount.value = taxAmount.value +
            Constant.calculateTax(
                amount:
                    (subTotal.value - discount - specialDiscountAmount.value)
                        .toString(),
                taxModel: element);
      }
    }

    totalAmount.value =
        (subTotal.value - discount - specialDiscountAmount.value) +
            taxAmount.value +
            _d(orderModel.value.deliveryCharge) +
            _d(orderModel.value.tipAmount);

    isLoading.value = false;
  }
}
