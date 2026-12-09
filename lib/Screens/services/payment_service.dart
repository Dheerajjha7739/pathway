import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:flutter/material.dart';

class PaymentService {
  late Razorpay _razorpay;

  PaymentService() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  void openCheckout({
    required double amount, // in rupees
    required String courseTitle,
    required String userEmail,
    required String userName,
    required String userPhone,
  }) {
    var options = {
      'key': 'rzp_test_RtuWFWfcMSEgcS', // Get from Razorpay dashboard
      'amount': (amount * 100).toInt(), // amount in paise
      'name': 'Pathway',
      'description': 'Payment for $courseTitle',
      'prefill': {
        'contact': userPhone,
        'email': userEmail,
        'name': userName,
      },
      'theme': {'color': '#416FDF'},
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Error: $e');
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    // Payment successful - enroll user
    print("Payment Successful: ${response.paymentId}");
    // Call your enrollment logic here
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    print("Payment Error: ${response.code} - ${response.message}");
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    print("External Wallet: ${response.walletName}");
  }

  void dispose() {
    _razorpay.clear();
  }
}