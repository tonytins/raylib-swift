// raylib's TraceLog is a C variadic function, which Swift can't import. This one takes
// finished text; use string interpolation for the values.

/// Logs a message through raylib, like raylib's `TraceLog`.
///
/// ```swift
/// TraceLog(.info, "Loaded \(count) textures")
/// ```
///
/// The message goes through raylib's logging, so it honors `SetTraceLogLevel()` and reaches
/// a callback set with `SetTraceLogCallback()`, unlike `print()`. The text is logged as
/// written: it isn't a format, so a `%` in it needs no escaping.
///
/// As in C, a message at `.fatal` level ends the program after logging.
public func TraceLog(_ logLevel: TraceLogLevel, _ text: String) {
    CRaylibTraceLogText(Int32(truncatingIfNeeded: logLevel.rawValue), text)
}
