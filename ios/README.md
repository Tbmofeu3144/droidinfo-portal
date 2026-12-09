DroidInfo for iPhone — SwiftUI project

Open DroidInfoIOS.xcodeproj in Xcode on a Mac to inspect or run the app.

GitHub Actions IPA build:
1. Put the contents of this folder at the root of a GitHub repository.
2. In the Apple Developer portal, create an App ID matching the bundle ID you will use, an Apple Distribution certificate, and an Ad Hoc provisioning profile that includes the iPhone UDIDs that may install the app.
3. Export the certificate as a password-protected .p12 file. Encode the .p12 and .mobileprovision files as Base64, then add these repository Actions secrets:
   BUILD_CERTIFICATE_BASE64, P12_PASSWORD, PROVISIONING_PROFILE_BASE64, KEYCHAIN_PASSWORD, APPLE_TEAM_ID, IOS_BUNDLE_ID.
4. Open Actions and run “Build signed iPhone IPA”. Download the DroidInfo-IPA artifact from the completed run.

Keep signing files and passwords in GitHub Secrets. Do not commit them to the repository.

The app reports data exposed to regular iOS apps: device identifier, iOS version, display, memory, storage, battery level/state, and sensor availability. iOS does not expose IMEI, serial number, battery health, or exact SoC model to third-party apps.

Minimum iOS version: 16.0.

