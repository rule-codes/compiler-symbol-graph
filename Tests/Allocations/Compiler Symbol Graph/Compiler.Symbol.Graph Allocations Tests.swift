#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Compiler
    import Compiler_Symbol_Graph
    import Testing

    extension Allocations {
        static let bytes = Array(#"{"module":{"name":"A"},"symbols":[],"relationships":[]}"#.utf8)

        @Test
        func `Compiler.Symbol.Graph.init(parsing:) parses the JSON text`() {
            Self.record("Compiler.Symbol.Graph.init(parsing:)", expected: 9) {
                do throws(Compiler.Symbol.Graph.Error) {
                    Benchmark.consume(try Compiler.Symbol.Graph(parsing: Self.bytes))
                } catch {}
            }
        }
    }
#endif
