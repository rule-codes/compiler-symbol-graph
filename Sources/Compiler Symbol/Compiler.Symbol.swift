public import Compiler
import Product_Macro
public import Text

extension Compiler {
    @Memberwise
    @frozen public struct Symbol: Hashable {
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
        var rest = identifier.utf8[...]
        while !rest.isEmpty {
            if rest.starts(with: marker) { return true }
            rest = rest.dropFirst()
        }
        return false
    }

    public var isDeclared: Bool { !location.isEmpty && !isSynthesized }

    public var stated: String {
        let words = declaration.split(whereSeparator: { $0.isWhitespace })
        let clause = words.lastIndex(of: "where").map { words[words.index(after: $0)...].joined() }
        let held = "," + (clause ?? "") + ","
        var seen: Set<String> = []
        let missing = requirements.filter { requirement in
            let condition = requirement.filter { !$0.isWhitespace }
            return seen.insert(condition).inserted && !held.contains("," + condition + ",")
        }
        guard !missing.isEmpty else { return declaration }
        return declaration + (clause == nil ? " where " : ", ") + missing.joined(separator: ", ")
    }
}
