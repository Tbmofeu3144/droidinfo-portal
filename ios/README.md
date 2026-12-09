DroidInfo for iPhone — SwiftUI project

Open `ios/DroidInfoIOS.xcodeproj` in Xcode on a Mac to inspect or run the app.

## Free personal installation

The workflow `Build free sideload IPA` builds an unsigned iPhone IPA without Apple signing secrets. After it completes, download the `DroidInfo-unsigned-IPA` artifact. The IPA is unsigned and must be sideloaded with a tool such as AltStore Classic/AltServer; it is not directly installable by opening the file. A free Apple ID can sign sideloaded apps for personal testing, but they expire after 7 days and must be refreshed. AltStore Classic allows up to 3 active sideloaded apps. AltServer must run on the same Windows PC or Mac when sideloading or refreshing.

## Paid Ad Hoc IPA

For an IPA signed for direct installation on registered devices, use the workflow `Build signed iPhone IPA`. In the Apple Developer portal, create an App ID matching the bundle ID, an Apple Distribution certificate, and an Ad Hoc provisioning profile that includes the iPhone UDIDs. Export the certificate as a password-protected `.p12` file. Encode the `.p12` and `.mobileprovision` files as Base64, then add these repository Actions secrets: `BUILD_CERTIFICATE_BASE64`, `P12_PASSWORD`, `PROVISIONING_PROFILE_BASE64`, `KEYCHAIN_PASSWORD`, `APPLE_TEAM_ID`, and `IOS_BUNDLE_ID`.

Keep signing files and passwords in GitHub Secrets. Do not commit them to the repository.

The app reports data exposed to regular iOS apps: device identifier, iOS version, display, memory, storage, battery level/state, and sensor availability. iOS does not expose IMEI, serial number, battery health, or exact SoC model to third-party apps.

Minimum iOS version: 16.0.