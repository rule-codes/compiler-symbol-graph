import Compiler
import JSON

extension Compiler.Symbol.Signature {
    enum Piece {
        case text(Swift.String)
        case type(Swift.String)
    }
}
