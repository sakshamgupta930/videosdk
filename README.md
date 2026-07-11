# ConnectNow - Video Calling App

ConnectNow is a production-structured, interview-friendly Flutter application built for real-time video calling. It leverages Clean Architecture, Firebase (Anonymous Authentication, Cloud Firestore), WebRTC (`flutter_webrtc`), and Riverpod for state management.

---

## Project Setup

### Prerequisites
- Flutter SDK (latest stable)
- Android Studio / VS Code with Dart & Flutter extensions
- A Firebase project

### Setup Steps
1. **Clone the repository** and navigate to the project directory:
   ```bash
   cd ConnectNow
   ```
2. **Fetch dependencies**:
   ```bash
   flutter pub get
   ```
3. **Run the application**:
   ```bash
   flutter run
   ```

---

## Firebase Setup

1. Create a Firebase project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable **Anonymous Authentication** in the Firebase Authentication settings.
3. Enable **Cloud Firestore** and select a server location.
4. Download and add the configuration files for your platform(s):
   - **Android**: Place `google-services.json` inside the `android/app/` folder.
   - **iOS**: Place `GoogleService-Info.plist` inside the `ios/Runner/` folder.
5. Alternatively, initialize Firebase using FlutterFire CLI:
   ```bash
   flutterfire configure
   ```
   This will automatically configure options inside the `lib/core/services/firebase_options.dart` file.

---

## Architecture & Folder Structure

ConnectNow is built following a clean architecture to separate concerns, ensure testability, and decouple features from external UI libraries.

### Folder Structure
```
lib/
├── core/
│   ├── constants/       # Global constants (colors, margins, configuration)
│   ├── utils/           # Utility extension methods, date/time formatters
│   └── services/        # Third-party and platform wrapper classes (Firebase, WebRTC)
└── features/
    ├── authentication/  # Sign-in & username registration
    ├── home/            # User list & lobby interface
    ├── call/            # Video calling preview, connection flow, and signaling
    ├── chat/            # Live text messaging overlay
    └── presence/        # Real-time state synchronizations (online/offline status)
        ├── data/
        │   ├── datasources/
        │   ├── models/
        │   └── repositories/
        ├── domain/
        │   ├── entities/
        │   ├── repositories/
        │   └── usecases/
        └── presentation/
            ├── providers/
            ├── screens/
            └── widgets/
```

---

## Firestore Collections & Schema

### `users`
Documents are indexed by the user's `uid`:
```json
{
  "uid": "USER_ID",
  "name": "Display Name",
  "isOnline": true,
  "lastSeen": "Timestamp"
}
```

### `calls`
Documents are created dynamically per calling session:
```json
{
  "callerId": "USER_ID_1",
  "receiverId": "USER_ID_2",
  "status": "calling | connecting | connected | declined | ended | failed",
  "offer": {
    "sdp": "SDP_STRING...",
    "type": "offer"
  },
  "answer": {
    "sdp": "SDP_STRING...",
    "type": "answer"
  },
  "createdAt": "Timestamp",
  "endedAt": "Timestamp",
  "callerCandidates": [
    {
      "candidate": "candidate:...",
      "sdpMid": "0",
      "sdpMLineIndex": 0
    }
  ],
  "receiverCandidates": []
}
```

#### `calls/{callId}/messages` (Subcollection)
Real-time text chat messages created inside the calls document:
```json
{
  "senderId": "USER_ID",
  "text": "Hello World!",
  "sentAt": "Timestamp"
}
```

---

## How Signalling Works

WebRTC needs a signaling mechanism to let clients exchange session configuration (SDP) and connection routing information (ICE Candidates). ConnectNow uses Firestore as a serverless signaling channel:
1. **Initiation (Offer)**: The caller creates a local peer connection, generates an SDP Offer, saves it into a new Firestore `calls` document, and sets the call status to `calling`.
2. **Detection**: The receiver listens to Firestore `calls` where `receiverId` matches their UID and status is `calling`. The Incoming Call Screen is automatically shown.
3. **Acceptance (Answer)**: When accepting, the receiver retrieves the caller's SDP Offer, creates an SDP Answer, updates the Firestore document with the Answer, and sets the status to `connecting`.
4. **ICE Candidate Exchange**: Both clients listen to updates on the call document (`callerCandidates` and `receiverCandidates`). As they discover routing paths, they push them into Firestore, and the other peer adds them to their RTCPeerConnection.
5. **Connection**: Once WebRTC handshakes and ICE options succeed, a peer-to-peer media stream connects directly, changing the status to `connected`.

---

## How Presence Works

To maintain a real-time list of who is online or offline:
- **Online**: When the app initializes or transitions back to the foreground, it updates `isOnline = true` in the user's Firestore document.
- **Offline**: We listen to app lifecycle changes using Flutter's `WidgetsBindingObserver`. When the app goes to the background, is paused, or is detached, it updates `isOnline = false` and sets `lastSeen = FieldValue.serverTimestamp()`.
- **Lobby Sync**: The Home/Lobby Screen listens to Firestore snapshots on the `users` collection to display live updates without requiring manual polling.

---

## Testing

Run tests locally using the following command:
```bash
flutter test
```
The test suite validates:
- **Call State Transitions**: Test `CallState` modifications and transitions.
- **Firestore Model Serialization**: Validate conversions from model classes to Firestore maps and vice versa.
- **Signalling Parser**: Confirm formatting correctness of SDP structures and WebRTC credentials.

---

## Production Improvements

For a production deployment, the following improvements are recommended:
1. **TURN Server**: STUN servers resolve public IP addresses, but fail in symmetric NAT networks (e.g., enterprise firewalls or mobile carriers). A dedicated TURN server (e.g., coturn hosted on AWS or Twilio Network Traversal) acts as a media relay to guarantee 100% call connection rates.
2. **Security Rules**: Enforce Firestore Security Rules to restrict unauthorized reading or editing of other users' calls, messages, and presence.
3. **Push Notifications**: When a user's app is terminated or in background sleep, WebRTC streams cannot keep persistent connections. Integrating Firebase Cloud Messages (FCM) or Apple Push Notification service (APNs) sends system-level alerts to wake the app and accept incoming calls.
4. **Scalability**: For group calling or low-bandwidth optimization, transition WebRTC connections from peer-to-peer (Mesh) to a Media Server architecture (SFU/MCU) such as LiveKit, Janus, or Mediasoup.
