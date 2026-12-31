#if Index
    import Product_Macro
    internal import LLVM_Bitcode_File_Format
    public import Compiler
    public import Compiler_Symbol_Graph
    internal import Text

    extension Compiler.Symbol.Index {
        @Memberwise
        public struct Record: Hashable, Sendable {
            public let occurrences: [Occurrence]
        }
    }

    extension Compiler.Symbol.Index.Record {
        public init(parsing bytes: [Swift.UInt8]) throws(Compiler.Symbol.Index.Error) {
            var symbols: [Compiler.Symbol.Index.Symbol] = []
            var occurrences: [Compiler.Symbol.Index.Occurrence] = []
            for entry in try Compiler.Symbol.Index.entries(of: bytes, signature: "R") {
                let values = entry.values
                switch (entry.block, entry.code) {
                case (9, 1):
                    guard values.count >= 8 else { throw .malformed }
                    symbols.append(
                        .init(
                            kind: .init(code: values[0]),
                            name: try Compiler.Symbol.Index.text(in: entry.blob, from: 0, count: values[6]),
                            identifier: try Compiler.Symbol.Index.text(in: entry.blob, from: values[6], count: values[7])
                        )
                    )

                case (11, 3):
                    guard values.count >= 5, (values.count - 5).isMultiple(of: 2) else { throw .malformed }
                    var relations: [Compiler.Symbol.Index.Relation] = []
                    var rest = values.dropFirst(5)
                    while let roles = rest.popFirst(), let symbol = rest.popFirst() {
                        relations.append(.init(roles: .init(rawValue: roles), symbol: try Compiler.Symbol.Index.numbered(symbol, of: symbols)))
                    }
                    occurrences.append(
                        .init(
                            symbol: try Compiler.Symbol.Index.numbered(values[0], of: symbols),
                            roles: .init(rawValue: values[1]),
                            line: .init(Swift.UInt(clamping: values[2])),
                            relations: relations
                        )
                    )

                default: continue
                }
            }
            self.init(occurrences: occurrences)
        }
    }
#endif
