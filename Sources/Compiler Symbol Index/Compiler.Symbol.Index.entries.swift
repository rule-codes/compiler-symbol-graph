#if Index
    internal import Compiler
    internal import Compiler_Symbol_Graph
    internal import LLVM_Bitcode_File_Format

    extension Compiler.Symbol.Index {
        static func entries(of bytes: [Swift.UInt8], signature: Swift.Character) throws(Error) -> [LLVM::LLVM.BitcodeFileFormat.Record] {
            if bytes.starts(with: "CIDX".utf8) { throw .compressed }
            guard bytes.starts(with: "IDX\(signature)".utf8) else { throw .signature }
            let entries: [LLVM::LLVM.BitcodeFileFormat.Record]
            do throws(LLVM::LLVM.BitcodeFileFormat.Error) {
                entries = try LLVM::LLVM.BitcodeFileFormat.records(in: bytes)
            } catch {
                throw .malformed
            }
            for entry in entries where entry.block == 8 && entry.code == 0 {
                guard entry.values.first == 5 else { throw .version(entry.values.first ?? 0) }
            }
            return entries
        }
    }
#endif
