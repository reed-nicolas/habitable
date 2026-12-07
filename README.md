# Habitable

Final Deliverable for Public Health 101 (Fall 2026) at the University of California, Berkeley.

- **Section 102, Group 6 - Sustainable Housing:** Ryan Alavi, Joyce Kwon, Yewon Lee, Sam Moujaes, and Nicolas Reed
- **Instructors:** Lauren van der Walt, PhD, MPH, MA, and Marlon Maus, MD, DrPH, FACS
- **Teaching assistant:** Joey Uzarski

## About the app

_Health grades for off-campus housing, and a place to report problems._

Habitable is an iPhone and iPad app for UC Berkeley students who rent off campus. It has two purposes:

- **Choose healthy housing.** Inspected buildings have a dated health grade (A, B, or C) from an ASUC Housing Commission inspection, and a separate value for rent label that compares the rent with similar units nearby, taking the grade into account. Three of the six grade categories relate to climate: energy and heating, smoke and heat readiness, and water.
- **Report problems.** The app drafts a repair letter that students send their landlord by email or message. If the landlord doesn't fix the problem, the student reports it to the Commission. Moderators add reports to the building's public history each month without the student's name, and the Commission follows up to confirm the fix.

<p align="center">
  <a href="https://reed-nicolas.github.io/habitable/media/tour.mp4"><img src="docs/media/tour-thumbnail.png" alt="Video tour of Habitable" width="300"></a>
</p>

> [!NOTE]
> Buildings, grades, rents, and reports in this version are illustrative, made for a class project. The proposed operator is the ASUC Housing Commission, a student body that acts independently of the University. No partnership is confirmed.

## Run it

You need a Mac with Xcode 27.

### In the simulator

1. Open `PH101SustainableHousing.xcodeproj`.
2. Choose the `PH101SustainableHousing` scheme and an iPhone or iPad simulator running iOS/iPadOS 26 or later.
3. Press Run.

### On your iPhone or iPad

Your device needs iOS/iPadOS 26 or later.

1. In Xcode, open Settings > Accounts and sign in with your Apple Account.
2. Connect your device to your Mac, unlock it, and tap Trust if asked.
3. Select the `PH101SustainableHousing` target, open Signing & Capabilities, and choose your Personal Team. If Xcode says the bundle identifier isn't available, change it to something unique, such as `com.yourname.habitable`.
4. Choose your device as the run destination and press Run.
5. If asked, turn on Developer Mode in Settings > Privacy & Security on the device, restart it, and confirm.
6. The first time, the app won't open until you trust it. On the device, open Settings > General > VPN & Device Management, tap your Apple Account under Developer App, and tap Trust.

### Tests

```sh
xcodebuild test -scheme PH101SustainableHousing -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen). Run `xcodegen generate` after changing that file.
