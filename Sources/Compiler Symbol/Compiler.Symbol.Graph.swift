public import Compiler
import JSON
public import Path
import Text

extension Compiler.Symbol {
    @frozen public struct Graph: Hashable {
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
                requirements: Self.constraints(entry["swiftExtension"]["constraints"]),
                constraints: Self.constraints(entry["swiftGenerics"]["constraints"]),
                location: Swift.String(entry["location"]["uri"]),
                line: Swift.Int(entry["location"]["position"]["line"]).flatMap { $0 < .max ? Text.Line.Number(exactly: $0 + 1) : nil } ?? 0,
                signature: Compiler.Symbol.Signature(entry["declarationFragments"]).text,
                availability: Self.availability(entry["availability"]),
                spi: Swift.Bool(entry["spi"]) ?? false
            )
        }
        let relationships: [Compiler.Symbol.Relationship] = (graph["relationships"].array ?? []).map { entry in
            Compiler.Symbol.Relationship(
                kind: Swift.String(entry["kind"]),
                source: Swift.String(entry["source"]),
                target: Swift.String(entry["target"]),
                fallback: Swift.String(entry["targetFallback"]),
                requirements: Self.constraints(entry["swiftConstraints"]).joined(separator: ", ")
            )
        }
        self.init(module: module, symbols: symbols, relationships: relationships)
    }

    static func availability(_ entries: JSON) -> Swift.String {
        (entries.array ?? []).map { entry in
            var text = Swift.String(entry["domain"])
            if text.isEmpty { text = "*" }
            for key in ["introduced", "deprecated", "obsoleted"] {
                let version = entry[key]
                guard Swift.Int(version["major"]) != nil else { continue }
                let parts = ["major", "minor", "patch"].compactMap { Swift.Int(version[$0]) }.map { "\($0)" }
                text += " \(key) \(parts.joined(separator: "."))"
            }
            if Swift.Bool(entry["isUnconditionallyDeprecated"]) == true { text += " deprecated" }
            if Swift.Bool(entry["isUnconditionallyUnavailable"]) == true { text += " unavailable" }
            let renamed = Swift.String(entry["renamed"])
            if !renamed.isEmpty { text += " renamed \(renamed)" }
            return text
        }.sorted().joined(separator: "; ")
    }

    static func constraints(_ constraints: JSON) -> [Swift.String] {
        (constraints.array ?? []).map { constraint in
            let lhs = Swift.String(constraint["lhs"])
            let rhs = Swift.String(constraint["rhs"])
            return Swift.String(constraint["kind"]) == "sameType" ? lhs + " == " + rhs : lhs + ": " + rhs
        }
    }
}

extension Compiler.Symbol.Graph {
    public var declared: [Compiler.Symbol] {
        symbols.filter({ $0.isDeclared })
    }

    public func declared(in directory: Path) -> [Compiler.Symbol] {
        let text = directory.portable
        let prefix = text.hasSuffix("/") ? text : text + "/"
        return symbols.filter { $0.isDeclared && Self.file($0.location)?.hasPrefix(prefix) == true }
    }

    static func file(_ location: Swift.String) -> Swift.String? {
        guard location.hasPrefix("file://") else { return nil }
        do throws(Path.Error) {
            return try Path(validating: Swift.String(location.dropFirst(7))).portable
        } catch {
            return nil
        }
    }

    public func conformances(of symbol: Compiler.Symbol, among graphs: [Compiler.Symbol.Graph] = []) -> [Compiler.Symbol.Conformance] {
        var conformances: [Compiler.Symbol.Conformance] = []
        lazy var names = Dictionary(symbols.lazy.map { ($0.identifier, $0.name) }, uniquingKeysWith: { first, _ in first })
        for relationship in relationships where relationship.kind == "conformsTo" && relationship.source == symbol.identifier {
            var name = relationship.fallback
            if name.isEmpty {
                name =
                    names[relationship.target]
                    ?? graphs.lazy.flatMap({ $0.symbols }).first { $0.identifier == relationship.target }?.name
                    ?? relationship.target
            }
            conformances.append(Compiler.Symbol.Conformance(protocol: name, requirements: relationship.requirements))
        }
        return conformances
    }
}
