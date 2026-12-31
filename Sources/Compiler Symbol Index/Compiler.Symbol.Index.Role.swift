#if Index
    import Product_Macro
    public import Compiler
    public import Compiler_Symbol_Graph

    extension Compiler.Symbol.Index {
        @Memberwise
        public struct Role: OptionSet, Hashable, Sendable {
            public let rawValue: Swift.UInt64
        }
    }

    extension Compiler.Symbol.Index.Role {
        public static let definition = Self(rawValue: 1 << 1)
        public static let reference = Self(rawValue: 1 << 2)
        public static let write = Self(rawValue: 1 << 4)
        public static let implicit = Self(rawValue: 1 << 8)
        public static let child = Self(rawValue: 1 << 9)
        public static let base = Self(rawValue: 1 << 10)
        public static let override = Self(rawValue: 1 << 11)
    }
#endif
