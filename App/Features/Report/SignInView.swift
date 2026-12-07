import SwiftUI

/// S15 Sign in with CalNet as a sheet, from the My Reports account menu.
struct SignInView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SignInContent(
            message: nil,
            onContinue: {
                model.signIn()
                dismiss()
            },
            onNotNow: dismiss.callAsFunction
        )
        .tint(.accent)
        .presentationDetents([.medium, .large])
    }
}

/// S15 pushed inside the report sheet at "Send report": signing in sends the report and shows R4.
struct FlowSignInView: View {
    @Environment(AppModel.self) private var model
    @Environment(ReportFlow.self) private var flow

    var body: some View {
        SignInContent(
            message: "Sign in to send your report.",
            onContinue: {
                guard model.signIn() == .sendReport else { return }
                let depth = flow.path.count
                Task {
                    // On failure, go back to R3 only if this screen is still on top.
                    if await !flow.send(using: model), depth > 0, flow.path.count == depth { flow.path.removeLast() }
                }
            },
            onNotNow: {
                model.cancelSignIn()
                flow.path.removeLast()
            }
        )
        .disabled(flow.isSending)
        .navigationBarBackButtonHidden(flow.isSending)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            if model.pendingAfterSignIn == .sendReport { model.cancelSignIn() }
        }
    }
}

/// There's no password field: "Continue with CalNet" signs in directly (data spec 10.1).
private struct SignInContent: View {
    let message: String?
    let onContinue: () -> Void
    let onNotNow: () -> Void
    @State private var signedIn = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Design.Space.m) {
                Image(systemName: "person.crop.circle")
                    .font(.system(.largeTitle))
                    .foregroundStyle(.accent)
                    .accessibilityHidden(true)
                Text("Sign in with CalNet")
                    .font(.hhTitle)
                    .foregroundStyle(.ink)
                    .accessibilityAddTraits(.isHeader)
                if let message {
                    Text(message)
                        .font(.hhBody)
                        .foregroundStyle(.inkSecondary)
                }
                PrimaryButton("Continue with CalNet") {
                    signedIn = true
                    onContinue()
                }
                .accessibilityIdentifier("signIn.continue")
                .padding(.top, Design.Space.s)
                Button("Not now", action: onNotNow)
                    .font(.hhHeadline)
                    .frame(maxWidth: .infinity, minHeight: Design.Size.minHit)
                    .accessibilityIdentifier("signIn.notNow")
            }
            .padding(Design.Space.l)
            .frame(maxWidth: Design.Size.readingWidth)
            .frame(maxWidth: .infinity)
        }
        .background(.groupedBackground)
        .sensoryFeedback(.success, trigger: signedIn)
    }
}
