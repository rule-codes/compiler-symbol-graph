public import Compiler
import JSON

extension Compiler.Symbol {
    public struct Graph: Hashable, Sendable {
        public let module: String
        public let symbols: [Compiler.Symbol]
        public let relationships: [Compiler.Symbol.Relationship]

        public init(module: String, symbols: [Compiler.Symbol], relationships: [Compiler.Symbol.Relationship]) {
            self.module = module
            self.symbols = symbols
            self.relationships = relationships
        }
    }
}

extension Compiler.Symbol.Graph {
    public init(parsing bytes: [Swift.UInt8]) throws(Error) {
        let graph: JSON
        do throws(JSON.Error) {
            graph = try JSON.parse(Swift.String(decoding: bytes, as: Swift.UTF8.self))
        } catch {
            throw .json("\(error)")
        }
        let module = Swift.String(graph["module"]["name"])
        guard !module.isEmpty else { throw .module }
        let symbols: [Compiler.Symbol] = (graph["symbols"].array ?? []).compactMap { entry in
            let identifier = Swift.String(entry["identifier"]["precise"])
            guard !identifier.isEmpty else { return nil }
            let kind = Swift.String(entry["kind"]["identifier"])
            return Compiler.Symbol(
                identifier: identifier,
                kind: kind.hasPrefix("swift.") ? Swift.String(kind.dropFirst(6)) : kind,
                components: (entry["pathComponents"].array ?? []).map { Swift.String($0) },
                access: Swift.String(entry["accessLevel"]),
                declaration: (entry["declarationFragments"].array ?? []).map { Swift.String($0["spelling"]) }.joined(),
                requirements: Self.requirements(entry["swiftExtension"]["constraints"]),
                location: Swift.String(entry["location"]["uri"])
            )
        }
        let relationships: [Compiler.Symbol.Relationship] = (graph["relationships"].array ?? []).map { entry in
            Compiler.Symbol.Relationship(
                kind: Swift.String(entry["kind"]),
                source: Swift.String(entry["source"]),
                target: Swift.String(entry["target"]),
                fallback: Swift.String(entry["targetFallback"]),
                requirements: Self.requirements(entry["swiftConstraints"])
            )
        }
        self.init(module: module, symbols: symbols, relationships: relationships)
    }

    static func requirements(_ constraints: JSON) -> Swift.String {
        (constraints.array ?? []).map { constraint in
            let lhs = Swift.String(constraint["lhs"])
            let rhs = Swift.String(constraint["rhs"])
            return Swift.String(constraint["kind"]) == "sameType" ? lhs + " == " + rhs : lhs + ": " + rhs
        }.joined(separator: ", ")
    }
}

extension Compiler.Symbol.Graph {
    public var declared: [Compiler.Symbol] {
        symbols.filter(\.isDeclared)
    }

    public func conformances(of symbol: Compiler.Symbol) -> [Compiler.Symbol.Conformance] {
        let names = Swift.Dictionary(symbols.map { ($0.identifier, $0.name) }, uniquingKeysWith: { first, _ in first })
        return relationships.filter { $0.kind == "conformsTo" && $0.source == symbol.identifier }.map { relationship in
            Compiler.Symbol.Conformance(
                protocol: relationship.fallback.isEmpty ? names[relationship.target] ?? relationship.target : relationship.fallback,
                requirements: relationship.requirements
            )
        }
    }
}
