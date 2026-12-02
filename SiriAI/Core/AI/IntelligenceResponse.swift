import Foundation

struct IntelligenceResponse: Sendable, Equatable {
    let content: String
    let route: IntelligenceRoute
}
