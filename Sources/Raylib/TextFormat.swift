// raylib's TextFormat is a C variadic function, which Swift can't import. This one takes
// Swift's CVarArg values instead and formats them with the C library's vsnprintf, as
// raylib does.

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#elseif canImport(ucrt)
import ucrt
#endif

/// Formats text the way C's `printf` does, like raylib's `TextFormat`.
///
/// ```swift
/// DrawText(TextFormat("Frame time: %02.02f ms", GetFrameTime()), 10, 30, 20, .darkGray)
/// ```
///
/// It differs from raylib's in two ways. It returns a Swift `String` that you own,
/// instead of one of four reused static buffers. And it has no length limit; raylib cuts
/// its result at 1024 bytes.
///
/// The format is passed to C unchanged, so its rules are C's:
///
/// - `%i` and `%d` read a 32-bit C `int`. Pass an `Int32`, or use `%ld` for Swift's
///   64-bit `Int`.
/// - `%f` takes a `Float` or a `Double`.
/// - `%s` takes a C string pointer, not a Swift `String`. Use string interpolation for
///   Swift strings: `"Name: \(name)"`.
///
/// For plain values, interpolation is simpler: `"Score: \(score)"`.
///
/// - Returns: The formatted text, or an empty string if the C library reports a
///   formatting error (an invalid multibyte character in the format, for instance).
public func TextFormat(_ format: String, _ arguments: any CVarArg...) -> String {
    // A va_list can't be read twice on every platform, so each pass gets its own.
    let count = withVaList(arguments) { vsnprintf(nil, 0, format, $0) }
    guard count >= 0 else { return "" }
    var buffer = [CChar](repeating: 0, count: Int(count) + 1)
    let written = buffer.withUnsafeMutableBufferPointer { output in
        withVaList(arguments) { vsnprintf(output.baseAddress, output.count, format, $0) }
    }
    guard written >= 0 else { return "" }
    return String(decoding: buffer.prefix(Int(written)).map { UInt8(bitPattern: $0) }, as: UTF8.self)
}
