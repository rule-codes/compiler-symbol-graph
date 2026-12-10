# compiler-symbol-graph

Use this package when a tool reads the symbol graph the Swift compiler writes (`swift package dump-symbol-graph`, or `-emit-symbol-graph`) and needs what a module declares: each symbol with its declaration and its conformances. Start from `Compiler.Symbol.Graph(parsing:)` with the bytes of one `.symbols.json` file, then read `declared` and `conformances(of:)`.

## Laws

- `declared` holds only the symbols the module's own sources declare: a symbol with no source location (from a module it re-exports) and a synthesized member are left out.
- `declared(in:)` keeps of those only the symbols whose file is in the directory given: a module's own target directory leaves out what it re-exports from a module of the same package, or that the platform gives a location.
- A symbol's `declaration` is its declaration fragments joined as written; `requirements` is the `where` clause of the extension that declares it, or empty.
- A conformance names its protocol by the graph's fallback name, else by the name of the symbol the graph holds, else by its identifier; its `requirements` are the conditions under which it holds.
- A document that is no JSON, or that names no module, is refused with `Compiler.Symbol.Graph.Error`.
