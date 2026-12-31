#if Index
    public import Compiler
    public import Compiler_Symbol_Graph

    extension Compiler.Symbol.Index.Symbol {
        public enum Kind: Hashable, Sendable {
            case interface
            case function
            case other
        }
    }

    extension Compiler.Symbol.Index.Symbol.Kind {
        public init(code: Swift.UInt64) {
            switch code {
            case 8: self = .interface
            case 12, 18: self = .function
            default: self = .other
            }
        }
    }
#endif
