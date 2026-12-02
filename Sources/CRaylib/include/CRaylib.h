// The headers Swift imports as CRaylib. The raylib sources don't include this file.
#ifndef CRAYLIB_H
#define CRAYLIB_H

#include "../raylib/raylib.h"

// Without an implementation define, raymath declares plain C99 inline functions;
// static inline gives Swift its own copy of each and keeps the symbols out of the link.
#define RAYMATH_STATIC_INLINE
#include "../raylib/raymath.h"

#include "../raylib/rlgl.h"

// Declarations only: rcore.c defines RCAMERA_IMPLEMENTATION and builds the functions.
#include "../raylib/rcamera.h"

// TraceLog is variadic, which Swift can't import, and raylib has no va_list version.
// This passes finished text through "%s", so a '%' in it prints as written. Raylib's
// Swift TraceLog calls it; use that instead.
static inline void CRaylibTraceLogText(int logLevel, const char *text) {
    TraceLog(logLevel, "%s", text);
}

#endif
