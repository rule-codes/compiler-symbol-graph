#if Index
    import Compiler
    import Compiler_Symbol_Graph
    import Compiler_Symbol_Index
    import LLVM_Bitcode_File_Format
    import LLVM_Bitcode_File_Format_Test_Support
    import Testing

    @Suite struct `Compiler.Symbol.Index.Unit Tests` {
        private static let text = "/shopSources/ShopOrder.swiftLine.swift"

        private static func unit(
            paths: [[Swift.UInt64]] = [[1, 5, 12, 17, 11], [0, 0, 5, 28, 10]],
            info: [Swift.UInt64] = [0, 0, 5, 0, 0, 0, 0, 1, 1, 0, 4, 0, 0],
            sources: [[Swift.UInt64]] = [[1, 0, 2], [2, 0, 1], [1, 0, 0]]
        ) -> [Swift.UInt8] {
            LLVM.BitcodeFileFormat.Writer.written("IDXU") { writer in
                writer.block(9) { block in
                    block.abbreviation([.literal(1), .array, .coded(2, width: 6), .blob])
                    block.use(0)
                    block.variable(Swift.UInt64(info.count), 6)
                    for value in info { block.variable(value, 6) }
                    block.blob("ShopTarget")
                }
                writer.block(10) { block in
                    block.abbreviation([.literal(2), .array, .coded(2, width: 6), .blob])
                    for source in sources {
                        block.use(0)
                        block.variable(Swift.UInt64(source.count), 6)
                        for value in source { block.variable(value, 6) }
                        block.blob("Order.swift-3AB9")
                    }
                }
                writer.block(12) { block in
                    for path in paths { block.record(4, path) }
                    block.abbreviation([.literal(5), .blob])
                    block.use(0)
                    block.blob(text)
                }
            }
        }

        @Test func `a unit gives its module, its file and the records of its sources`() throws {
            let unit = try Compiler.Symbol.Index.Unit(parsing: Self.unit())
            #expect(unit.module == "Shop")
            #expect(unit.file.map { "\($0)" } == "/shop/Sources/Shop/Order.swift")
            #expect(unit.isDebug)
            #expect(unit.records.map(\.record) == ["Order.swift-3AB9", "Order.swift-3AB9"])
            #expect(unit.records.map { $0.file.map { "\($0)" } } == ["/shop/Line.swift", nil])
        }

        @Test func `a unit built for release is no debug unit`() throws {
            #expect(try !Compiler.Symbol.Index.Unit(parsing: Self.unit(info: [0, 0, 5, 0, 0, 0, 0, 1, 0, 0, 4, 0, 0])).isDebug)
        }

        @Test func `a unit that names a path or text it does not hold, or stops short, is refused`() {
            let units = [
                Self.unit(paths: [[1, 5, 12, 17, 11]]), Self.unit(paths: [[1, 5, 12, 17, 11], [0, 0, 5, 28]]),
                Self.unit(paths: [[1, 5, 12, 17, 11], [0, 0, 5, 28, 11]]), Self.unit(paths: [[1, 5, 12, 17, 11], [0, .max, .max, 28, 10]]),
                Self.unit(info: [0, 0, 5, 0, 0, 0, 0, 1, 1, 0, 4, 0]), Self.unit(sources: [[1, 0]]), Self.unit(sources: [[1, 0, .max]]),
                LLVM.BitcodeFileFormat.Writer.written("IDXU") { $0.block(9) { $0.record(1, Swift.Array(repeating: 0, count: 13)) } },
            ]
            for (index, unit) in units.enumerated() {
                #expect(throws: Compiler.Symbol.Index.Error.malformed, "\(index)") { try Compiler.Symbol.Index.Unit(parsing: unit) }
            }
        }
    }
#endif
