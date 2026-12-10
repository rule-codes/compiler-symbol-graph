public import Compiler

extension Compiler.Symbol.Graph {
    public enum Error: Swift.Error, Hashable, Sendable {
        case json(String)
        case module
    }
}
