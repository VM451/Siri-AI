import Foundation

enum UpdateEvaluator {
    static func isUnsupported(installedVersion: String, installedBuild: Int, minimumVersion: String, minimumBuild: Int) -> Bool? {
        guard let installed = SemanticVersion(installedVersion), let minimum = SemanticVersion(minimumVersion) else { return nil }
        if installedBuild != minimumBuild { return installedBuild < minimumBuild }
        return installed < minimum
    }
}
