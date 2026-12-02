import AppKit
import Foundation

enum UpdateGateState: Equatable, Sendable {
    case checking
    case current
    case blocked(UpdateManifest)
    case unavailable(String)
}

@MainActor
@Observable
final class UpdateGateService {
    static let manifestURL = URL(string: "https://raw.githubusercontent.com/VM451/Siri-AI/main/release/update-manifest.json")!
    static let cacheKey = "SiriAI.UpdateGate.CachedManifest"
    static let cachedAtKey = "SiriAI.UpdateGate.CachedAt"
    static let cacheTTL: TimeInterval = 60 * 60

    private(set) var state: UpdateGateState = .checking
    private var lastCheck: Date?
    private let session: URLSession
    private let defaults: UserDefaults

    init(session: URLSession = .shared, defaults: UserDefaults = .standard) {
        self.session = session
        self.defaults = defaults
    }

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    var currentBuild: Int {
        Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0") ?? 0
    }


    nonisolated static func evaluate(manifest: UpdateManifest, installedVersion: String, installedBuild: Int) -> UpdateGateState {
        guard manifest.forceUpdate else { return .current }
        guard let unsupported = UpdateEvaluator.isUnsupported(
            installedVersion: installedVersion,
            installedBuild: installedBuild,
            minimumVersion: manifest.minimumSupportedVersion,
            minimumBuild: manifest.minimumSupportedBuild
        ) else {
            return .unavailable("The installed version information is invalid.")
        }
        return unsupported ? .blocked(manifest) : .current
    }

    func checkIfNeeded(force: Bool = false) async {
        #if DEBUG
        guard ProcessInfo.processInfo.environment["SIRI_AI_ENFORCE_UPDATE_GATE"] == "1" || defaults.bool(forKey: "SIRI_AI_ENFORCE_UPDATE_GATE") else {
            state = .current
            return
        }
        if let override = defaults.string(forKey: "SIRI_AI_DEBUG_UPDATE_MANIFEST_BASE64"), let manifest = decodeDebugManifest(override) {
            apply(manifest: manifest)
            return
        }
        #endif
        if !force, let lastCheck, Date().timeIntervalSince(lastCheck) < Self.cacheTTL { return }
        lastCheck = Date()
        if let cached = loadCachedManifest(), cached.isValidForCurrentDate() {
            apply(manifest: cached)
            if Date().timeIntervalSince(cachedAt() ?? .distantPast) < Self.cacheTTL, !force { return }
        } else {
            state = .checking
        }
        do {
            let manifest = try await fetchManifest()
            guard manifest.isValidForCurrentDate(), manifest.isValidForCurrentPlatform() else {
                state = .unavailable("The update information is invalid. Check your connection and try again.")
                return
            }
            cache(manifest: manifest)
            apply(manifest: manifest)
        } catch {
            if let cached = loadCachedManifest(), cached.isValidForCurrentDate() {
                apply(manifest: cached)
            } else {
                state = .unavailable("Siri AI could not verify that this version is supported. Check your connection and try again.")
            }
        }
    }

    func openUpdateDestination() {
        guard case .blocked(let manifest) = state, trustedUpdateURL(manifest.updateURL) else { return }
        NSWorkspace.shared.open(manifest.updateURL)
    }

    func validateUpdateDestination(_ url: URL) -> Bool {
        trustedUpdateURL(url)
    }


    private func decodeDebugManifest(_ json: String) -> UpdateManifest? {
        guard let data = Data(base64Encoded: json) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let manifest = try? decoder.decode(UpdateManifest.self, from: data), manifest.hasValidShape else { return nil }
        return manifest
    }

    private func fetchManifest() async throws -> UpdateManifest {
        var request = URLRequest(url: Self.manifestURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200, data.count < 64_000 else {
            throw URLError(.badServerResponse)
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let manifest = try decoder.decode(UpdateManifest.self, from: data)
        guard manifest.hasValidShape, trustedUpdateURL(manifest.updateURL) else { throw URLError(.cannotParseResponse) }
        return manifest
    }

    private func apply(manifest: UpdateManifest) {
        state = Self.evaluate(manifest: manifest, installedVersion: currentVersion, installedBuild: currentBuild)
    }

    private func trustedUpdateURL(_ url: URL) -> Bool {
        guard url.scheme == "https", let host = url.host()?.lowercased() else { return false }
        return host == "apps.apple.com" || host == "testflight.apple.com" || host == "github.com"
    }

    private func cache(manifest: UpdateManifest) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(manifest) else { return }
        defaults.set(data, forKey: Self.cacheKey)
        defaults.set(Date(), forKey: Self.cachedAtKey)
    }

    private func loadCachedManifest() -> UpdateManifest? {
        guard let data = defaults.data(forKey: Self.cacheKey) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(UpdateManifest.self, from: data)
    }

    private func cachedAt() -> Date? {
        defaults.object(forKey: Self.cachedAtKey) as? Date
    }
}

private extension UpdateManifest {
    func isValidForCurrentDate() -> Bool {
        guard let expiresAt else { return true }
        return expiresAt.timeIntervalSinceNow > 0
    }

    func isValidForCurrentPlatform() -> Bool {
        platform == "macos"
    }
}
