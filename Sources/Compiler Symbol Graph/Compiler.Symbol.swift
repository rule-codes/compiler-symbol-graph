public import Compiler

extension Compiler {
    @frozen public struct Symbol: Hashable, Sendable {
        public let identifier: String
        public let kind: String
        public let components: [String]
        public let access: String
        public let declaration: String
        public let requirements: [String]
        public let constraints: [String]
        public let location: String
        public let line: Int
        public let signature: String
        public let availability: String
        public let spi: Bool

        public init(
            identifier: String,
            kind: String,
            components: [String],
            access: String = "public",
            declaration: String,
            requirements: [String] = [],
            constraints: [String] = [],
            location: String = "",
            line: Int = 0,
            signature: String = "",
            availability: String = "",
            spi: Bool = false
        ) {
            self.identifier = identifier
            self.kind = kind
            self.components = components
            self.access = access
            self.declaration = declaration
            self.requirements = requirements
            self.constraints = constraints
            self.location = location
            self.line = line
            self.signature = signature
            self.availability = availability
            self.spi = spi
        }
    }
}

extension Compiler.Symbol {
    public var name: String { components.joined(separator: ".") }

    public var isSynthesized: Bool { identifier.contains("::SYNTHESIZED::") }

    public var isDeclared: Bool { !location.isEmpty && !isSynthesized }
}
