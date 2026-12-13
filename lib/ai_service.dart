import 'package:firebase_ai/firebase_ai.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AIService {
  // Standard initialization for firebase_ai v5.x
  final FirebaseAI _ai = FirebaseAI.googleAI(); 

  // Original function (kept for single booking lookups)
  Future<String> askAboutParcel(
    String userQuestion, 
    String bookingId, {
    String role = 'user', 
    String userName = 'User'
  }) async {
    try {
      DocumentSnapshot booking = await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .get();
          
      String context = "No specific booking found.";
      if (booking.exists) {
        var data = booking.data() as Map<String, dynamic>;
        context = """
        Booking Details:
        - Route: From ${data['from']} to ${data['to']}
        - Type: ${data['type']}
        - Current Status: ${data['status']}
        - Driver Assigned: ${data['driverId'] ?? 'Not assigned yet'}
        - Fare: Ksh ${data['fare']}
        """;
      }

      final model = _ai.generativeModel(model: 'gemini-3.5-flash-lite');
      final response = await model.generateContent([
        Content.text(
          "You are a helpful and polite customer service assistant for a Kenyan travel and parcel company. "
          "You are currently speaking to $userName, whose role in the system is: $role. "
          "Use the following tracking data to answer the user's question. Keep your answer brief and natural.\n\n"
          "Tracking Data:\n$context\n\n"
          "User Question: $userQuestion"
        )
      ]);

      return response.text ?? "I couldn't generate a response at this time.";
      
    } catch (e) {
      print("AI Error: $e");
      return "Sorry, I am having trouble right now. Error: $e";
    }
  }

  // NEW function (added to handle the list of trips)
  Future<String> askWithContext(
    String userQuestion, 
    String tripContext, {
    String role = 'user', 
    String userName = 'User'
  }) async {
    try {
      final model = _ai.generativeModel(model: 'gemini-3.5-flash-lite');
      
      final response = await model.generateContent([
        Content.text(
          "You are a helpful and polite customer service assistant for a Kenyan travel and parcel company (Safiri Nasi). "
          "You are currently speaking to $userName, whose role is: $role. "
          "Here is the recent history of trips from the database:\n\n"
          "$tripContext\n\n"
          "Use this data to answer the user's question accurately. If they ask for totals, calculate it. If they ask for a list, summarize it. Keep your answer brief, natural, and helpful.\n\n"
          "User Question: $userQuestion"
        )
      ]);

      return response.text ?? "I couldn't generate a response at this time.";
    } catch (e) {
      print("AI Error: $e");
      return "Sorry, I am having trouble right now. Error: $e";
    }
  }
}