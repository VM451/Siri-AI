import ArchonFull
import ArchonInference
import ArchonMemoryProxima
import Foundation

enum ArchonIntegrationProbe {
    static let packageRevision = "f8c9796467dc24cc2e32c3838342a32feef5ff94"

    static var coreAIAvailable: Bool {
        ArchonInference.isCoreAIAvailable
    }
}
