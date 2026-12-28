# TakasMobil

[![Tests](https://github.com/Dzdrgl/TakasMobil/actions/workflows/tests.yml/badge.svg)](https://github.com/Dzdrgl/TakasMobil/actions/workflows/tests.yml)

TakasMobil is an iOS app for swapping second-hand items. Users publish listings with a photo, offer one of their own listings in exchange for someone else's, and chat to agree on the details. *Takas* is Turkish for "swap", and the app's interface is in Turkish.

Built with **Swift**, **SwiftUI** and **Firebase**.

## Features

- **Accounts:** sign up with your name and city, add a photo if you like, confirm your email, sign in, and reset your password by email
- **Listings:** add up to five photos from the camera or library, preview before publishing, browse a two-column feed, and edit or delete your own listings
- **Match suggestions:** choose the categories you want in return and see the listings that fit yours
- **Swap offers:** offer one of your listings for another; the receiver can accept or reject, and the sender can cancel
- **Live updates:** incoming and outgoing offers update in real time
- **Messaging:** real-time one-to-one chat, started from a listing or a profile
- **Search:** find listings by text, category and city, ignoring case and Turkish characters, or people by name
- **Favorites:** like listings and view them in one place
- **Profile:** edit your name, city and photo; others see only your first name, surname initial, email badge, completed swaps and listings
- **Safety:** report listings or users, and block people so neither side can message or send offers
- **Account deletion:** remove your account together with your profile, listings, photos and sent messages

## How swap offers work

1. The sender opens a listing and picks one of their own listings to offer.
2. The offer is stored as `pending` in the `tradeOffers` collection. The document ID is built from the two listing IDs, so the same offer cannot be pending twice.
3. The receiver accepts or rejects it, or the sender cancels it. Only pending offers can change.
4. Accepting an offer updates the offer and both listings in a single Firestore transaction. The transaction first checks that both listings still exist and have not been traded, so a listing cannot be swapped twice.

## How suggestions work

A listing is suggested when its category is one its potential partner wants. Results are ranked in this order:

1. **Mutual matches**, where each owner wants the other's category, come before owners who stated no preference.
2. Listings in the same city come first within each group.
3. Newer listings break ties.

Listings whose owner wants something else are left out, and each listing appears once, paired with your best fit. The logic is in [`ListingMatcher.swift`](TakasMobil00/Models/ListingMatcher.swift).

## Performance

- **Startup:** the saved profile is shown from the local cache first, then refreshed from the server.
- **Paging:** the feed loads 20 listings at a time, and favorites and suggestions query only the listings they need.
- **Photos:** they are resized before upload, decoded off the main thread and kept in a size-limited memory cache.
- **Shared requests:** rows that need the same profile or photo wait for a single download.

## Security

The rules in [`firebase/`](firebase) enforce the swap flow on the server, so it does not rely on the app alone:

- Profiles never contain an email address.
- Users can only publish, edit, delete and like as themselves, and cannot like their own listings.
- A profile can show the verified badge only after its email address is confirmed.
- Only the receiver can accept an offer, and a listing can only be marked as traded as part of an accepted offer.
- Photos are limited in size, cannot be replaced, and can only be deleted by their owner.
- Conversations are readable only by the two people in them.
- Blocked users cannot message each other or send offers, and reports can only be read in the Firebase console.

## Tests

GitHub Actions runs both suites on every pull request and on pushes to `main`. It also builds the app and launches it in the simulator.

**Unit tests** cover the app logic that does not depend on Firebase. They run on macOS or Linux without Xcode:

```bash
swift test
```

**Security rules tests** run against the Firebase emulators and need Node.js 24.12+ and Java 25+:

```bash
cd firebase
npm ci
npm test
```

## Tech stack

| Area | Technology |
| --- | --- |
| UI | SwiftUI, with PhotosPicker for choosing photos |
| Authentication | Firebase Authentication |
| Database | Cloud Firestore (snapshot listeners, batched writes, transactions) |
| Photos | Resized on the device and stored in Firestore, so no paid plan is needed |
| Dependencies | Swift Package Manager |

## Project structure

```
TakasMobil00/
├── App/          App entry point and root view
├── Core/         Screens: Authentication, Home, Trade, Chat, Profile, Search, UploadPost, TabBar
├── Models/       PostModel, ListingFilter, ListingMatcher, TradeOffer, User, Chat, Message
├── Services/     Firebase access: auth, posts, trades, chat, photos
├── Extensions/   Helpers for dates, dictionaries and image compression
└── Style/        Shared styles, stored images and the photo picker
firebase/         Security rules and their tests
Tests/            Unit tests
```

## Getting started

**Requirements:** Xcode 26.2 or later, an iOS 16.0+ device or simulator, and a Firebase project.

1. Clone the repository:

   ```bash
   git clone https://github.com/Dzdrgl/TakasMobil.git
   cd TakasMobil
   ```

2. In the [Firebase console](https://console.firebase.google.com), add an iOS app with the project's bundle identifier. Enable **Email/Password** sign-in and **Cloud Firestore**. The free Spark plan is enough.
3. Download `GoogleService-Info.plist` and place it in the repository root. Git ignores this file.
4. Deploy the security rules:

   ```bash
   cd firebase
   npm ci
   npx firebase deploy --only firestore:rules --project <your-project-id>
   ```

5. Open `TakasMobil00.xcodeproj` and run the app. Xcode downloads Firebase the first time.

## Screenshots

<img width="240" alt="Login screen" src="https://github.com/Dzdrgl/TakasMobil/assets/65073963/43c615dd-e6f4-4333-84f5-6dcc84fa2a9b"> <img width="240" alt="Password reset screen" src="https://github.com/Dzdrgl/TakasMobil/assets/65073963/d6199388-4a7e-45af-a12a-1d495550f61c"> <img width="240" alt="Sign-up validation" src="https://github.com/Dzdrgl/TakasMobil/assets/65073963/fd10e234-ea4d-4358-9ea0-90ffc604d5a3">

## License

See [LICENSE](LICENSE).
