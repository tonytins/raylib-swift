// Formats raylib's trace log messages in C, so Swift's callback gets finished text.
// raylib's TraceLogCallback takes a va_list, and on Linux Swift can't write a C function
// that receives one.

#include <stdarg.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>

#include "include/CRaylib.h"

// Read on whichever thread logs, so it's atomic. Swift's SetTraceLogCallback serializes
// the writes.
static _Atomic(CRaylibTraceLogTextCallback) textCallback = NULL;

static void FormatAndForward(int logLevel, const char *format, va_list args)
{
    CRaylibTraceLogTextCallback callback = atomic_load(&textCallback);
    if ((callback == NULL) || (format == NULL)) return;

    // Most messages fit on the stack; a longer one gets a heap buffer of its exact size.
    char stackBuffer[512];
    va_list copy;
    va_copy(copy, args);
    int length = vsnprintf(stackBuffer, sizeof(stackBuffer), format, copy);
    va_end(copy);

    if (length < 0) return;  // A formatting error: there's no message to pass on
    if ((size_t)length < sizeof(stackBuffer))
    {
        callback(logLevel, stackBuffer);
        return;
    }

    char *heapBuffer = malloc((size_t)length + 1);
    if (heapBuffer == NULL)
    {
        callback(logLevel, stackBuffer);  // Out of memory: pass on what fit, cut short
        return;
    }
    vsnprintf(heapBuffer, (size_t)length + 1, format, args);
    callback(logLevel, heapBuffer);
    free(heapBuffer);
}

void CRaylibSetTraceLogTextCallback(CRaylibTraceLogTextCallback callback)
{
    atomic_store(&textCallback, callback);
    SetTraceLogCallback((callback != NULL)? FormatAndForward : NULL);
}
