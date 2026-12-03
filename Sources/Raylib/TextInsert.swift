// raylib 6.0's TextInsert and TextInsertAlloc copy the text after the insertion from the
// wrong index: they drop as many characters as they inserted and read that far past the
// end of the text. These do the same jobs in Swift, so raylib's are never called. The C
// functions are still there as TextInsertRawValue and TextInsertAllocRawValue.

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#elseif canImport(ucrt)
import ucrt
#endif

/// Inserts `insert` into `text` at a byte offset, like raylib's `TextInsert`.
///
/// ```swift
/// TextInsert("rylib", "a", 1)  // "raylib"
/// ```
///
/// As in raylib, `position` counts UTF-8 bytes, not characters. A position past either end
/// is clamped to it, where raylib's reads outside the text. A position inside a multibyte
/// character splits it, and the broken bytes come out as U+FFFD. Unlike raylib's, the result
/// has no 1023-byte limit.
public func TextInsert(_ text: String, _ insert: String, _ position: Int) -> String {
    let bytes = Array(text.utf8)
    let index = min(max(position, 0), bytes.count)
    var result = Array(bytes[..<index])
    result.append(contentsOf: insert.utf8)
    result.append(contentsOf: bytes[index...])
    return String(decoding: result, as: UTF8.self)
}

/// Inserts `insert` into `text` at a byte offset into new memory, like raylib's
/// `TextInsertAlloc`. Free the result with `MemFree()`.
///
/// It takes and returns C strings, as raylib's does, and allocates with `MemAlloc()`, so
/// code written for raylib's works unchanged. `position` counts bytes and is clamped to
/// the text, where raylib's reads outside it.
///
/// - Returns: The joined text, or `nil` if the memory can't be allocated or the result
///   would be 4 GiB or more (`MemAlloc` takes a 32-bit size).
public func TextInsertAlloc(
    _ text: UnsafePointer<CChar>, _ insert: UnsafePointer<CChar>, _ position: Int
) -> UnsafeMutablePointer<CChar>? {
    let textLength = strlen(text)
    let insertLength = strlen(insert)
    let index = min(max(position, 0), textLength)
    let (length, overflowed) = textLength.addingReportingOverflow(insertLength)
    guard !overflowed, length < Int(UInt32.max), let memory = MemAlloc(length + 1) else { return nil }

    let result = memory.bindMemory(to: CChar.self, capacity: length + 1)
    result.update(from: text, count: index)
    (result + index).update(from: insert, count: insertLength)
    (result + index + insertLength).update(from: text + index, count: textLength - index)
    result[length] = 0
    return result
}
