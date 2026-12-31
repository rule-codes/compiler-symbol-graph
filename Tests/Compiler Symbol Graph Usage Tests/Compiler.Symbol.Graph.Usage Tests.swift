#if Usage
    import Compiler
    import Compiler_Symbol_Graph
    import Compiler_Symbol_Graph_Usage
    import Testing

    @Suite
    struct `Compiler.Symbol.Graph.Usage Tests` {
        static func symbol(_ kind: Swift.String, _ components: [Swift.String]) -> Compiler.Symbol {
            .init(identifier: components.joined(separator: "."), kind: kind, components: components, declaration: "", location: "file:///p/Sources/Kit/Kit.swift")
        }

        @Test
        func `a name's word drops its argument labels and backticks`() {
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("method", ["Generator", "unit(as:)"]))?.word == "unit")
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("property", ["Logic", "`isTrue`"]))?.word == "isTrue")
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("func.op", ["Percent", "+=(_:_:)"]))?.word == "+=")
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("struct", ["Pair"]))?.symbol == "Pair")
        }

        @Test
        func `an initializer, a subscript or a builder method is used through its type, an extension block names nothing`() {
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("init", ["Pair", "init(_:_:)"]))?.word == "Pair")
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("subscript", ["Set", "Reserved", "subscript(_:)"]))?.word == "Reserved")
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("type.method", ["Builder", "All", "buildBlock()"]))?.word == "All")
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("init", ["init()"])) == nil)
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("extension", ["Array"])) == nil)
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("struct", ["``"])) == nil)
            #expect(Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: Self.symbol("struct", [])) == nil)
        }

        @Test
        func `the words of a source leave out comments and string contents`() {
            let words = Compiler.Symbol.Graph.Usage.words(
                in: """
                    // swapped is named in a comment only
                    let text = "xnor in a string"
                    let value = pair.first && `default`.lerp(to: 1) + -x
                    """
            )
            #expect(words.isSuperset(of: ["text", "value", "pair", "first", "&&", "default", "lerp", "to", "+", "-", "x", "let"]))
            #expect(!words.contains("swapped"))
            #expect(!words.contains("xnor"))
        }

        @Test
        func `a name is unused when no dependent's words contain it`() {
            let names = [
                Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: "Logic.xnor(_:_:)", kind: "func", word: "xnor"),
                Compiler.Symbol.Graph.Usage.Name(module: "Kit", symbol: "Logic.and(_:_:)", kind: "func", word: "and"),
            ]
            let uses = Compiler.Symbol.Graph.Usage.uses(of: names, by: [("a", ["and"]), ("b", ["and", "or"])])
            #expect(uses.map(\.unused) == [true, false])
            #expect(uses[1].dependents == ["a", "b"])
            #expect(Compiler.Symbol.Graph.Usage.uses(of: names, by: []).allSatisfy { $0.unused })
        }
    }
#endif
