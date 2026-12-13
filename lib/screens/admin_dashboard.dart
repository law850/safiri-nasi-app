import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';
import '../widgets/ai_chat_button.dart';

class AdminDashboard extends StatelessWidget {
  final String adminName;
  const AdminDashboard({super.key, required this.adminName});

  // --- Assign Driver (Manual Override) ---
  Future<void> _assignDriver(String bookingId) async {
    await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
      'status': 'assigned',
      'driverId': 'MANUAL_ASSIGN',
      'driverName': 'Manually Assigned Driver',
    });
  }

  // --- Delete Booking Request ---
  Future<void> _deleteBooking(BuildContext context, String bookingId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Request?"),
        content: const Text("Are you sure you want to permanently delete this trip request?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('bookings').doc(bookingId).delete();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // --- Add Driver with Vehicle & Max Distance ---
  void _showAddDriverDialog(BuildContext context) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final vehicleController = TextEditingController();
    final distanceController = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text("Register New Driver"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: nameController, decoration: const InputDecoration(labelText: "Driver Name")),
                    const SizedBox(height: 10),
                    TextField(controller: emailController, decoration: const InputDecoration(labelText: "Email")),
                    const SizedBox(height: 10),
                    TextField(controller: passwordController, decoration: const InputDecoration(labelText: "Password"), obscureText: true),
                    const SizedBox(height: 10),
                    TextField(controller: vehicleController, decoration: const InputDecoration(labelText: "Vehicle Plate (e.g. KDA 123X)")),
                    const SizedBox(height: 10),
                    TextField(controller: distanceController, decoration: const InputDecoration(labelText: "Max Distance (Km)"), keyboardType: TextInputType.number),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                ElevatedButton(
                  onPressed: isLoading ? null : () async {
                    setState(() => isLoading = true);
                    try {
                      FirebaseApp secondaryApp = await Firebase.initializeApp(
                        name: 'SecondaryApp',
                        options: DefaultFirebaseOptions.currentPlatform,
                      );
                      
                      UserCredential cred = await FirebaseAuth.instanceFor(app: secondaryApp)
                          .createUserWithEmailAndPassword(
                        email: emailController.text.trim(),
                        password: passwordController.text.trim(),
                      );
                      
                      await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
                        'email': emailController.text.trim(),
                        'name': nameController.text.trim(),
                        'role': 'driver',
                        'vehiclePlate': vehicleController.text.trim(),
                        'maxDistance': double.tryParse(distanceController.text) ?? 100,
                      });

                      await secondaryApp.delete();

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Driver registered successfully!"), backgroundColor: Colors.green));
                      }
                    } catch (e) {
                      setState(() => isLoading = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent));
                    }
                  },
                  child: isLoading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white)) 
                    : const Text("Create"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- Edit User/Driver ---
  void _showEditDialog(BuildContext context, String docId, Map<String, dynamic> data) {
    final nameController = TextEditingController(text: data['name']);
    final emailController = TextEditingController(text: data['email']);
    final vehicleController = TextEditingController(text: data['vehiclePlate'] ?? '');
    final distanceController = TextEditingController(text: data['maxDistance']?.toString() ?? '');
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Edit ${data['role'].toString().toUpperCase()}"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: const InputDecoration(labelText: "Name")),
                TextField(controller: emailController, decoration: const InputDecoration(labelText: "Email")),
                if (data['role'] == 'driver') ...[
                  TextField(controller: vehicleController, decoration: const InputDecoration(labelText: "Vehicle Plate")),
                  TextField(controller: distanceController, decoration: const InputDecoration(labelText: "Max Distance (Km)"), keyboardType: TextInputType.number),
                ]
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                Map<String, dynamic> updates = {
                  'name': nameController.text.trim(),
                  'email': emailController.text.trim(),
                };
                if (data['role'] == 'driver') {
                  updates['vehiclePlate'] = vehicleController.text.trim();
                  updates['maxDistance'] = double.tryParse(distanceController.text) ?? 0;
                }
                
                await FirebaseFirestore.instance.collection('users').doc(docId).update(updates);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text("Save Changes"),
            ),
          ],
        );
      },
    );
  }

  // --- Delete User/Driver ---
  Future<void> _deleteUser(BuildContext context, String docId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Delete"),
        content: const Text("Are you sure you want to remove this account from the system?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('users').doc(docId).delete();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // --- The 3-Dot Menu Panel ---
  void _showAdminPanel(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DefaultTabController(
          length: 3,
          child: Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
                const SizedBox(height: 10),
                const TabBar(
                  labelColor: Colors.purple,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: Colors.purple,
                  tabs: [
                    Tab(text: "All Requests"),
                    Tab(text: "All Drivers"),
                    Tab(text: "All Users"),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildAllRequestsTab(context),
                      _buildUsersTab(context, role: 'driver'),
                      _buildUsersTab(context, role: 'user'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Admin Control", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text("Welcome, $adminName", style: const TextStyle(fontSize: 14, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () => _showAdminPanel(context),
          ),
          IconButton(
            icon: const Icon(Icons.logout), 
            onPressed: () => FirebaseAuth.instance.signOut()
          ),
        ],
      ),
      floatingActionButton: AIChatButton(role: 'admin', userName: adminName),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('status', isEqualTo: 'pending')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Error loading data"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          
          final bookings = snapshot.data!.docs;
          
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Pending Requests", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ElevatedButton.icon(
                      onPressed: () => _showAddDriverDialog(context),
                      icon: const Icon(Icons.add),
                      label: const Text("Add Driver"),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: bookings.isEmpty 
                ? const Center(child: Text("No pending bookings to assign."))
                : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: bookings.length,
                  itemBuilder: (context, index) {
                    final data = bookings[index].data() as Map<String, dynamic>;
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
                                Chip(label: Text(data['type'].toString().toUpperCase(), style: const TextStyle(fontSize: 12))),
                                Text("Ksh ${data['fare']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text("${data['from']} ➔ ${data['to']}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            Text("Distance: ${data['distanceKm']} km", style: const TextStyle(color: Colors.grey)),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _deleteBooking(context, bookings[index].id),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
                                  icon: const Icon(Icons.directions_bus),
                                  label: const Text("Assign Driver"),
                                  onPressed: () => _assignDriver(bookings[index].id),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- TAB 1: All Requests (Now with Delete) ---
  Widget _buildAllRequestsTab(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('bookings').orderBy('timestamp', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final bookings = snapshot.data!.docs;
        if (bookings.isEmpty) return const Center(child: Text("No requests found."));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final data = bookings[index].data() as Map<String, dynamic>;
            String status = data['status'] ?? 'pending';
            Color statusColor = status == 'delivered' ? Colors.green : (status == 'pending' ? Colors.orange : Colors.blue);

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text("${data['from']} ➔ ${data['to']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Distance: ${data['distanceKm']} km | Amount: Ksh ${data['fare']}"),
                    Text("User: ${data['userName'] ?? 'Unknown'}", style: const TextStyle(fontSize: 12)),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Chip(
                      label: Text(status.toUpperCase(), style: const TextStyle(fontSize: 10, color: Colors.white)),
                      backgroundColor: statusColor,
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteBooking(context, bookings[index].id),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- TABS 2 & 3: Users and Drivers (Fixing N/A display) ---
  Widget _buildUsersTab(BuildContext context, {required String role}) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: role).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final users = snapshot.data!.docs;
        if (users.isEmpty) return Center(child: Text("No ${role}s found."));

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final data = users[index].data() as Map<String, dynamic>;
            // Show "Edit to add" if vehicle/maxDistance is missing
            String subtitle = data['email'] ?? '';
            if (role == 'driver') {
              String vehicle = data['vehiclePlate'] ?? 'Edit to add vehicle';
              String maxDist = data['maxDistance'] != null ? "${data['maxDistance']} km" : 'Edit to add distance';
              subtitle = "Vehicle: $vehicle | Max: $maxDist";
            }

            return ListTile(
              leading: CircleAvatar(
                backgroundColor: role == 'driver' ? Colors.orange : Colors.blue,
                child: Icon(role == 'driver' ? Icons.directions_bus : Icons.person, color: Colors.white),
              ),
              title: Text(data['name'] ?? 'Unknown'),
              subtitle: Text(subtitle),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _showEditDialog(context, users[index].id, data)),
                  IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _deleteUser(context, users[index].id)),
                ],
              ),
            );
          },
        );
      },
    );
  }
}