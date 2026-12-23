public import Compiler
import JSON

extension Compiler.Symbol {
    @frozen public struct Signature: Hashable, Sendable {
        public let text: String

        public init(text: String) {
            self.text = text
        }
    }
}

extension Compiler.Symbol.Signature {

    init(_ fragments: JSON) {
        var pieces: [Piece] = []
        var declared: [Swift.String: Swift.Int] = [:]
        for fragment in fragments.array ?? [] {
            let kind = Swift.String(fragment["kind"])
            let identifier = Swift.String(fragment["preciseIdentifier"])
            if kind == "internalParam" { continue }
            let spelling = Swift.String(fragment["spelling"])
            if kind == "genericParameter", declared[spelling] == nil { declared[spelling] = declared.count }
            let refers = kind == "typeIdentifier" && (identifier.isEmpty || identifier.hasSuffix("mfp"))
            if kind == "genericParameter" || refers, let place = declared[spelling] {
                pieces.append(.text("#\(place)"))
                continue
            }
            guard kind == "typeIdentifier", !identifier.isEmpty, !identifier.hasSuffix("mfp") else {
                let text = Swift.String(spelling.filter { !$0.isWhitespace })
                if !text.isEmpty { pieces.append(.text(text)) }
                continue
            }
            Self.unqualify(&pieces)
            pieces.append(.type(identifier))
        }
        self.init(
            text: pieces.map { piece in
                switch piece {
                case .text(let text): text
                case .type(let identifier): "<\(identifier)>"
                }
            }.joined()
        )
    }

    static func unqualify(_ pieces: inout [Piece]) {
        while case .text(var text)? = pieces.last, text.hasSuffix("."), !text.hasSuffix("..") {
            pieces.removeLast()
            text.removeLast()
            if !text.isEmpty {
                Self.trim(&text)
                if !text.isEmpty { pieces.append(.text(text)) }
                continue
            }
            switch pieces.popLast() {
            case .text(var owner)?:
                Self.trim(&owner)
                if !owner.isEmpty { pieces.append(.text(owner)) }

            case .type?, nil:
                break
            }
        }
    }

    static func trim(_ text: inout Swift.String) {
        while let last = text.last, last.isLetter || last.isNumber || last == "_" { text.removeLast() }
    }
}
