#if Index
    public import Compiler
    public import Compiler_Symbol_Graph

    extension Compiler.Symbol {
        public enum Index {}
    }

    extension Compiler.Symbol.Index {
        public static func path(record: Swift.String) -> Swift.String { "records/\(record.suffix(2))/\(record)" }

        static func part(
            of bytes: Swift.ArraySlice<Swift.UInt8>,
            from start: Swift.UInt64,
            count: Swift.UInt64
        ) throws(Error) -> Swift.ArraySlice<Swift.UInt8> {
            guard start <= Swift.UInt64(bytes.count) else { throw .malformed }
            let rest = bytes.dropFirst(Swift.Int(start))
            guard count <= Swift.UInt64(rest.count) else { throw .malformed }
            return rest.prefix(Swift.Int(count))
        }

        static func text(
            in bytes: Swift.ArraySlice<Swift.UInt8>,
            from start: Swift.UInt64,
            count: Swift.UInt64
        ) throws(Error) -> Swift.String {
            Swift.String(decoding: try part(of: bytes, from: start, count: count), as: Swift.UTF8.self)
        }

        static func numbered<Value>(_ number: Swift.UInt64, of values: [Value]) throws(Error) -> Value {
            guard number >= 1, number <= Swift.UInt64(values.count), let value = values.dropFirst(Swift.Int(number) - 1).first else {
                throw .malformed
            }
            return value
        }
    }
#endif
