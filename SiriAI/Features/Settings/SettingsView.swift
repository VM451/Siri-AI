import AuthenticationServices
import SwiftUI

struct SettingsView: View {
    @State private var authentication = AuthenticationViewModel()

    var body: some View {
        Form {
            Section("Account") {
                if let account = authentication.account {
                    LabeledContent("Signed in", value: account.displayName)
                    Button("Sign Out", role: .destructive, action: authentication.signOut)
                } else {
                    SignInWithAppleButton(.signIn) { request in
                        request.requestedScopes = [.fullName, .email]
                    } onCompletion: { result in
                        authentication.handle(result)
                    }
                    .signInWithAppleButtonStyle(.black)
                    .frame(height: AppSizes.heightStandard)
                }
            }
            Section("Apple Intelligence") {
                LabeledContent("Routing", value: "Automatic")
                Text("Siri AI uses the on-device Foundation Model when possible and Private Cloud Compute for larger or more complex requests.")
                    .font(AppFonts.caption)
                    .foregroundStyle(.secondary)
            }
            Section("iCloud") {
                LabeledContent("Conversation sync", value: "CloudKit private database")
                Text("Conversations remain end-to-end associated with your Apple Account and are never sent to a third-party backend.")
                    .font(AppFonts.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: AppSizes.settingsWidth)
    }
}
