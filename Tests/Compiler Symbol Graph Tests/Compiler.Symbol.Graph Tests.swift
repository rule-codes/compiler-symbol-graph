import Compiler
import Compiler_Symbol_Graph
import Path
import Testing
import Text

@Suite
struct `Compiler.Symbol.Graph Tests` {
    static let graph = #"""
        {"metadata": {}, "module": {"name": "Box"},
         "symbols": [
          {"kind": {"identifier": "swift.struct"}, "identifier": {"precise": "s:3BoxAAV"}, "pathComponents": ["Box"],
           "accessLevel": "public", "location": {"uri": "file:///box/Sources/Box/Box.swift"},
           "swiftGenerics": {"parameters": [{"name": "Value", "index": 0, "depth": 0}],
                             "constraints": [{"kind": "conformance", "lhs": "Value", "rhs": "Sequence"}]},
           "declarationFragments": [{"kind": "keyword", "spelling": "struct"}, {"kind": "text", "spelling": " "},
                                    {"kind": "identifier", "spelling": "Box"}, {"kind": "text", "spelling": "<"},
                                    {"kind": "genericParameter", "spelling": "Value"}, {"kind": "text", "spelling": ">"}]},
          {"kind": {"identifier": "swift.method"}, "identifier": {"precise": "s:3BoxAAV3mapyyF"}, "pathComponents": ["Box", "map()"],
           "accessLevel": "public", "location": {"uri": "file:///box/Sources/Box/Box.swift"},
           "swiftExtension": {"constraints": [{"kind": "conformance", "lhs": "Value", "rhs": "Equatable"},
                                              {"kind": "sameType", "lhs": "Value.Element", "rhs": "Int"}]},
           "declarationFragments": [{"kind": "keyword", "spelling": "func"}, {"kind": "text", "spelling": " "},
                                    {"kind": "identifier", "spelling": "map"}, {"kind": "text", "spelling": "()"}]},
          {"kind": {"identifier": "swift.method"}, "identifier": {"precise": "s:SQsE2neoiySbx_xtFZ::SYNTHESIZED::s:3BoxAAV"},
           "pathComponents": ["Box", "!=(_:_:)"], "accessLevel": "public", "location": {"uri": "file:///box/Sources/Box/Box.swift"},
           "declarationFragments": [{"kind": "keyword", "spelling": "static func"}]},
          {"kind": {"identifier": "swift.enum"}, "identifier": {"precise": "s:7CarrierAAO"}, "pathComponents": ["Carrier"],
           "accessLevel": "public", "declarationFragments": [{"kind": "keyword", "spelling": "enum"}]}
         ],
         "relationships": [
          {"kind": "memberOf", "source": "s:3BoxAAV3mapyyF", "target": "s:3BoxAAV"},
          {"kind": "conformsTo", "source": "s:3BoxAAV", "target": "s:s8SendableP", "targetFallback": "Swift.Sendable",
           "swiftConstraints": [{"kind": "conformance", "lhs": "Value", "rhs": "Sendable"}]},
          {"kind": "conformsTo", "source": "s:3BoxAAV", "target": "s:7CarrierAAO"}
         ]}
        """#

    @Test
    func `A graph keeps the symbols its module declares`() throws {
        let graph = try Compiler.Symbol.Graph(parsing: Array(Self.graph.utf8))
        #expect(graph.module == "Box")
        #expect(graph.symbols.count == 4)
        #expect(graph.declared.map(\.name) == ["Box", "Box.map()"])
        #expect(graph.declared[0].kind == "struct")
        #expect(graph.declared[0].declaration == "struct Box<Value>")
        #expect(graph.declared[1].requirements == ["Value: Equatable", "Value.Element == Int"])
    }

    @Test
    func `A type keeps its generic constraints apart from an extension's requirements`() throws {
        let graph = try Compiler.Symbol.Graph(parsing: Array(Self.graph.utf8))
        #expect(graph.declared[0].constraints == ["Value: Sequence"])
        #expect(graph.declared[0].requirements.isEmpty)
        #expect(graph.declared[1].constraints.isEmpty)
    }

    @Test
    func `A module declares only the symbols of the files in its own directory`() throws {
        let graph = try Compiler.Symbol.Graph(parsing: Array(Self.graph.utf8))
        #expect(graph.declared(in: "/box/Sources/Box").map(\.name) == ["Box", "Box.map()"])
        #expect(graph.declared(in: "/box/Sources/Box/").map(\.name) == ["Box", "Box.map()"])
        #expect(graph.declared(in: "/box/Sources/Bo").isEmpty)
    }

    @Test
    func `A conformance names its protocol and its requirements`() throws {
        let graph = try Compiler.Symbol.Graph(parsing: Array(Self.graph.utf8))
        let conformances = graph.conformances(of: graph.declared[0])
        #expect(conformances.map(\.description) == ["Swift.Sendable where Value: Sendable", "Carrier"])
        #expect(graph.conformances(of: graph.declared[1]).isEmpty)
    }

    @Test
    func `A protocol of the same module is named from the graph that declares it`() {
        let array = Compiler.Symbol(identifier: "s:e:Array", kind: "extension", components: ["Array"], declaration: "extension Array")
        let coded = Compiler.Symbol(identifier: "s:3Box5CodedP", kind: "protocol", components: ["Box", "Coded"], declaration: "protocol Coded")
        let extensions = Compiler.Symbol.Graph(
            module: "Box",
            symbols: [array],
            relationships: [.init(kind: "conformsTo", source: "s:e:Array", target: "s:3Box5CodedP")]
        )
        let module = Compiler.Symbol.Graph(module: "Box", symbols: [coded], relationships: [])
        #expect(extensions.conformances(of: array, among: [extensions, module]).map(\.description) == ["Box.Coded"])
    }

    @Test(arguments: [
        ("extension Array where Element : Coded", ["Element: Coded"], "extension Array where Element : Coded"),
        ("extension Array where Element : Coded", ["Element: Coded", "Element: Hashable"], "extension Array where Element : Coded, Element: Hashable"),
        ("func map()", ["Value: Equatable"], "func map() where Value: Equatable"),
        ("func map<T>(_: T) where T : Coded", ["Value == Int"], "func map<T>(_: T) where T : Coded, Value == Int"),
    ])
    func `A declaration states each condition once`(_ declaration: String, _ requirements: [String], _ stated: String) {
        let symbol = Compiler.Symbol(identifier: "s:f", kind: "func", components: ["f"], declaration: declaration, requirements: requirements)
        #expect(symbol.stated == stated)
    }

    @Test
    func `A document without a module is refused`() {
        #expect(throws: Compiler.Symbol.Graph.Error.module) {
            try Compiler.Symbol.Graph(parsing: Array(#"{"symbols": []}"#.utf8))
        }
    }

    static func symbol(_ fragments: String, more: String = "") -> String {
        #"{"module": {"name": "Box"}, "symbols": [{"kind": {"identifier": "swift.func"}, "identifier": {"precise": "s:f"},"#
            + #" "pathComponents": ["f()"], "accessLevel": "public"\#(more), "declarationFragments": [\#(fragments)]}]}"#
    }

    static func signature(_ fragments: String) throws -> String {
        try Compiler.Symbol.Graph(parsing: Array(symbol(fragments).utf8)).symbols[0].signature
    }

    @Test
    func `A signature is the same however a type is qualified and a parameter is named inside`() throws {
        let error = #"{"kind": "typeIdentifier", "spelling": "Error", "preciseIdentifier": "s:s5ErrorP"}"#
        let outer = #"{"kind": "typeIdentifier", "spelling": "Outer", "preciseIdentifier": "s:3Box5OuterV"}"#
        let dot = #"{"kind": "text", "spelling": "."}"#
        let bare = try Self.signature(
            #"{"kind": "keyword", "spelling": "func"}, {"kind": "text", "spelling": " f("}, {"kind": "externalParam", "spelling": "_"},"#
                + #" {"kind": "text", "spelling": " "}, {"kind": "internalParam", "spelling": "value"},"#
                + #" {"kind": "text", "spelling": ": any "}, \#(error), {"kind": "text", "spelling": ")"}"#
        )
        let qualified = try Self.signature(
            #"{"kind": "keyword", "spelling": "func"}, {"kind": "text", "spelling": " f("}, {"kind": "externalParam", "spelling": "_"},"#
                + #" {"kind": "text", "spelling": ": "}, {"kind": "keyword", "spelling": "any"}, {"kind": "text", "spelling": " Swift"},"#
                + #" \#(dot), \#(error), {"kind": "text", "spelling": ")"}"#
        )
        let nested = try Self.signature(#"{"kind": "text", "spelling": "f(_: any "}, \#(outer), \#(dot), \#(error), {"kind": "text", "spelling": ")"}"#)
        #expect(bare == "funcf(_:any<s:s5ErrorP>)")
        #expect(qualified == bare)
        #expect("func" + nested == bare)
        let underscored = try Self.signature(
            #"{"kind": "text", "spelling": "f(_: "}, {"kind": "keyword", "spelling": "any"}, {"kind": "text", "spelling": " My_Lib2"},"#
                + #" \#(dot), \#(error), {"kind": "text", "spelling": ")"}"#
        )
        #expect("func" + underscored == bare)
        #expect(try Self.signature(#"{"kind": "text", "spelling": "f(_: Int...)"}"#) == "f(_:Int...)")
    }

    @Test
    func `A generic parameter is the same whichever context its identifier names`() throws {
        let outer = #"{"kind": "typeIdentifier", "spelling": "Wrapped", "preciseIdentifier": "s:3Box5OuterV7Wrappedxmfp"}"#
        let inner = #"{"kind": "typeIdentifier", "spelling": "Wrapped", "preciseIdentifier": "s:3Box5OuterV5InnerV7Wrappedxmfp"}"#
        let other = #"{"kind": "typeIdentifier", "spelling": "Value", "preciseIdentifier": "s:3Box5OuterV5Valuexmfp"}"#
        #expect(try Self.signature(outer) == Self.signature(inner))
        #expect(try Self.signature(outer) != Self.signature(other))
    }

    @Test
    func `A generic parameter the declaration introduces is compared by its place, not its name`() throws {
        func declaration(_ name: String) -> String {
            #"{"kind": "text", "spelling": "f<"}, {"kind": "genericParameter", "spelling": "\#(name)"}, {"kind": "text", "spelling": ">(_: "},"#
                + #" {"kind": "typeIdentifier", "spelling": "\#(name)", "preciseIdentifier": "s:1fxmfp"}, {"kind": "text", "spelling": ") where "},"#
                + #" {"kind": "typeIdentifier", "spelling": "\#(name)"}"#
        }
        #expect(try Self.signature(declaration("Failure")) == Self.signature(declaration("NewFailure")))
        #expect(try Self.signature(declaration("Failure")) == "f<#0>(_:#0)where#0")
    }

    @Test
    func `A symbol keeps its availability and whether it is SPI`() throws {
        let more =
            #", "spi": true, "availability": [{"domain": "macOS", "introduced": {"major": 12, "minor": 1}},"#
            + #" {"isUnconditionallyDeprecated": true, "renamed": "g()"}]"#
        let symbol = try Compiler.Symbol.Graph(parsing: Array(Self.symbol("", more: more).utf8)).symbols[0]
        #expect(symbol.spi)
        #expect(symbol.availability == "* deprecated renamed g(); macOS introduced 12.1")
    }
}

extension `Compiler.Symbol.Graph Tests` {
    @Test
    func `A symbol keeps the line of its declaration, counted from one, and zero without a position`() throws {
        let more = #", "location": {"uri": "file:///box/Sources/Box/Box.swift", "position": {"line": 6, "character": 31}}"#
        let placed = try Compiler.Symbol.Graph(parsing: Array(Self.symbol("", more: more).utf8)).symbols[0]
        #expect(placed.line == 7)
        let graph = try Compiler.Symbol.Graph(parsing: Array(Self.graph.utf8))
        #expect(graph.declared[0].line == 0)
    }

    @Test
    func `What a document leaves out is empty`() throws {
        #expect(try Compiler.Symbol.Graph(parsing: Array(#"{"module": {"name": "Box"}}"#.utf8)).symbols.isEmpty)
        let bare = #"{"module": {"name": "Box"}, "symbols": [{"identifier": {"precise": "s:f"}}]}"#
        let symbol = try Compiler.Symbol.Graph(parsing: Array(bare.utf8)).symbols[0]
        #expect(symbol.components.isEmpty)
        #expect(symbol.declaration.isEmpty)
        #expect(symbol.signature.isEmpty)
    }

    @Test
    func `A conformance names a protocol of this module by its first symbol, and one of no known module by its identifier`() throws {
        let graph = try Compiler.Symbol.Graph(
            parsing: Array(
                #"""
                {"module": {"name": "Box"},
                 "symbols": [{"identifier": {"precise": "s:Box"}, "pathComponents": ["Box"]},
                             {"identifier": {"precise": "s:Lid"}, "pathComponents": ["Lid"]},
                             {"identifier": {"precise": "s:Lid"}, "pathComponents": ["Other"]}],
                 "relationships": [{"kind": "conformsTo", "source": "s:Box", "target": "s:Lid"},
                                   {"kind": "conformsTo", "source": "s:Box", "target": "s:Unknown"}]}
                """#.utf8
            )
        )
        #expect(graph.conformances(of: graph.symbols[0]).map(\.protocol) == ["Lid", "s:Unknown"])
    }

    static func line(_ number: String) throws -> Text.Line.Number {
        let more = #", "location": {"uri": "file:///Box.swift", "position": {"line": \#(number), "character": 0}}"#
        return try Compiler.Symbol.Graph(parsing: Array(symbol("", more: more).utf8)).symbols[0].line
    }

    @Test
    func `A position no file can have gives no line`() throws {
        #expect(try Self.line("9223372036854775807") == 0)
        #expect(try Self.line("9223372036854775806") == 9_223_372_036_854_775_807)
        #expect(try Self.line("-2") == 0)
        #expect(try Self.line("0") == 1)
    }

    @Test
    func `A document that is no JSON is refused`() {
        let error = #expect(throws: Compiler.Symbol.Graph.Error.self) {
            try Compiler.Symbol.Graph(parsing: Array("{".utf8))
        }
        guard case .json? = error else {
            Issue.record("expected json, got \(String(describing: error))")
            return
        }
    }

    @Test
    func `A symbol without an identifier is left out, and a kind keeps a name that is not Swift's`() throws {
        let text =
            #"{"module": {"name": "Box"}, "symbols": [{"pathComponents": ["Box"]},"#
            + #" {"identifier": {"precise": "c:Lid"}, "kind": {"identifier": "c.struct"}, "accessLevel": "open"}]}"#
        let symbols = try Compiler.Symbol.Graph(parsing: Array(text.utf8)).symbols
        #expect(symbols.map(\.identifier) == ["c:Lid"])
        #expect(symbols[0].kind == "c.struct")
        #expect(symbols[0].access == "open")
        #expect(!symbols[0].spi)
    }

    @Test
    func `An availability names each version it has and whether the symbol is unavailable`() throws {
        let more =
            #", "availability": [{"domain": "iOS", "introduced": {"major": 13}, "deprecated": {"major": 14, "minor": 2, "patch": 1},"#
            + #" "obsoleted": {"major": 15, "minor": 0}, "renamed": "g()"}, {"domain": "Linux", "isUnconditionallyUnavailable": true}]"#
        let symbol = try Compiler.Symbol.Graph(parsing: Array(Self.symbol("", more: more).utf8)).symbols[0]
        #expect(symbol.availability == "Linux unavailable; iOS introduced 13 deprecated 14.2.1 obsoleted 15.0 renamed g()")
    }

    @Test
    func `A signature leaves out an owner a type names, and keeps what stands before it`() throws {
        let type = #"{"kind": "typeIdentifier", "spelling": "Error", "preciseIdentifier": "s:s5ErrorP"}"#
        #expect(try Self.signature(#"{"kind": "text", "spelling": "(Outer.Inner."}, \#(type)"#) == "(<s:s5ErrorP>")
        #expect(try Self.signature(#"{"kind": "text", "spelling": "Outer"}, {"kind": "text", "spelling": "."}, \#(type)"#) == "<s:s5ErrorP>")
        #expect(try Self.signature(#"{"kind": "text", "spelling": "(Outer"}, {"kind": "text", "spelling": "."}, \#(type)"#) == "(<s:s5ErrorP>")
        #expect(try Self.signature(#"{"kind": "text", "spelling": "."}, \#(type)"#) == "<s:s5ErrorP>")
        #expect(try Self.signature(#"{"kind": "text", "spelling": "Int..."}, \#(type)"#) == "Int...<s:s5ErrorP>")
    }

    @Test
    func `A synthesized symbol is not declared, wherever its identifier holds the mark`() {
        func declared(_ identifier: String, at location: String = "file:///Box.swift") -> Bool {
            Compiler.Symbol(identifier: identifier, kind: "func", components: [], declaration: "", location: location).isDeclared
        }
        #expect(declared("s:f"))
        #expect(!declared("s:f", at: ""))
        #expect(!declared("::SYNTHESIZED::"))
        #expect(!declared("s:f::SYNTHESIZED::s:Box"))
        #expect(declared("s:f::SYNTHESIZED:"))
    }

    @Test
    func `A conformance without requirements is its protocol's name alone`() {
        #expect(Compiler.Symbol.Conformance(protocol: "Lid").description == "Lid")
        #expect(Compiler.Symbol.Conformance(protocol: "Lid", requirements: "Value: Lid").description == "Lid where Value: Lid")
    }
}
