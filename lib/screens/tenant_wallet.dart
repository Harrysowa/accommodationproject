import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_sevices.dart';

class WalletScreen extends StatefulWidget {
  final int tenantId;
  final int propertyId;
  final String tenantName;

  const WalletScreen({
    super.key,
    required this.tenantId,
    required this.propertyId,
    required this.tenantName,
  });

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  double walletBalance = 0.0;
  List<dynamic> paymentHistory = [];
  String tenantPhone = '';

  final TextEditingController _depositController = TextEditingController();
  final TextEditingController _payController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    initializeWallet();
  }

  Future<void> initializeWallet() async {
    final balance = await ApiService.getWalletBalance(widget.tenantId);
    final history = await ApiService.getTenantPayments(widget.tenantId);

    setState(() {
      walletBalance = balance;
      paymentHistory = history;
    });
  }

  Future<void> _deposit() async {
    final amount = double.tryParse(_depositController.text);
    if (amount == null || amount <= 0) return;

    final success = await ApiService.depositToWallet(widget.tenantId, amount);
    if (success) {
      _depositController.clear();
      final newBalance = await ApiService.getWalletBalance(widget.tenantId);
      setState(() => walletBalance = newBalance);
    }
  }

  Future<void> _pay(String method) async {
    final amount = double.tryParse(_payController.text);
    if (amount == null || amount <= 0) return;

    bool success = false;
    if (method == "Wallet") {
      success = await ApiService.payFromWallet(widget.tenantId, amount);
    } else if (method == "M-Pesa" && tenantPhone.isNotEmpty) {
      success = await ApiService.initiateMpesaPayment(
        widget.tenantId,
        tenantPhone,
        amount,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please enter a valid phone number")),
      );
      return;
    }

    if (success) {
      _payController.clear();
      final newBalance = await ApiService.getWalletBalance(widget.tenantId);
      final newHistory = await ApiService.getTenantPayments(widget.tenantId);
      setState(() {
        walletBalance = newBalance;
        paymentHistory = newHistory;
      });
    }
  }

  Widget buildPaymentCard(Map<String, dynamic> payment) {
    final formattedDate = DateFormat.yMMMEd().format(
      DateTime.parse(payment['date']),
    );
    return Card(
      color: Colors.grey[100],
      child: ListTile(
        title: Text(
          "Ksh ${payment['amount']} - ${payment['method'].toString().toUpperCase()}",
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(formattedDate),
        trailing: Icon(Icons.receipt_long),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Wallet"),
        backgroundColor: Colors.teal,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Welcome, ${widget.tenantName}"),
            const SizedBox(height: 10),
            Card(
              elevation: 2,
              color: Colors.teal.shade50,
              child: ListTile(
                title: const Text("Wallet Balance"),
                subtitle: Text("Ksh ${walletBalance.toStringAsFixed(2)}"),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: "Enter Phone Number for M-Pesa",
                border: OutlineInputBorder(),
              ),
              onChanged: (val) => tenantPhone = val,
            ),
            const Divider(height: 30),
            const Text("Deposit Funds"),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _depositController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Enter amount",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _deposit,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                  child: const Text("Deposit"),
                ),
              ],
            ),
            const SizedBox(height: 30),
            const Text("Pay Rent"),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _payController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Amount",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () => _pay("Wallet"),
                  child: const Text("Wallet"),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () => _pay("M-Pesa"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                  ),
                  child: const Text("M-Pesa"),
                ),
              ],
            ),
            const SizedBox(height: 30),
            const Text(
              "Recent Payments",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            ...paymentHistory.map((p) => buildPaymentCard(p)),
          ],
        ),
      ),
    );
  }
}
