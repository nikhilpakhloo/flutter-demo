
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Razorpay razorpay;

  final String keyId = 'rzp_test_UEZ0zdmtlboKgq';

  @override
  void initState() {
    super.initState();

    razorpay = Razorpay();

    razorpay.on(
      Razorpay.EVENT_PAYMENT_SUCCESS,
      paymentSuccess,
    );

    razorpay.on(
      Razorpay.EVENT_PAYMENT_ERROR,
      paymentError,
    );

    razorpay.on(
      Razorpay.EVENT_EXTERNAL_WALLET,
      externalWallet,
    );
  }

  // Open Razorpay Checkout
  void openPayment() {
    var options = {
      'key': keyId,
      'amount': 50000, // ₹500 (amount in paise)
      'currency': 'INR',
      'name': 'Flutter Demo',
      'description': 'Shopping Payment',
      'prefill': {
        'contact': '9876543210',
        'email': 'test@example.com',
      },
      'theme': {
        'color': '#1ED760',
      },
    };

    try {
      razorpay.open(options);
    } catch (e) {
      debugPrint('Payment Error: $e');
    }
  }

  // Payment Success
  void paymentSuccess(PaymentSuccessResponse response) {
    debugPrint('Payment Successful');
    debugPrint('Payment ID: ${response.paymentId}');
    debugPrint('Order ID: ${response.orderId}');
    debugPrint('Signature: ${response.signature}');

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Payment Successful!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  // Payment Failed
  void paymentError(PaymentFailureResponse response) {
    debugPrint('Payment Failed');
    debugPrint('Code: ${response.code}');
    debugPrint('Message: ${response.message}');

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          response.message ?? 'Payment Failed',
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  // External Wallet
  void externalWallet(ExternalWalletResponse response) {
    debugPrint('External Wallet: ${response.walletName}');

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Wallet: ${response.walletName ?? 'Unknown'}',
        ),
      ),
    );
  }

  @override
  void dispose() {
    razorpay.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Razorpay Payment'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.shopping_bag_outlined,
                size: 80,
              ),

              const SizedBox(height: 20),

              const Text(
                'Flutter Demo',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Total Amount: ₹500',
                style: TextStyle(fontSize: 18),
              ),

              const SizedBox(height: 30),

              ElevatedButton.icon(
                onPressed: openPayment,
                icon: const Icon(Icons.payment),
                label: const Text('Pay ₹500'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
