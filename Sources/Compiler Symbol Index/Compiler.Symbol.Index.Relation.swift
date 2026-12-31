#if Index
    import Product_Macro
    public import Compiler
    public import Compiler_Symbol_Graph

    extension Compiler.Symbol.Index {
        @Memberwise
        public struct Relation: Hashable, Sendable {
            public let roles: Role
            public let symbol: Symbol
        }
    }
#endif
