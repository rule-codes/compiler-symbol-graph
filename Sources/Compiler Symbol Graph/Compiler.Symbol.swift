public import Compiler
import Product_Macro
public import Text

extension Compiler {
    @Memberwise
    @frozen public struct Symbol: Hashable, Sendable {
        public let identifier: String
        public let kind: String
        public let components: [String]
        @Default("public") public let access: String
        public let declaration: String
        @Default([]) public let requirements: [String]
        @Default([]) public let constraints: [String]
        @Default("") public let location: String
        @Default(0) public let line: Text.Line.Number
        @Default("") public let signature: String
        @Default("") public let availability: String
        @Default(false) public let spi: Bool
    }
}

extension Compiler.Symbol {
    public var name: String { components.joined(separator: ".") }

    public var isSynthesized: Bool {
        let marker = "::SYNTHESIZED::".utf8
        let bytes = identifier.utf8
        var start = bytes.startIndex
        while start != bytes.endIndex {
            if bytes[start...].starts(with: marker) { return true }
            bytes.formIndex(after: &start)
        }
        return false
    }

    public var isDeclared: Bool { !location.isEmpty && !isSynthesized }
}
