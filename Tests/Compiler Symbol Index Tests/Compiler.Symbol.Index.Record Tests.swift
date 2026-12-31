#if Index
    import Compiler
    import Compiler_Symbol_Graph
    import Compiler_Symbol_Index
    import LLVM_Bitcode_File_Format
    import LLVM_Bitcode_File_Format_Test_Support
    import Testing
    import Text

    @Suite struct `Compiler.Symbol.Index.Record Tests` {
        @Test func `a file that is no index, is compressed or ends early is refused`() {
            #expect(throws: Compiler.Symbol.Index.Error.signature) { try Compiler.Symbol.Index.Record(parsing: Swift.Array("text".utf8)) }
            #expect(throws: Compiler.Symbol.Index.Error.signature) { try Compiler.Symbol.Index.Record(parsing: Swift.Array("IDXU".utf8)) }
            #expect(throws: Compiler.Symbol.Index.Error.compressed) { try Compiler.Symbol.Index.Record(parsing: Swift.Array("CIDXR".utf8)) }
            #expect(throws: Compiler.Symbol.Index.Error.malformed) { try Compiler.Symbol.Index.Record(parsing: Swift.Array("IDXR".utf8) + [0x01, 0x02, 0x03]) }
        }

        @Test func `an index of another format version is refused`() {
            let bytes: [Swift.UInt8] = Swift.Array("IDXR".utf8) + [0x21, 0x0c, 0, 0, 1, 0, 0, 0, 0x03, 0x02, 0x03, 0]
            #expect(throws: Compiler.Symbol.Index.Error.version(6)) { try Compiler.Symbol.Index.Record(parsing: bytes) }
        }

        private static let shop = Compiler.Symbol.Index.Symbol(kind: .interface, name: "Shop", identifier: "s:4ShopVABC")
        private static let count = Compiler.Symbol.Index.Symbol(kind: .function, name: "count()", identifier: "s:count")

        private static func symbols(_ writer: inout LLVM.BitcodeFileFormat.Writer, first: [Swift.UInt64] = [8, 0, 0, 0, 0, 0, 4, 11]) {
            writer.block(9) { block in
                block.abbreviation([.literal(1), .coded(1, width: 5)] + Swift.Array(repeating: .coded(2, width: 6), count: 7) + [.blob])
                block.use(0)
                block.fixed(first[0], 5)
                for value in first.dropFirst() { block.variable(value, 6) }
                block.blob("Shops:4ShopVABC")
                block.use(0)
                block.fixed(12, 5)
                for value: Swift.UInt64 in [0, 0, 0, 0, 0, 7, 7] { block.variable(value, 6) }
                block.blob("count()s:count")
            }
        }

        private static func record(_ body: (inout LLVM.BitcodeFileFormat.Writer) -> Void) -> [Swift.UInt8] {
            LLVM.BitcodeFileFormat.Writer.written("IDXR", body)
        }

        @Test func `a record gives each occurrence its symbol, line, roles and relations`() throws {
            let bytes = Self.record { writer in
                writer.block(8) { $0.record(0, [5, 0]) }
                Self.symbols(&writer)
                writer.block(11) { block in
                    block.record(3, [1, 2, 3, 1, 0])
                    block.record(3, [2, 4, 70_000, 5, 1, 512, 1, 256, 2])
                    block.record(9, [1])
                }
            }
            #expect(
                try Compiler.Symbol.Index.Record(parsing: bytes).occurrences == [
                    .init(symbol: Self.shop, roles: .definition, line: 3),
                    .init(
                        symbol: Self.count,
                        roles: .reference,
                        line: 70_000,
                        relations: [.init(roles: .child, symbol: Self.shop), .init(roles: .implicit, symbol: Self.count)]
                    ),
                ]
            )
        }

        @Test func `a block uses the abbreviations the file states for its kind`() throws {
            let bytes = Self.record { writer in
                writer.block(0) { block in
                    block.record(1, [11])
                    block.abbreviation([.literal(3), .array, .coded(2, width: 6)])
                }
                Self.symbols(&writer)
                writer.block(11) { block in
                    block.use(0)
                    for value: Swift.UInt64 in [5, 2, 16, 40, 0, 0] { block.variable(value, 6) }
                }
            }
            #expect(try Compiler.Symbol.Index.Record(parsing: bytes).occurrences == [.init(symbol: Self.count, roles: .write, line: 40)])
        }

        @Test(
            arguments: [
                [0, 2, 3, 1, 0], [3, 2, 3, 1, 0], [.max, 2, 3, 1, 0], [1, 2, 3, 1], [1, 2, 3, 1, 1, 512], [1, 2, 3, 1, 1, 512, 3],
            ] as [[Swift.UInt64]]
        )
        func `an occurrence of a symbol the record does not hold, or that stops short, is refused`(values: [Swift.UInt64]) {
            let bytes = Self.record { writer in
                Self.symbols(&writer)
                writer.block(11) { $0.record(3, values) }
            }
            #expect(throws: Compiler.Symbol.Index.Error.malformed) { try Compiler.Symbol.Index.Record(parsing: bytes) }
        }

        @Test(arguments: [[8, 0, 0, 0, 0, 0, 16, 0], [8, 0, 0, 0, 0, 0, 4, 12], [8, 0, 0, 0, 0, 0, 0, .max]] as [[Swift.UInt64]])
        func `a name longer than the text it lies in is refused`(first: [Swift.UInt64]) {
            #expect(throws: Compiler.Symbol.Index.Error.malformed) { try Compiler.Symbol.Index.Record(parsing: Self.record { Self.symbols(&$0, first: first) }) }
        }

        @Test func `a name may take all of the text it lies in, and a symbol may be neither type nor function`() throws {
            let bytes = Self.record { writer in
                Self.symbols(&writer, first: [5, 0, 0, 0, 0, 0, 15, 0])
                writer.block(11) { $0.record(3, [1, 2, 3, 1, 0]) }
            }
            #expect(
                try Compiler.Symbol.Index.Record(parsing: bytes).occurrences
                    == [.init(symbol: .init(kind: .other, name: "Shops:4ShopVABC", identifier: ""), roles: .definition, line: 3)]
            )
        }

        @Test func `a record cut off is refused, except between two blocks`() {
            let symbols = Self.record { Self.symbols(&$0) }
            let bytes = Self.record { writer in
                Self.symbols(&writer)
                writer.block(11) { $0.record(3, [2, 4, 7, 1, 1, 512, 1]) }
            }
            let read = (4...bytes.count).filter { count in
                do throws(Compiler.Symbol.Index.Error) {
                    _ = try Compiler.Symbol.Index.Record(parsing: Swift.Array(bytes[..<count]))
                    return true
                } catch {
                    #expect(error == .malformed)
                    return false
                }
            }
            #expect(read == [4, symbols.count, bytes.count])
        }

        @Test func `a record is found under the last two characters of its name`() {
            #expect(Compiler.Symbol.Index.path(record: "Kit.swift-3AB9") == "records/B9/Kit.swift-3AB9")
        }
    }
#endif
