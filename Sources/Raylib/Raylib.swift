// Raylib: raylib for Swift.
//
// The whole C API comes through CRaylib unchanged, with raymath and rlgl. The Swift layer
// adds what Swift can't import from the header on its own:
//
// - Main-actor isolation for the functions that touch raylib's global state, the window or
//   the GPU, from CRaylib's generated CRaylibIsolation.h; `Image` and `Wave` are
//   `Sendable`, in Sendable.swift, so they can be loaded on another thread.
// - Enums as Swift enums and option sets with camel-case cases (`KeyboardKey.space`,
//   `ConfigFlags.msaa4xHint`), from the generated CRaylib.apinotes.
// - The color macros as `Color` constants (`Color.rayWhite`), in Generated/Colors.swift.
// - Overloads that take `Int` where raylib takes a C `int`, and those types where the `int`
//   holds an enum value (`IsKeyDown(.space)`), and return a copied `String` where raylib
//   returns a C string it keeps, in Generated/Overloads.swift.
// - Struct fields that hold an enum as an `int` (`Camera3D.projection`) as that enum, other
//   `int` fields (`Texture.width`) as `Int`, and fixed-size `char` arrays
//   (`ModelAnimation.name`) as a `String`, in
//   Generated/Fields.swift; the API notes rename the C fields to make room.
// - FilePathList's paths as Swift strings, in FilePathList.swift.
// - Subscripts that take the enum for a shader's locations and a material's maps, and
//   raylib's alias names for them (`.diffuse`), in ShaderLocations.swift and MaterialMaps.swift.
// - TextInsert and TextInsertAlloc, written in Swift because raylib 6.0's read past their
//   text, in TextInsert.swift.
// - TextFormat, which C exports as a variadic function Swift can't call, in TextFormat.swift.
// - TraceLog, variadic too, taking finished text, and SetTraceLogCallback, whose callback
//   gets the finished message instead of a va_list, in TraceLog.swift.
// - DEG2RAD and RAD2DEG, below.

@_exported import CRaylib

// raylib defines these as macros built from another macro (`PI/180.0f`). Swift imports
// only macros that are plain values, such as PI, so they're defined here from it.

/// Multiplies an angle in degrees to give radians, as raylib's `DEG2RAD` macro does.
public let DEG2RAD: Float = PI / 180.0
/// Multiplies an angle in radians to give degrees, as raylib's `RAD2DEG` macro does.
public let RAD2DEG: Float = 180.0 / PI
