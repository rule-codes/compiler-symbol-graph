#if Index
    public import Compiler
    public import Compiler_Symbol_Graph
    public import Text

    extension Compiler.Symbol.Index {
        public struct Occurrence: Hashable, Sendable {
            public let symbol: Symbol
            public let roles: Role
            public let line: Text.Line.Number
            public let relations: [Relation]

            public init(symbol: Symbol, roles: Role, line: Text.Line.Number, relations: [Relation] = []) {
                self.symbol = symbol
                self.roles = roles
                self.line = line
                self.relations = relations
            }
        }
    }
#endif
