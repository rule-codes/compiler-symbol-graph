#if Index
    import Product_Macro
    public import Compiler
    public import Compiler_Symbol_Graph

    extension Compiler.Symbol.Index {
        @Memberwise
        public struct Symbol: Hashable, Sendable {
            public let kind: Kind
            public let name: Swift.String
            public let identifier: Swift.String
        }
    }
#endif
