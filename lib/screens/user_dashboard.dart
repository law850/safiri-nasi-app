import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../widgets/ai_chat_button.dart';

class UserDashboard extends StatefulWidget {
  final String userName;
  const UserDashboard({super.key, required this.userName});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Safiri Nasi", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text("Welcome, ${widget.userName}", style: const TextStyle(fontSize: 14, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: () => FirebaseAuth.instance.signOut()),
        ],
      ),
      floatingActionButton: AIChatButton(role: 'user', userName: widget.userName),
      body: _currentIndex == 0 
          ? _buildBookingForm() 
          : _buildTravelHistory(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.add_box), label: "Book Trip"),
          NavigationDestination(icon: Icon(Icons.history), label: "Travel History"),
        ],
      ),
    );
  }

  // --- TAB 1: BOOKING FORM ---
  Widget _buildBookingForm() {
    final _fromController = TextEditingController();
    final _toController = TextEditingController();
    final _kmController = TextEditingController();
    final _parcelDescController = TextEditingController();
    bool _isParcel = false;
    double _fare = 0.0;
    bool _isLoading = false;

    return StatefulBuilder(
      builder: (context, setState) {
        void _calculateFare(String value) {
          double km = double.tryParse(value) ?? 0.0;
          setState(() => _fare = km * 60);
        }

        Future<void> _submitBooking() async {
          if (_fromController.text.isEmpty || _toController.text.isEmpty || _kmController.text.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields")));
            return;
          }

          setState(() => _isLoading = true);
          double distance = double.parse(_kmController.text);

          try {
            String assignedDriverId = 'pending';
            String assignedDriverName = 'Pending Assignment';
            String assignedVehicle = 'N/A';

            QuerySnapshot drivers = await FirebaseFirestore.instance
                .collection('users')
                .where('role', isEqualTo: 'driver')
                .get();

            for (var doc in drivers.docs) {
              var data = doc.data() as Map<String, dynamic>;
              double maxDist = (data['maxDistance'] ?? 0).toDouble();
              if (maxDist >= distance) {
                assignedDriverId = doc.id;
                assignedDriverName = data['name'];
                assignedVehicle = data['vehiclePlate'] ?? 'N/A';
                break;
              }
            }

            await FirebaseFirestore.instance.collection('bookings').add({
              'userId': FirebaseAuth.instance.currentUser?.uid,
              'userName': widget.userName,
              'type': _isParcel ? 'parcel' : 'passenger',
              'from': _fromController.text,
              'to': _toController.text,
              'distanceKm': distance,
              'fare': _fare,
              'status': assignedDriverId == 'pending' ? 'pending' : 'assigned',
              'driverId': assignedDriverId,
              'driverName': assignedDriverName,
              'vehiclePlate': assignedVehicle,
              'paymentStatus': 'unpaid',
              'parcelDetails': _isParcel ? {'description': _parcelDescController.text} : null,
              'timestamp': FieldValue.serverTimestamp(),
            });

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(assignedDriverId == 'pending' ? "Booking created. Waiting for driver." : "Driver Auto-Assigned!"),
                backgroundColor: Colors.green
              ));
              _fromController.clear(); _toController.clear(); _kmController.clear(); _parcelDescController.clear();
              setState(() { _fare = 0.0; _isParcel = false; });
            }
          } catch (e) {
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent));
          } finally {
            if (mounted) setState(() => _isLoading = false);
          }
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text("Are you sending a parcel?", style: TextStyle(fontWeight: FontWeight.bold)),
                        value: _isParcel,
                        onChanged: (val) => setState(() => _isParcel = val),
                      ),
                      const Divider(),
                      if (_isParcel) ...[
                        TextField(controller: _parcelDescController, decoration: const InputDecoration(labelText: "Parcel Description", prefixIcon: Icon(Icons.inventory))),
                        const SizedBox(height: 16),
                      ],
                      TextField(controller: _fromController, decoration: const InputDecoration(labelText: "From", prefixIcon: Icon(Icons.location_on))),
                      const SizedBox(height: 16),
                      TextField(controller: _toController, decoration: const InputDecoration(labelText: "To", prefixIcon: Icon(Icons.flag))),
                      const SizedBox(height: 16),
                      TextField(controller: _kmController, decoration: const InputDecoration(labelText: "Distance (Km)", prefixIcon: Icon(Icons.speed)), keyboardType: TextInputType.number, onChanged: _calculateFare),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Total Fare:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            Text("Ksh ${_fare.toStringAsFixed(2)}", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green.shade800)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _submitBooking,
                          child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("Confirm Booking"),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // --- TAB 2: TRAVEL HISTORY WITH PDF RECEIPT & DELETE ---
  Widget _buildTravelHistory() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('userId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final bookings = snapshot.data!.docs;
        
        // Sort in Flutter to avoid Firebase Index requirement
        bookings.sort((a, b) {
          var dataA = a.data() as Map<String, dynamic>;
          var dataB = b.data() as Map<String, dynamic>;
          Timestamp? timeA = dataA['timestamp'];
          Timestamp? timeB = dataB['timestamp'];
          
          if (timeA == null && timeB == null) return 0;
          if (timeA == null) return 1;
          if (timeB == null) return -1;
          
          return timeB.compareTo(timeA); 
        });

        if (bookings.isEmpty) return const Center(child: Text("No travel history yet."));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final data = bookings[index].data() as Map<String, dynamic>;
            String status = data['status'] ?? 'pending';
            Color statusColor = status == 'delivered' ? Colors.green : (status == 'pending' ? Colors.orange : Colors.blue);

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Chip(label: Text(status.toUpperCase(), style: const TextStyle(fontSize: 10, color: Colors.white)), backgroundColor: statusColor),
                        Row(
                          children: [
                            Text("Ksh ${data['fare']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 18)),
                            const SizedBox(width: 8),
                            // DELETE BUTTON
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: () => _deleteBooking(context, bookings[index].id),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text("${data['from']} ➔ ${data['to']}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const Divider(),
                    Text("Driver: ${data['driverName'] ?? 'Pending'}", style: const TextStyle(fontWeight: FontWeight.w500)),
                    Text("Vehicle: ${data['vehiclePlate'] ?? 'N/A'}", style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 12),
                    
                    // PAY & RECEIPT BUTTON
                    if (data['paymentStatus'] == 'unpaid' && status == 'delivered')
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                          icon: const Icon(Icons.payment),
                          label: const Text("Pay & Download Receipt"),
                          onPressed: () async {
                            await FirebaseFirestore.instance.collection('bookings').doc(bookings[index].id).update({
                              'paymentStatus': 'paid',
                            });
                            await _generateProfessionalReceipt(data);
                          },
                        ),
                      ),
                    if (data['paymentStatus'] == 'paid')
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green, size: 20),
                          SizedBox(width: 8),
                          Text("Paid", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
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

  // --- DELETE BOOKING FUNCTION ---
  Future<void> _deleteBooking(BuildContext context, String bookingId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete History?"),
        content: const Text("Are you sure you want to remove this trip from your history?"),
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

  // --- PROFESSIONAL PDF RECEIPT GENERATOR ---
  Future<void> _generateProfessionalReceipt(Map<String, dynamic> data) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text("SAFIRI NASI", style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                      pw.Text("Company", style: const pw.TextStyle(fontSize: 16, color: PdfColors.grey)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text("OFFICIAL RECEIPT", style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
                      pw.Text("Date: ${DateTime.now().toString().split(' ')[0]}"),
                      pw.Text("Receipt No: #${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}"),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Divider(thickness: 2, color: PdfColors.blue900),
              pw.SizedBox(height: 20),

              pw.Text("Billed To:", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              pw.Text(widget.userName, style: const pw.TextStyle(fontSize: 18)),
              pw.SizedBox(height: 30),

              pw.Text("Trip Details", style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(1),
                  1: const pw.FlexColumnWidth(2),
                },
                children: [
                  pw.TableRow(children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("From", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(data['from'])),
                  ]),
                  pw.TableRow(children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("To", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(data['to'])),
                  ]),
                  pw.TableRow(children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("Distance", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("${data['distanceKm']} km")),
                  ]),
                  pw.TableRow(children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("Driver", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(data['driverName'])),
                  ]),
                  pw.TableRow(children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("Vehicle", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(data['vehiclePlate'])),
                  ]),
                ],
              ),
              pw.SizedBox(height: 30),

              pw.Container(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text("Total Amount:", style: const pw.TextStyle(fontSize: 16)),
                    pw.Text("Ksh ${data['fare']}", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.green800)),
                  ],
                ),
              ),
              pw.SizedBox(height: 40),
              pw.Divider(),
              
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text("Thank you for choosing Safiri Nasi!", style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700)),
                    pw.SizedBox(height: 10),
                    pw.Text("Developed by Lawrence & Simiyu's Tech", style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }
}