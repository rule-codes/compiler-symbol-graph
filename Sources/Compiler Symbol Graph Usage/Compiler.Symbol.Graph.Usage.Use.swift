#if Usage
    public import Compiler
    public import Compiler_Symbol_Graph

    extension Compiler.Symbol.Graph.Usage {
        public struct Use: Sendable, Hashable {
            public let name: Name
            public let dependents: [Swift.String]

            public init(name: Name, dependents: [Swift.String]) {
                self.name = name
                self.dependents = dependents
            }
        }
    }

    extension Compiler.Symbol.Graph.Usage.Use {
        public var unused: Swift.Bool { dependents.isEmpty }
    }
#endif
