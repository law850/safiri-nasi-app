import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../ai_service.dart';

class AIChatButton extends StatelessWidget {
  final String role;
  final String userName;

  const AIChatButton({
    super.key, 
    required this.role, 
    required this.userName, 
  });

  void _showAIChatDialog(BuildContext context) {
    final TextEditingController _chatController = TextEditingController();
    String _aiResponse = "";
    bool _isTyping = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.auto_awesome, color: Colors.blue),
                  SizedBox(width: 8),
                  Text("AI Assistant"),
                ],
              ),
              content: SizedBox(
                width: 450, // Slightly wider to read long answers
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("Hello $userName, how can I help you today?"),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _chatController,
                      decoration: const InputDecoration(hintText: "Type your question..."),
                    ),
                    const SizedBox(height: 16),
                    if (_isTyping) const LinearProgressIndicator(),
                    if (_aiResponse.isNotEmpty)
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxHeight: 300),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        // Allow scrolling in case the AI writes a long list
                        child: SingleChildScrollView(
                          child: Text(_aiResponse),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
                ElevatedButton(
                  onPressed: () async {
                    if (_chatController.text.isEmpty) return;
                    setState(() { _isTyping = true; _aiResponse = ""; });

                    // 1. Fetch the last 10 trips for context
                    List<String> tripDetailsList = [];
                    try {
                      final userId = FirebaseAuth.instance.currentUser?.uid;
                      QuerySnapshot bookingSnapshot;

                      if (role == 'driver') {
                        bookingSnapshot = await FirebaseFirestore.instance
                            .collection('bookings')
                            .where('driverId', isEqualTo: userId)
                            .get();
                      } else if (role == 'user') {
                        bookingSnapshot = await FirebaseFirestore.instance
                            .collection('bookings')
                            .where('userId', isEqualTo: userId)
                            .get();
                      } else {
                        bookingSnapshot = await FirebaseFirestore.instance
                            .collection('bookings')
                            .get();
                      }

                      if (bookingSnapshot.docs.isNotEmpty) {
                        var docs = bookingSnapshot.docs;
                        // Sort in Dart to get the latest ones first
                        docs.sort((a, b) {
                          var dataA = a.data() as Map<String, dynamic>;
                          var dataB = b.data() as Map<String, dynamic>;
                          Timestamp? timeA = dataA['timestamp'] ?? dataA['lastUpdate'];
                          Timestamp? timeB = dataB['timestamp'] ?? dataB['lastUpdate'];
                          if (timeA == null && timeB == null) return 0;
                          if (timeA == null) return 1;
                          if (timeB == null) return -1;
                          return timeB.compareTo(timeA); 
                        });

                        // Get only the top 10 to prevent overloading the AI
                        var recentDocs = docs.take(10);
                        for (var doc in recentDocs) {
                          var data = doc.data() as Map<String, dynamic>;
                          tripDetailsList.add(
                            "Trip: ${data['from']} to ${data['to']} | Status: ${data['status']} | Fare: Ksh ${data['fare']} | Driver: ${data['driverName'] ?? 'None'}"
                          );
                        }
                      }
                    } catch (e) {
                      print("Error fetching dynamic booking: $e");
                    }

                    String contextData = tripDetailsList.isEmpty 
                        ? "No trips found." 
                        : tripDetailsList.join("\n");

                    // 2. Ask the AI using the bulk data
                    String reply = await AIService().askWithContext(
                      _chatController.text, 
                      contextData,
                      role: role, 
                      userName: userName
                    );
                    
                    setState(() { _isTyping = false; _aiResponse = reply; });
                  },
                  child: const Text("Ask AI"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () => _showAIChatDialog(context),
      backgroundColor: const Color(0xFF3B82F6),
      icon: const Icon(Icons.chat_bubble_outline),
      label: const Text("Ask AI"),
    );
  }
}