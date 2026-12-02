import Foundation

enum UpdateEvaluator {
    static func isUnsupported(installedVersion: String, installedBuild: Int, minimumVersion: String, minimumBuild: Int) -> Bool? {
        guard let installed = SemanticVersion(installedVersion), let minimum = SemanticVersion(minimumVersion) else { return nil }
        if installed < minimum { return true }
        if minimum < installed { return false }
        return installedBuild < minimumBuild
    }
}
