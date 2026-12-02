# Video Gallery — iOS

A simple SwiftUI video gallery for iPhone and iPad.

## Features
- Import up to 20 videos at a time from the iOS Photos library
- Two-column gallery with generated video thumbnails
- Search the imported gallery
- Play videos inside the app
- Delete imported copies from the app's gallery
- Videos are copied into the app's private Documents folder and remain there between launches

## Build an unsigned IPA with GitHub Actions (free tier)

1. Create a new **public or private** GitHub repository.
2. Upload the contents of this folder to the repository root (keep `.github/workflows/build-ipa.yml`).
3. Open the repository's **Actions** tab.
4. Select **Build unsigned IPA** and press **Run workflow**. A push to `main` also starts a build.
5. When the run completes, open it and download the `VideoGallery-unsigned-IPA` artifact.
6. Extract the artifact ZIP. It contains `VideoGallery-unsigned.ipa`.

The workflow uses a GitHub-hosted macOS runner and XcodeGen to create the Xcode project.

## Important: installation / signing

This workflow creates an **unsigned IPA**. It is not ready to install directly on an iPhone. Sign it with a valid Apple development certificate/profile, or use a sideloading workflow such as AltStore/Sideloadly with your Apple ID. Free Apple ID signing generally needs refreshing every 7 days. This is not an App Store-ready build.

## Local build
Requires macOS, Xcode, and XcodeGen:

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project VideoGallery.xcodeproj -scheme VideoGallery \
  -sdk iphoneos -configuration Release CODE_SIGNING_ALLOWED=NO build
```
