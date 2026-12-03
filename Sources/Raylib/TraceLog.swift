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

/// The handler `SetTraceLogCallback` installed, read on raylib's logging path.
nonisolated(unsafe) private var traceLogHandler: (@Sendable (TraceLogLevel, String) -> Void)?

/// Sends raylib's log messages to `callback` instead of standard output, like raylib's
/// `SetTraceLogCallback`.
///
/// ```swift
/// SetTraceLogCallback { level, message in
///     logger.log(level: level == .error ? .error : .info, "\(message)")
/// }
/// ```
///
/// raylib's callback receives a C format and a `va_list`, which Swift can't receive on
/// Linux. This one gets the finished message and its level instead, on every platform.
/// The message has no level prefix (raylib's own output adds `INFO: ` and so on) and no
/// trailing newline. Pass `nil` to restore raylib's own output.
///
/// raylib calls the callback on whichever thread logs, which can be its audio thread, so
/// the callback is `@Sendable`. Set it before starting other threads, as raylib's own
/// callback pointer isn't synchronized either. Only messages at or above the level set
/// with `SetTraceLogLevel()` arrive, and raylib still ends the program after a `.fatal`
/// one.
///
/// The C function is `SetTraceLogCallbackRawValue`.
public func SetTraceLogCallback(_ callback: (@Sendable (TraceLogLevel, String) -> Void)?) {
    traceLogHandler = callback
    if callback == nil {
        CRaylibSetTraceLogTextCallback(nil)
    } else {
        CRaylibSetTraceLogTextCallback(forwardTraceLog)
    }
}

/// The C callback `SetTraceLogCallback` installs: a plain function, so C can call it.
private func forwardTraceLog(_ level: Int32, _ text: UnsafePointer<CChar>?) {
    guard let text, let handler = traceLogHandler else { return }
    // The enum is imported open, so any raw value converts; the unwrap can't fail.
    let logLevel = TraceLogLevel(rawValue: TraceLogLevel.RawValue(truncatingIfNeeded: level))!
    handler(logLevel, String(cString: text))
}
