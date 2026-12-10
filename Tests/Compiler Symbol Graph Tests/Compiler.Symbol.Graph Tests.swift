import Compiler
import Compiler_Symbol_Graph
import Testing

@Suite
struct `Compiler.Symbol.Graph Tests` {
    static let graph = #"""
        {"metadata": {}, "module": {"name": "Box"},
         "symbols": [
          {"kind": {"identifier": "swift.struct"}, "identifier": {"precise": "s:3BoxAAV"}, "pathComponents": ["Box"],
           "accessLevel": "public", "location": {"uri": "file:///box/Sources/Box/Box.swift"},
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
        #expect(graph.declared[1].requirements == "Value: Equatable, Value.Element == Int")
    }

    @Test
    func `A conformance names its protocol and its requirements`() throws {
        let graph = try Compiler.Symbol.Graph(parsing: Array(Self.graph.utf8))
        let conformances = graph.conformances(of: graph.declared[0])
        #expect(conformances.map(\.description) == ["Swift.Sendable where Value: Sendable", "Carrier"])
        #expect(graph.conformances(of: graph.declared[1]).isEmpty)
    }

    @Test
    func `A document without a module is refused`() {
        #expect(throws: Compiler.Symbol.Graph.Error.module) {
            try Compiler.Symbol.Graph(parsing: Array(#"{"symbols": []}"#.utf8))
        }
    }
}
