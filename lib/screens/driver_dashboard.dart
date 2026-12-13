import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/ai_chat_button.dart';

class DriverDashboard extends StatefulWidget {
  final String driverName;
  const DriverDashboard({super.key, required this.driverName});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  int _currentIndex = 0;
  
  final String _driverId = FirebaseAuth.instance.currentUser!.uid;

  // Notification Popup Logic
  void _showJobNotification(String route) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.notifications_active, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text("New Job Assigned: $route")),
          ],
        ),
        backgroundColor: Colors.orange.shade800,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _updateStatus(String bookingId, String newStatus) async {
    await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
      'status': newStatus,
      'lastUpdate': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _deleteHistory(String bookingId) async {
    await FirebaseFirestore.instance.collection('bookings').doc(bookingId).delete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.orange.shade800,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Driver Dashboard", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text("Welcome, ${widget.driverName}", style: const TextStyle(fontSize: 14, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: () => FirebaseAuth.instance.signOut()),
        ],
      ),
      floatingActionButton: AIChatButton(role: 'driver', userName: widget.driverName),
      body: _currentIndex == 0 
          ? _buildActiveJobs() 
          : _buildTripHistory(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.work), label: "Active Jobs"),
          NavigationDestination(icon: Icon(Icons.history), label: "Trip History"),
        ],
      ),
    );
  }

  // --- TAB 1: ACTIVE JOBS ---
  Widget _buildActiveJobs() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('driverId', isEqualTo: _driverId) 
          .where('status', whereIn: ['assigned', 'in_transit'])
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("Error loading data"));
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        
        final bookings = snapshot.data!.docs;
        
        if (bookings.isEmpty) {
          return const Center(child: Text("No active jobs assigned to you right now."));
        }

        // Show notification popup if there's an assigned job
        if (bookings.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            var data = bookings.first.data() as Map<String, dynamic>;
            if (data['status'] == 'assigned') {
               _showJobNotification("${data['from']} to ${data['to']}");
            }
          });
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final booking = bookings[index];
            final data = booking.data() as Map<String, dynamic>;
            
            String parcelInfo = "";
            if (data['type'] == 'parcel' && data['parcelDetails'] != null) {
              parcelInfo = "📦 Parcel: ${data['parcelDetails']['description']}";
            }

            return Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Chip(label: Text(data['status'].toString().toUpperCase(), style: const TextStyle(fontSize: 12))),
                        Text("Ksh ${data['fare']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text("${data['from']} ➔ ${data['to']}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    if (parcelInfo.isNotEmpty) Text(parcelInfo, style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.bold)),
                    Text("Distance: ${data['distanceKm']} km", style: const TextStyle(color: Colors.grey)),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (data['status'] == 'assigned')
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                            icon: const Icon(Icons.play_arrow),
                            label: const Text("Start Trip"),
                            onPressed: () => _updateStatus(booking.id, 'in_transit'),
                          ),
                        if (data['status'] == 'in_transit')
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                            icon: const Icon(Icons.check),
                            label: const Text("Mark Delivered"),
                            onPressed: () => _updateStatus(booking.id, 'delivered'),
                          ),
                      ],
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- TAB 2: TRIP HISTORY (Fixed Index Issue) ---
  Widget _buildTripHistory() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('driverId', isEqualTo: _driverId)
          .where('status', isEqualTo: 'delivered') // Only show completed trips
          // REMOVED .orderBy('lastUpdate', descending: true) TO AVOID INDEX ERROR
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        
        final bookings = snapshot.data!.docs;
        
        // SORT IN FLUTTER INSTEAD OF FIRESTORE
        bookings.sort((a, b) {
          var dataA = a.data() as Map<String, dynamic>;
          var dataB = b.data() as Map<String, dynamic>;
          Timestamp? timeA = dataA['lastUpdate'];
          Timestamp? timeB = dataB['lastUpdate'];
          
          if (timeA == null && timeB == null) return 0;
          if (timeA == null) return 1;
          if (timeB == null) return -1;
          
          return timeB.compareTo(timeA); 
        });

        if (bookings.isEmpty) {
          return const Center(child: Text("You have no completed trips yet."));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final booking = bookings[index];
            final data = booking.data() as Map<String, dynamic>;

            return Card(
              elevation: 1,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text("${data['from']} ➔ ${data['to']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text("Ksh ${data['fare']} | ${data['distanceKm']} km"),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text("Delete Record?"),
                        content: const Text("This will remove this trip from your history permanently."),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                          TextButton(
                            onPressed: () {
                              _deleteHistory(booking.id);
                              Navigator.pop(context);
                            },
                            child: const Text("Delete", style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}