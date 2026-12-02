import Foundation

enum ArchonProviderMode: String, CaseIterable, Codable, Sendable {
    case automatic
    case appleOnDevice
    case privateCloud
    case adaptiveLocal
    case lmStudio
    case ollama
    case gguf

    var title: String {
        switch self {
        case .automatic: "Automatic"
        case .appleOnDevice: "Apple On-Device"
        case .privateCloud: "Private Cloud Compute"
        case .adaptiveLocal: "Adaptive Local"
        case .lmStudio: "LM Studio"
        case .ollama: "Ollama"
        case .gguf: "GGUF File"
        }
    }
}

enum ArchonSettingsKeys {
    static let providerMode = "archon.providerMode"
    static let memoryEnabled = "archon.memoryEnabled"
    static let memoryCloudSync = "archon.memoryCloudSync"
    static let webGroundingEnabled = "archon.webGroundingEnabled"
    static let visionAnalysisEnabled = "archon.visionAnalysisEnabled"
    static let zeroCloudEnabled = "archon.zeroCloudEnabled"
    static let contextTokenBudget = "archon.contextTokenBudget"
    static let lmStudioEndpoint = "archon.lmStudioEndpoint"
    static let ollamaEndpoint = "archon.ollamaEndpoint"
    static let ollamaModel = "archon.ollamaModel"
    static let lmStudioModel = "archon.lmStudioModel"
    static let ggufPath = "archon.ggufPath"
    static let mcpEndpoint = "archon.mcpEndpoint"
    static let automationEnabled = "archon.automationEnabled"
}

struct ArchonSettingsSnapshot: Sendable, Equatable {
    var providerMode: ArchonProviderMode = .automatic
    var memoryEnabled = true
    var memoryCloudSync = false
    var webGroundingEnabled = false
    var visionAnalysisEnabled = true
    var zeroCloudEnabled = false
    var contextTokenBudget = 4096
    var lmStudioEndpoint = "http://localhost:1234/v1"
    var ollamaEndpoint = "http://localhost:11434"
    var lmStudioModel = "local-model"
    var ollamaModel = "gemma4:latest"
    var ggufPath = ""
    var mcpEndpoint = ""
    var automationEnabled = true
}

enum ArchonSettingsStore {
    static func snapshot(defaults: UserDefaults = .standard) -> ArchonSettingsSnapshot {
        var result = ArchonSettingsSnapshot()
        if let raw = defaults.string(forKey: ArchonSettingsKeys.providerMode), let mode = ArchonProviderMode(rawValue: raw) {
            result.providerMode = mode
        }
        result.memoryEnabled = defaults.object(forKey: ArchonSettingsKeys.memoryEnabled) as? Bool ?? true
        result.memoryCloudSync = defaults.bool(forKey: ArchonSettingsKeys.memoryCloudSync)
        result.webGroundingEnabled = defaults.bool(forKey: ArchonSettingsKeys.webGroundingEnabled)
        result.visionAnalysisEnabled = defaults.object(forKey: ArchonSettingsKeys.visionAnalysisEnabled) as? Bool ?? true
        result.zeroCloudEnabled = defaults.bool(forKey: ArchonSettingsKeys.zeroCloudEnabled)
        let budget = defaults.integer(forKey: ArchonSettingsKeys.contextTokenBudget)
        result.contextTokenBudget = budget > 0 ? budget : 4096
        result.lmStudioEndpoint = defaults.string(forKey: ArchonSettingsKeys.lmStudioEndpoint) ?? result.lmStudioEndpoint
        result.ollamaEndpoint = defaults.string(forKey: ArchonSettingsKeys.ollamaEndpoint) ?? result.ollamaEndpoint
        result.lmStudioModel = defaults.string(forKey: ArchonSettingsKeys.lmStudioModel) ?? result.lmStudioModel
        result.ollamaModel = defaults.string(forKey: ArchonSettingsKeys.ollamaModel) ?? result.ollamaModel
        result.ggufPath = defaults.string(forKey: ArchonSettingsKeys.ggufPath) ?? ""
        result.mcpEndpoint = defaults.string(forKey: ArchonSettingsKeys.mcpEndpoint) ?? ""
        result.automationEnabled = defaults.object(forKey: ArchonSettingsKeys.automationEnabled) as? Bool ?? true
        return result
    }
}
