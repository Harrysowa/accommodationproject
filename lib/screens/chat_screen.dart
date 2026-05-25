import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ChatScreen extends StatefulWidget {
  final int propertyId;
  final int senderId;
  final String senderRole;

  const ChatScreen({
    super.key,
    required this.propertyId,
    required this.senderId,
    required this.senderRole,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<dynamic> _messages = [];
  final TextEditingController _controller = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    fetchMessages();
  }

  Future<void> fetchMessages() async {
    final url = Uri.parse("http://10.0.2.2:5000/api/chat/${widget.propertyId}");

    try {
      final response = await http.get(url);
      final data = json.decode(response.body);
      if (data['success']) {
        setState(() {
          _messages = data['messages'];
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      print("Error fetching messages: $e");
      setState(() => _loading = false);
    }
  }

  Future<void> sendMessage() async {
    if (_controller.text.trim().isEmpty) return;

    final url = Uri.parse("http://10.0.2.2:5000/api/chat/");
    final body = {
      'property_id': widget.propertyId,
      'sender_id': widget.senderId,
      'sender_role': widget.senderRole,
      'message': _controller.text.trim(),
    };

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );

      final data = json.decode(response.body);
      if (data['success']) {
        _controller.clear();
        fetchMessages(); // Refresh messages
      }
    } catch (e) {
      print("Error sending message: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Chat Room"),
        backgroundColor: Colors.green,
      ),
      body: Column(
        children: [
          Expanded(
            child:
                _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        return ListTile(
                          title: Row(
                            children: [
                              Text(
                                msg['sender_name'] ?? 'Unknown',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      msg['sender_role'] == 'landlord'
                                          ? Colors.green[800]
                                          : Colors.blue[800],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '(${msg['sender_role']})',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                          subtitle: Text(msg['message']),
                          trailing: Text(
                            msg['timestamp'].toString().substring(0, 16),
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      },
                    ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: "Enter message",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: sendMessage,
                  color: Colors.green,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
