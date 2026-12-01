# Hisab — Shop Credit Tracker

<img src="assets/images/hisab_icon.png" width="96" align="right" />

Hisab is an Android app that helps small shop owners track the credit they give to customers: who owes what, what has been paid, and when to remind them.

Built with **Flutter** and **Firebase**.

## Features

- **Customers and balances.** Add customers, or import them from your contacts, and see each person's balance at a glance.
- **Credit and payments.** Record each credit sale and repayment with a full transaction history.
- **Dashboard.** See totals owed, money collected, and a filter that shows only customers in debt.
- **Receipts.** Generate online whatsapp receipts and share them, with offline support presence and PDF receipt.
- **Reminders.** Send customers a friendly message about their balance.
- **Multi-language.** Available in English, Amharic, Portuguese and more.
- **Multi-currency.** Your chosen currency is remembered.
- **Accounts.** Sign in with email or Google.
- **Free trial and subscription.** In-app payment through Flutterwave.
- **Admin panel and in-app support.** Help and FAQ screens, plus in-app updates.

## Tech stack

| Layer    | Tools |
|----------|-------|
| App      | Flutter (Dart), Provider |
| Backend  | Firebase Auth, Cloud Firestore, Cloud Functions (Node.js) |
| Other    | pdf / printing, share_plus, connectivity_plus, flutter_contacts |

## Project structure

```
lib/
  models/      data models
  screens/     auth, owner (dashboard, customers, transactions), admin, shared
  services/    Firebase, billing, reminders, local cache, updates, support
  utils/       app state, translations, theme, FAQ
  widgets/     shared UI components
functions/     Cloud Functions
firestore.rules
```

## Running it

```bash
flutter pub get
flutter run
```

To use your own Firebase project, run `flutterfire configure`. This replaces `lib/firebase_options.dart` and `android/app/google-services.json`.
