public import Compiler

extension Compiler.Symbol {
    @frozen public struct Conformance: Hashable, Sendable {
        public let `protocol`: String
        public let requirements: String

        public init(protocol: String, requirements: String = "") {
            self.protocol = `protocol`
            self.requirements = requirements
        }
    }
}

extension Compiler.Symbol.Conformance: CustomStringConvertible {
    public var description: String {
        requirements.isEmpty ? self.protocol : self.protocol + " where " + requirements
    }
}
