# TTFL Store — Flutter Android app

This branch contains the native Flutter Android replacement. The original Expo client remains preserved on the repository's main branch while the Flutter replacement is validated. The Flutter project is at the repository root.

## Requirements

- Flutter stable SDK (Dart 3.5 or newer)
- Android Studio or Android SDK command-line tools
- Android SDK platform tools and a configured Android device/emulator
- Java 17

## Build on Windows

1. Install Flutter and Android Studio.
2. Extract this repository ZIP.
3. Open the extracted folder in PowerShell or File Explorer.
4. Run build_android.bat (or run build_android.ps1 from PowerShell).

The script creates the Android platform scaffolding if it is missing, resolves packages, generates the launcher icon from the existing TTFL Store app icon, runs static analysis and tests, and builds a release APK.

APK output: build/app/outputs/flutter-apk/app-release.apk

## API

The app uses the existing TTFL Store backend. The default API origin is:
https://ttfl-store-backend-af5u.onrender.com

To override it for a build, pass:
--dart-define=TTFL_API_URL=https://your-api-origin

Do not place Paystack secret keys in this app. Checkout is initialized and verified by the existing TTFL Store backend. The app only opens the backend-provided Paystack checkout URL and checks the existing backend payment-status endpoint.

## Accuracy policy

- Product, category, vendor, price, stock, order and campaign content must come from the TTFL Store API.
- Do not add demo products, fabricated prices, fabricated stores, fake reviews, or decorative placeholder business content.
- Use the existing TTFL Store brand assets and Lucide icon family. Missing product photography is represented by a neutral image-state icon, not invented imagery.
- Payment is not considered successful until the backend reports the order as paid.


## Scope

- Notifications are intentionally deferred.
- The Flutter app reuses the existing product, cart, order, address, authentication and Paystack backend contracts; it does not create a second marketplace or payment system.
- CI validates the release APK on Linux and runs the exact Windows batch build on a Windows runner.
