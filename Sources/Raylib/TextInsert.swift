// raylib 6.0's TextInsert copies the text after the insertion from the wrong index: it
// drops as many characters as it inserted and reads that far past the end of the text.
// This one does the same job in Swift, so raylib's is never called. The C function is
// still there as TextInsertRawValue.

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
