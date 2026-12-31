#if Index
    public import Compiler
    public import Compiler_Symbol_Graph

    extension Compiler.Symbol.Index {
        public enum Error: Swift.Error, Hashable, Sendable {
            case signature
            case compressed
            case version(Swift.UInt64)
            case malformed
        }
    }
#endif
