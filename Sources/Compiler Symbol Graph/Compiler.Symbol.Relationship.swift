public import Compiler
import Product_Macro

extension Compiler.Symbol {
    @Memberwise
    @frozen public struct Relationship: Hashable, Sendable {
        public let kind: String
        public let source: String
        public let target: String
        @Default("") public let fallback: String
        @Default("") public let requirements: String
    }
}
