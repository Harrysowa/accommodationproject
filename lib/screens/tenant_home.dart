import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_sevices.dart';
import 'chat_screen.dart';
import 'tenant_wallet.dart';

class TenantHome extends StatefulWidget {
  final int propertyId;
  final int tenantId;
  final String tenantName;

  const TenantHome({
    super.key,
    required this.propertyId,
    required this.tenantId,
    required this.tenantName,
  });

  @override
  _TenantHomePageState createState() => _TenantHomePageState();
}

class _TenantHomePageState extends State<TenantHome> {
  List<dynamic> payments = [];
  String tenantPhone = '';

  @override
  void initState() {
    super.initState();
    fetchPayments();
  }

  Future<void> fetchPayments() async {
    try {
      final data = await ApiService.getTenantPayments(widget.tenantId);
      setState(() {
        payments = data;
      });
    } catch (e) {
      print("Error fetching payments: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load payments: $e')));
    }
  }

  Future<void> payWithMpesa() async {
    TextEditingController amountController = TextEditingController();

    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text("Pay with M-Pesa"),
            content: TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Enter Amount",
                prefixIcon: Icon(Icons.money),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () async {
                  final amount = double.tryParse(amountController.text);
                  if (amount != null && amount > 0) {
                    Navigator.pop(ctx);
                    final success = await ApiService.initiateMpesaPayment(
                      widget.tenantId,
                      tenantPhone,
                      amount,
                    );
                    if (success) fetchPayments();
                  }
                },
                child: const Text("Pay"),
              ),
            ],
          ),
    );
  }

  Future<void> payWithWallet() async {
    TextEditingController amountController = TextEditingController();

    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text("Pay from Wallet"),
            content: TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Enter Amount",
                prefixIcon: Icon(Icons.account_balance_wallet),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () async {
                  final amount = double.tryParse(amountController.text);
                  if (amount != null && amount > 0) {
                    Navigator.pop(ctx);
                    final success = await ApiService.payFromWallet(
                      widget.tenantId,
                      amount,
                    );
                    if (success) fetchPayments();
                  }
                },
                child: const Text("Pay"),
              ),
            ],
          ),
    );
  }

  Widget buildPaymentRow(Map<String, dynamic> payment) {
    final formattedDate = DateFormat.yMMMEd().format(
      DateTime.parse(payment['date']),
    );
    return Card(
      color: Colors.grey[100],
      elevation: 2,
      child: ListTile(
        leading: const Icon(Icons.receipt_long),
        title: Text(
          "Ksh ${payment['amount']} - ${payment['method']?.toString().toUpperCase() ?? 'UNKNOWN'}",
        ),
        subtitle: Text(formattedDate),
        trailing: IconButton(
          icon: const Icon(Icons.download),
          onPressed: () {
            ApiService.downloadReceipt(payment);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F5E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: const Text("Tenant Home"),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (_) => WalletScreen(
                        tenantId: widget.tenantId,
                        propertyId: widget.propertyId,
                        tenantName: widget.tenantName,
                      ),
                ),
              );
            }
          ),
          IconButton(
            icon: const Icon(Icons.chat),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (_) => ChatScreen(
                        propertyId: widget.propertyId,
                        senderId: widget.tenantId,
                        senderRole: 'tenant',
                      ),
                ),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Welcome, ${widget.tenantName}!",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            const Text(
              "Recent Payments",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Expanded(
              child:
                  payments.isEmpty
                      ? const Center(child: Text("No payments found."))
                      : ListView(
                        children:
                            payments.map((p) => buildPaymentRow(p)).toList(),
                      ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        color: Colors.green[700],
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.green[800],
                ),
                onPressed: payWithMpesa,
                icon: const Icon(Icons.phone_android),
                label: const Text("M-Pesa"),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.green[800],
                ),
                onPressed: payWithWallet,
                icon: const Icon(Icons.account_balance_wallet),
                label: const Text("Wallet"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
