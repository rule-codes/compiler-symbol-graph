#if Index
    public import Path
    import Product_Macro
    internal import LLVM_Bitcode_File_Format
    public import Compiler
    public import Compiler_Symbol_Graph

    extension Compiler.Symbol.Index {
        @Memberwise
        public struct Unit: Hashable, Sendable {
            public let module: Swift.String
            public let file: Path::Path?
            public let isDebug: Swift.Bool
            public let records: [Source]
        }
    }

    extension Compiler.Symbol.Index.Unit {
        public init(parsing bytes: [Swift.UInt8]) throws(Compiler.Symbol.Index.Error) {
            let entries = try Compiler.Symbol.Index.entries(of: bytes, signature: "U")
            guard let info = entries.first(where: { $0.block == 9 && $0.code == 1 }), info.values.count >= 13,
                let buffer = entries.first(where: { $0.block == 12 && $0.code == 5 })?.blob
            else { throw .malformed }
            let paths = entries.filter { $0.block == 12 && $0.code == 4 }.map(\.values)

            func path(_ number: Swift.UInt64) throws(Compiler.Symbol.Index.Error) -> Swift.String {
                guard number > 0 else { return "" }
                let path = try Compiler.Symbol.Index.numbered(number, of: paths)
                guard path.count >= 5 else { throw .malformed }
                let directory = try Compiler.Symbol.Index.text(in: buffer, from: path[1], count: path[2])
                let name = try Compiler.Symbol.Index.text(in: buffer, from: path[3], count: path[4])
                let base = path[0] == 1 ? try Compiler.Symbol.Index.text(in: buffer, from: info.values[1], count: info.values[2]) : ""
                return [base, directory, name].filter { !$0.isEmpty }.joined(separator: "/")
            }

            var records: [Source] = []
            for entry in entries where entry.block == 10 && entry.code == 2 {
                guard entry.values.count >= 3 else { throw .malformed }
                guard entry.values[0] == 1 else { continue }
                records.append(.init(file: Path::Path(checking: try path(entry.values[2])), record: Swift.String(decoding: entry.blob, as: Swift.UTF8.self)))
            }
            self.init(
                module: Swift.String(decoding: info.blob.prefix(Swift.Int(Swift.min(info.values[10], Swift.UInt64(info.blob.count)))), as: Swift.UTF8.self),
                file: Path::Path(checking: try path(info.values[7])),
                isDebug: info.values[8] == 1,
                records: records
            )
        }
    }
#endif
