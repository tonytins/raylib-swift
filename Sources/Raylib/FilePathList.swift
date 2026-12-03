// A FilePathList holds its paths as a C array of C strings. This copies them out, so
// reading the list doesn't take a loop and a force unwrap at every call site.

extension FilePathList {
    /// The paths, copied into Swift strings.
    ///
    /// ```swift
    /// let files = LoadDroppedFiles()
    /// let paths = files.strings
    /// UnloadDroppedFiles(files)
    /// ```
    ///
    /// The strings are copies, so they stay valid after the list is unloaded. Unloading is
    /// still yours to do, as in C. Invalid UTF-8 in a path is replaced, so a path like that
    /// won't round-trip to the file system.
    public var strings: [String] {
        guard let paths else { return [] }
        return (0..<Int(count)).compactMap { index in paths[index].map { String(cString: $0) } }
    }
}
