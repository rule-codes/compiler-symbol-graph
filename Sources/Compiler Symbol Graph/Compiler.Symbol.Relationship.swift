public import Compiler

extension Compiler.Symbol {
    @frozen public struct Relationship: Hashable, Sendable {
        public let kind: String
        public let source: String
        public let target: String
        public let fallback: String
        public let requirements: String

        public init(kind: String, source: String, target: String, fallback: String = "", requirements: String = "") {
            self.kind = kind
            self.source = source
            self.target = target
            self.fallback = fallback
            self.requirements = requirements
        }
    }
}
