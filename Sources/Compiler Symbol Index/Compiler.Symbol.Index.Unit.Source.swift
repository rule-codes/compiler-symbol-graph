#if Index
    public import Path
    internal import Product_Macro
    public import Compiler
    public import Compiler_Symbol_Graph

    extension Compiler.Symbol.Index.Unit {
        @Memberwise
        public struct Source: Hashable, Sendable {
            public let file: Path::Path?
            public let record: Swift.String
        }
    }
#endif
