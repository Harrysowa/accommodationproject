import 'package:flutter/material.dart';
import '../services/api_sevices.dart';
import 'chat_screen.dart';
import 'dart:convert';

class LandlordHome extends StatefulWidget {
  final int propertyId;
  final int landlordId;

  const LandlordHome({
    super.key,
    required this.propertyId,
    required this.landlordId,
    required propertyName,
  });

  @override
  State<LandlordHome> createState() => _LandlordHomeState();
}

class _LandlordHomeState extends State<LandlordHome> {
  List<Map<String, dynamic>> _tenants = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    fetchTenants();
  }

  Future<void> fetchTenants() async {
    try {
      final result = await ApiService.getTenantsWithPayments(widget.landlordId);
      if (result['success']) {
        setState(() {
          _tenants = result['data'];
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(result['message'])));
      }
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load tenants: $e')));
    }
  }

  Widget buildTenantCard(Map<String, dynamic> tenant) {
    final paymentsRaw = tenant['payments'];
    final List<dynamic> payments =
        paymentsRaw is String ? jsonDecode(paymentsRaw) : paymentsRaw;

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${tenant['name']} (Room: ${tenant['room_number']})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text('Phone: ${tenant['phone']}'),
            Text('Status: ${tenant['status']}'),
            const SizedBox(height: 6),
            const Text(
              'Last 3 Months Payments:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ...payments.isEmpty
                ? [const Text('No payments yet')]
                : List.generate(payments.length, (i) {
                  final p = payments[i];
                  return Text('• ${p['month']}: KES ${p['amount']}');
                }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Landlord Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => ChatScreen(
                        propertyId: widget.propertyId,
                        senderId: widget.landlordId,
                        senderRole: 'landlord',
                      ),
                ),
              );
            },
          ),
        ],
        backgroundColor: Colors.green,
      ),
      body:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : _tenants.isEmpty
              ? const Center(child: Text("No tenants found"))
              : ListView(
                padding: const EdgeInsets.all(16),
                children: _tenants.map(buildTenantCard).toList(),
              ),
    );
  }
}
