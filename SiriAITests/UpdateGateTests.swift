import Foundation
import Testing
@testable import SiriAI

struct UpdateGateTests {
    @Test func unsupportedVersionIsBlocked() {
        #expect(UpdateEvaluator.isUnsupported(installedVersion: "1.0.0", installedBuild: 1, minimumVersion: "1.1.0", minimumBuild: 2) == true)
    }

    @Test func supportedVersionIsAllowed() {
        #expect(UpdateEvaluator.isUnsupported(installedVersion: "1.1.0", installedBuild: 2, minimumVersion: "1.1.0", minimumBuild: 2) == false)
    }


    @Test func newerVersionWithDifferentBuildIsNotBlocked() {
        #expect(UpdateEvaluator.isUnsupported(installedVersion: "1.2.0", installedBuild: 1, minimumVersion: "1.1.0", minimumBuild: 99) == false)
    }

    @Test func sameVersionLowerBuildIsBlocked() {
        #expect(UpdateEvaluator.isUnsupported(installedVersion: "1.1.0", installedBuild: 1, minimumVersion: "1.1.0", minimumBuild: 2) == true)
    }

    @Test func malformedVersionFailsValidation() {
        #expect(UpdateEvaluator.isUnsupported(installedVersion: "bad", installedBuild: 1, minimumVersion: "1.0", minimumBuild: 1) == nil)
    }

    @Test func versionComparisonHandlesDifferentLengths() {
        #expect(SemanticVersion("1.0")! < SemanticVersion("1.0.1")!)
    }

    @Test func unsupportedManifestProducesNonDismissibleBlockedState() throws {
        let manifest = UpdateManifest(
            platform: "macos",
            channel: "direct",
            latestVersion: "1.1.0",
            latestBuild: 2,
            minimumSupportedVersion: "1.1.0",
            minimumSupportedBuild: 2,
            forceUpdate: true,
            updateURL: try #require(URL(string: "https://github.com/VM451/Siri-AI/releases")),
            message: "Update required.",
            expiresAt: nil
        )
        #expect(UpdateGateService.evaluate(manifest: manifest, installedVersion: "1.0.0", installedBuild: 1) == .blocked(manifest))
    }
}
