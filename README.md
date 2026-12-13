# 🚌 Safiri Nasi - AI-Powered Travel & Parcel Logistics Platform

**Safiri Nasi** is a modern, full-stack logistics and travel application built with Flutter and Firebase. It is designed to streamline the process of booking passenger trips, sending parcels, and managing a fleet of vehicles. It features a fully automated driver assignment system and a smart AI assistant powered by Google Gemini.

*Developed by Lawrence & Simiyu's Tech Developers.*

🔗 **Live Web App:** [https://travel-parcel-app.web.app](https://travel-parcel-app.web.app)

---

## ✨ Key Features

### 👤 1. User Dashboard (Passengers & Senders)
*   **Book Trips or Send Parcels:** Users can easily book a seat or send a parcel by specifying the pickup and destination locations.
*   **Smart Fare Calculator:** Automatically calculates the fare based on distance (Ksh 60 per km).
*   **Auto-Assignment:** The system automatically scans the database for available drivers and assigns the best driver based on their maximum distance limit.
*   **Travel History:** A dedicated tab to view all past and current trips.
*   **PDF Receipts:** Once a trip is marked as "Delivered," users can generate and download a professional, branded PDF receipt.
*   **History Management:** Users can delete specific trips from their history.

### 🚚 2. Driver Dashboard
*   **Job Notifications:** Drivers receive an in-app notification when a new job is auto-assigned to them.
*   **Active Jobs:** View current assigned trips and update the status to `IN_TRANSIT` or `DELIVERED` in real-time.
*   **Trip History:** Access a log of all completed trips and earnings.
*   **History Management:** Drivers can delete old records from their history.

### 👑 3. Admin Dashboard (Fleet Management)
*   **Fleet Registration:** Admins can register new drivers by specifying their Name, Email, Vehicle Number Plate, and Maximum Distance Limit. (This uses a secure secondary Firebase app instance so the Admin is not logged out).
*   **Request Management:** View all system requests, assign pending trips manually, or delete problematic requests.
*   **User/Driver Management:** Full CRUD (Create, Read, Update, Delete) capabilities for all users and drivers. The Admin can edit profiles or delete accounts.
*   **3-Tab Analytics:** A hidden slide-up panel provides instant access to All Requests, All Drivers, and All Users.

### 🤖 4. Smart AI Assistant (Google Gemini)
*   **Context-Aware:** The AI knows exactly who is logged in (User, Driver, or Admin) and their name.
*   **Database Reading:** It reads the last 10 trips from the Firestore database to answer complex questions.
*   **Math & Summarization:** Users can ask, *"How much money have I made from my trips?"* and the AI will accurately sum up the fares and provide a natural language summary.

---

## 🛠️ Tech Stack & Architecture

*   **Frontend:** Flutter (Dart) - Compiled for Web (PWA). Fully responsive and mobile-friendly.
*   **Backend (BaaS):** Firebase
    *   **Firebase Authentication:** Secure Email/Password login and password reset functionality.
    *   **Cloud Firestore:** Real-time NoSQL database for storing bookings, users, and driver data.
    *   **Firebase App Check:** Secured using reCAPTCHA v3 and Debug tokens to prevent API abuse.
*   **AI Integration:** Firebase AI Logic / Google Gemini (`gemini-3.5-flash-lite`).
*   **PDF Generation:** `pdf` and `printing` packages.
*   **Hosting:** Firebase Hosting.

---

## 🗄️ Database Structure (Firestore)

### `users` Collection
Stores all accounts (Admins, Drivers, Users).
*   `name` (String): Full name.
*   `email` (String): User's email.
*   `role` (String): `admin`, `driver`, or `user`.
*   `vehiclePlate` (String): (Drivers only) e.g., KDA 123X.
*   `maxDistance` (Number): (Drivers only) Max distance the driver can travel.

### `bookings` Collection
Stores all trip and parcel requests.
*   `userId` (String): UID of the user who booked.
*   `userName` (String): Name of the user.
*   `driverId` (String): UID of the assigned driver.
*   `driverName` (String): Name of the assigned driver.
*   `vehiclePlate` (String): Vehicle assigned to the trip.
*   `type` (String): `passenger` or `parcel`.
*   `from` (String): Pickup location.
*   `to` (String): Destination.
*   `distanceKm` (Number): Distance in kilometers.
*   `fare` (Number): Total cost (Distance * 60).
*   `status` (String): `pending`, `assigned`, `in_transit`, `delivered`.
*   `paymentStatus` (String): `unpaid`, `paid`.
*   `timestamp` (Timestamp): Time of booking.

---

## 🚀 How to Run Locally

If you want to clone this repository and run it on your own machine:
1. **Clone the repository:**
   ```bash
   git clone https://github.com/law850/safiri-nasi-app.git

2. **Navigate into the project:**

    *   `cd safiri-nasi-app`

3. **Install dependencies**

    *   `flutter pub get`
  
5. **Connect to your own Firebase project**
     (Since the original firebase_options.dart was removed for security, you must generate your own).
    *   `flutterfire configure`
  
6. **Run the app:**
   *   `flutter run -d chrome`
  


## 🚀 🔒 Security Notes
*   **API keys :** and **firebase_options.dart** are excluded via **.gitignore** to prevent unauthorized access.
*   **Firestore Security Rules ensure that users can only read/write their own data, while Admins have full access.**.




 ## **Built with ❤️ by Lawrence & Simiyu's Tech Developers.**
