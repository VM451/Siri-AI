import AuthenticationServices
import Foundation

@MainActor
@Observable
final class AuthenticationViewModel {
    private static let userKey = "apple-user"
    private static let nameKey = "apple-name"

    private(set) var account: AppleAccount?
    var errorMessage: String?

    init() {
        if let identifier = KeychainStore.string(account: Self.userKey) {
            account = AppleAccount(userIdentifier: identifier, displayName: KeychainStore.string(account: Self.nameKey) ?? "Apple Account")
        }
    }

    func handle(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else { return }
            let components = [credential.fullName?.givenName, credential.fullName?.familyName].compactMap { $0 }.joined(separator: " ")
            let displayName = components.isEmpty ? "Apple Account" : components
            KeychainStore.save(credential.user, account: Self.userKey)
            KeychainStore.save(displayName, account: Self.nameKey)
            account = AppleAccount(userIdentifier: credential.user, displayName: displayName)
            errorMessage = nil
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }

    func signOut() {
        KeychainStore.delete(account: Self.userKey)
        KeychainStore.delete(account: Self.nameKey)
        account = nil
    }
}
