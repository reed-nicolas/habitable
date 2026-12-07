import SwiftUI
import UIKit

/// Screen spec 0.2: the urgency chip, always with its word.
struct UrgencyBadge: View {
    let tier: UrgencyTier

    var body: some View {
        HStack(spacing: Design.Space.xxs) {
            Image(systemName: symbol)
                .accessibilityHidden(true)
            Text(tier.shortTitle)
        }
        .font(.hhCaption.weight(.semibold))
        .foregroundStyle(ink)
        .padding(.horizontal, Design.Space.xs)
        .padding(.vertical, Design.Space.xxs)
        .background(fill, in: .capsule)
        .fixedSize()
    }

    private var symbol: String {
        switch tier.id {
        case .emergency: "exclamationmark.triangle.fill"
        case .urgent: "exclamationmark.circle.fill"
        case .routine: "wrench.and.screwdriver"
        }
    }

    private var ink: Color {
        switch tier.id {
        case .emergency: .onGrade
        case .urgent: .statusCaution
        case .routine: .ink
        }
    }

    private var fill: Color {
        switch tier.id {
        case .emergency: .statusCritical
        case .urgent: .cautionTint
        case .routine: .neutralFill
        }
    }
}

/// The chip beside the rest of the tier title: "Urgent" then "Notify management now".
struct TierHeadline: View {
    let tier: UrgencyTier
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Design.Space.xs))
            : AnyLayout(HStackLayout(spacing: Design.Space.xs))
        layout { content }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tier.title)
        .accessibilityIdentifier("report.guidance.tier")
    }

    @ViewBuilder private var content: some View {
        UrgencyBadge(tier: tier)
        Text(headline)
            .font(.hhHeadline)
            .foregroundStyle(.ink)
    }

    /// The catalog title reads "Urgent · notify management now"; the chip already says "Urgent".
    private var headline: String {
        guard let action = tier.title.split(separator: " · ").last, action != Substring(tier.title) else { return tier.title }
        return action.prefix(1).uppercased() + action.dropFirst()
    }
}

/// Style guide 9: the not-dismissible banner at the top of R1.
struct EmergencyBanner: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Design.Space.s))
            : AnyLayout(HStackLayout(spacing: Design.Space.s))
        layout {
            message
            CallButton(number: "911", title: "Call 911")
                .accessibilityIdentifier("report.call911")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("report.emergencySteps")
    }

    private var message: some View {
        Label {
            Text("**Smell gas, see fire or sparks, or someone can't breathe?** Leave and call 911.")
                .font(.hhSubheadline)
                .foregroundStyle(.ink)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.statusCritical)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A crimson capsule that opens the call directly; iOS confirms it.
struct CallButton: View {
    let number: String
    let title: String
    var fillsWidth = false

    var body: some View {
        Link(destination: URL(string: "tel:\(number)")!) {
            Text(title)
                .font(.hhHeadline)
                .foregroundStyle(.onGrade)
                .padding(.horizontal, Design.Space.m)
                .frame(maxWidth: fillsWidth ? .infinity : nil,
                       minHeight: fillsWidth ? Design.Size.prominentButtonHeight : Design.Size.minHit)
                .background(.statusCritical, in: .capsule)
                .fixedSize(horizontal: !fillsWidth, vertical: false)
        }
    }
}

/// Screen spec 0.2: copies plain text, then reads "Copied" for 2 seconds.
struct CopyButton: View {
    let text: () -> String
    @State private var copied = false

    var body: some View {
        Button {
            UIPasteboard.general.string = text()
            copied = true
            AccessibilityNotification.Announcement("Copied").post()
        } label: {
            Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                .font(.hhHeadline)
                .frame(maxWidth: .infinity, minHeight: Design.Size.prominentButtonHeight)
                .contentTransition(.opacity)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .task(id: copied) {
            guard copied else { return }
            try? await Task.sleep(for: .seconds(2))
            copied = false
        }
    }
}

/// A full-width bordered capsule, the secondary action beside the one prominent button.
struct SecondaryButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    init(_ title: String, systemImage: String, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.hhHeadline)
                .frame(maxWidth: .infinity, minHeight: Design.Size.prominentButtonHeight)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
    }
}

extension ReportSteps {
    static let sentLine = "Sent to the ASUC Housing Commission."
}

extension AppModel {
    /// The current time, or noon on the fixed demo day so captures show that date.
    var now: Date {
        CalendarDate(.now) == today ? .now : today.date
    }
}
