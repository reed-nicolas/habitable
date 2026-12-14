# Habitable

Final Deliverable for Public Health 101 (Fall 2026) at the University of California, Berkeley.

- **Section 102, Group 6 - Sustainable Housing:** Ryan Alavi, Joyce Kwon, Yewon Lee, Sam Moujaes, and Nicolas Reed
- **Instructors:** Lauren van der Walt, PhD, MPH, MA, and Marlon Maus, MD, DrPH, FACS
- **Teaching assistant:** Joey Uzarski

## About the app

_Health grades for off-campus housing, and a place to report problems._

Habitable is an iPhone and iPad app for UC Berkeley students who rent off campus. It has two purposes:

- **Choose healthy housing.** Buildings with a qualifying inspection have a dated health grade (A, B, or C) from an ASUC Housing Commission inspection, and, when available, a separate value for rent label that compares the rent with similar units nearby, taking the grade into account. Three of the six grade categories relate to climate: energy and heating, smoke and heat readiness, and water.
- **Report problems.** The app drafts a repair letter that students send their landlord by email or message. If the landlord doesn't fix the problem, the student can report it to the Commission or ask the City to inspect. In the proposed service, moderators would add reports to the building's public history each month without the student's name, owners could reply, and the Commission would follow up to confirm the fix. The app shows these stages with sample data.

<p align="center">
  <a href="https://reed-nicolas.github.io/habitable/media/tour.mp4"><img src="docs/media/tour-thumbnail.png" alt="Video tour of Habitable" width="300"></a>
</p>

<details>
<summary>What the video shows</summary>

- **0:00** Opening Habitable from the iPhone Home Screen
- **0:02** Home
- **0:09** Browse, the map, sorting, and buildings with a C grade, a critical finding, and no grade yet
- **0:30** Filters and Compare
- **0:45** A building's grade, saving a favorite, and a Commission reinspection request
- **0:53** How this works and sources
- **1:06** Value for rent, category scores, a finding, and student reports with the owner's reply
- **1:21** Reporting no heat and writing the landlord letter
- **1:39** Sending the report to the Housing Commission
- **1:54** A City inspection request
- **2:03** My Reports
- **2:13** Who to contact and Health risks at home
- **2:26** About, contact, and For landlords
- **2:40** Dark mode

</details>

Screenshots of the main screens, including iPad and dark mode, are in [docs/media/screenshots](https://github.com/reed-nicolas/habitable/tree/main/docs/media/screenshots).

> [!NOTE]
> Buildings, grades, rents, and reports in this version are illustrative, made for a class project. The proposed operator is the ASUC Housing Commission, a student group that acts independently of the University. No partnership is confirmed.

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
