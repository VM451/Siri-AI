import Foundation

struct UpdateManifest: Codable, Sendable, Equatable {
    let platform: String
    let channel: String
    let latestVersion: String
    let latestBuild: Int
    let minimumSupportedVersion: String
    let minimumSupportedBuild: Int
    let forceUpdate: Bool
    let updateURL: URL
    let message: String
    let expiresAt: Date?

    var hasValidShape: Bool {
        platform == "macos"
            && SemanticVersion(latestVersion) != nil
            && SemanticVersion(minimumSupportedVersion) != nil
            && latestBuild >= 0
            && minimumSupportedBuild >= 0
            && updateURL.scheme == "https"
    }
}
