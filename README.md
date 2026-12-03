# raylib-swift

[raylib](https://www.raylib.com) for Swift, kept current by automation.

raylib-swift tries to be raylib as you know it, written the way Swift is written.
Function names, argument order, and the shape of a program stay raylib's, so raylib's
examples, cheatsheet, and tutorials carry over line by line. Where C's types work against
Swift (an `int` standing in for an enum, `Int32` where Swift uses `Int`, a color that's a
macro, a function that's variadic), the Swift layer uses Swift's own types instead.
Nothing is hidden: the whole C API is there, with raymath and rlgl, and where a Swift
version had to take a C function's name, the C one is still a call away under a
`RawValue` suffix. [Swift and C](#swift-and-c) covers where the two differ.

raylib is vendored as source and built by SwiftPM, so there's nothing to install
besides the system headers under [Requirements](#requirements).

```swift
import Raylib

SetConfigFlags([.vsyncHint, .windowResizable])
InitWindow(800, 450, "raylib-swift - basic window")
SetTargetFPS(60)

while !WindowShouldClose() {
    BeginDrawing()
    ClearBackground(.rayWhite)
    DrawText("Congrats! You created your first window!", 190, 200, 20, .lightGray)
    EndDrawing()
}

CloseWindow()
```

The vendored raylib version is in [`RAYLIB_VERSION`](RAYLIB_VERSION).

## Using it

```swift
// swift-tools-version: 6.2
// Package.swift
dependencies: [
    .package(url: "https://github.com/tonytins/raylib-swift", branch: "main"),
],
targets: [
    .executableTarget(
        name: "MyGame",
        dependencies: [.product(name: "Raylib", package: "raylib-swift")],
        swiftSettings: [.defaultIsolation(MainActor.self)]
    ),
]
```

raylib's drawing, input and window functions are on the main actor
([Threads](#threads)). `defaultIsolation` puts a game's own functions and types there
too, so they can call raylib without each one saying `@MainActor`. It needs Swift 6.2;
with 6.1, mark them yourself.

Run the example with `swift run basic-window`.

### Requirements

Swift 6.1 or later, macOS 15 or later on a Mac, and on Linux the X11 and GL development
headers. raylib loads OpenGL and audio at run time, so nothing else needs to be installed.

| System | Install |
| --- | --- |
| Debian, Ubuntu | `sudo apt install libx11-dev libxrandr-dev libxinerama-dev libxcursor-dev libxi-dev libxext-dev libgl1-mesa-dev` |
| Fedora | `sudo dnf install libX11-devel libXrandr-devel libXinerama-devel libXcursor-devel libXi-devel libXext-devel mesa-libGL-devel` |
| Fedora Atomic (Bazzite, Bluefin, Aurora) | Build in a Distrobox with the Fedora or Ubuntu packages above, or use Homebrew's (below) |
| macOS | Nothing; the frameworks ship with the OS |

With Homebrew on Linux (`brew install libx11 libxrandr libxinerama libxcursor libxi mesa xorgproto`),
point the compiler at its headers. `xorgproto` isn't linked into Homebrew's prefix, so it
needs its own entry:

```sh
export CPATH="$(brew --prefix)/include:$(brew --prefix xorgproto)/include"
export LIBRARY_PATH="$(brew --prefix)/lib"
```

The built program loads the system's `libX11.so.6` at run time, not Homebrew's.

## Swift and C

A generated Swift layer sits on top of the C API and adds what Swift can't import from
raylib's header on its own. Everything else is raylib's, unchanged.

| raylib (C) | Swift |
| --- | --- |
| `KEY_SPACE`, `MOUSE_BUTTON_LEFT` | `KeyboardKey.space`, `MouseButton.left` |
| `FLAG_VSYNC_HINT \| FLAG_MSAA_4X_HINT` | `[.vsyncHint, .msaa4xHint]` (an `OptionSet`) |
| `RAYWHITE`, `LIGHTGRAY` (compound-literal macros) | `Color.rayWhite`, `Color.lightGray` |
| `IsKeyDown(KEY_SPACE)` (takes an `int`) | `IsKeyDown(.space)` |
| `DrawText(text, x, y, 20, color)` (C `int`, imported as `Int32`) | the same call with `Int` values; `MeasureText` returns `Int` |
| `GetScreenWidth()`, `GetFPS()`, `TextLength(text)` (return `int` or `unsigned int`) | return `Int` |
| `int key = GetKeyPressed()` (0 when the queue is empty) | `while let key = GetKeyPressed()`, a `KeyboardKey?`; likewise `GetCharPressed()` (`Unicode.Scalar?`) and `GetGamepadButtonPressed()` (`GamepadButton?`) |
| `GetGestureDetected()` (returns an `int`) | returns a `Gesture` option set, empty when there's no gesture |
| `Vector2Add(a, Vector2Scale(b, 2))` | `a + b * 2`, plus `Vector2.zero` and `.one`, and the same for `Vector3` |
| `TextFormat("%02.02f ms", t)` (variadic, so Swift can't import it) | `TextFormat("%02.02f ms", t)`, returning a `String` |
| `const char *ext = GetFileExtension(path)`, `TextToUpper(text)` (pointers into raylib's buffers) | return a Swift `String` you own; `String?` where `NULL` means something (`GetFileExtension`, `GetClipboardText`, `GetKeyName`) |
| `anim.name`, `bone.name` (a `char[32]`, which Swift sees as a 32-element tuple) | a `String` |
| `for (int i = 0; i < files.count; i++) files.paths[i]` | `files.strings`, an array of copies |
| `shader.locs[SHADER_LOC_VECTOR_VIEW] = GetShaderLocation(shader, "viewPos")` | `shader[.vectorView] = GetShaderLocation(shader, "viewPos")`, in `Int` |
| `model.materials[0].maps[MATERIAL_MAP_DIFFUSE].texture = t` | `model.materials[0].maps[.diffuse].texture = t`; `.diffuse` and `.specular` are raylib's other names for `.albedo` and `.metalness`, as `.mapDiffuse` is for `.mapAlbedo` |
| `TraceLog(LOG_WARNING, "Loaded %i", n)` (variadic) | `TraceLog(.warning, "Loaded \(n)")`, taking finished text; it honors `SetTraceLogLevel()` and callbacks, unlike `print()` |
| `SetTraceLogCallback(cb)`, where `cb` gets a format and a `va_list` | `SetTraceLogCallback { level, message in … }`, with a `TraceLogLevel` and the finished message, on every platform (Swift can't receive a `va_list` on Linux) |
| `LoadFontData(..., FONT_SDF, &count)` (an `int` holding a `FontType`) | `LoadFontData(..., .sdf, &count)` |
| `camera.projection = CAMERA_PERSPECTIVE` (an `int` field) | `camera.projection = .perspective`; likewise `Image.format`, `Texture.format`, `NPatchInfo.layout` |
| `DrawTexture(t, w/2 - t.width/2, …)` (an `int` field, imported as `Int32`) | the same, in `Int`: every plain `int` field in raylib's structs, such as `Texture.width`, `Font.baseSize` and `Model.meshCount`, is an `Int`; setting one outside `Int32`'s range traps |
| `angle*DEG2RAD` (a macro built from `PI`) | `angle * DEG2RAD`, and `RAD2DEG` |

`TextFormat` passes its format to C's `vsnprintf` unchanged, so C's rules apply: `%i` reads
a 32-bit `Int32` (use `%ld` for Swift's `Int`), and `%s` takes a C string, not a Swift
`String`. For plain values, string interpolation is simpler: `"Score: \(score)"`. Unlike
raylib's, it has no 1024-byte limit and doesn't reuse static buffers.

`Int` arguments are clamped to the C type's range (`Int32`, or `UInt32` for counts and
sizes such as `LoadRandomSequence`'s) rather than trapping.

An `Int` field is a Swift property over the C field, so it can't be passed where C wants
a pointer. Pass the C field instead: `LoadFontData(…, &font.glyphCountRawValue)`. Unlike
arguments, an `Int` set on a field traps outside `Int32`'s range, since raylib reads
memory by these sizes and counts.

Every function with a Swift version has its C version renamed with a `RawValue` suffix:
`DrawTextRawValue` takes `Int32`, `GetScreenWidthRawValue()` returns it, and
`GetKeyPressedRawValue()` returns the plain key code. With both under one name, a call the
Swift version didn't fit, such as one passing `nil` or an `Int32`, quietly used the C one
instead. Now it's a compile error. If you see "'DrawText' has been renamed to
'DrawTextRawValue'", the call passes an `Int32` or a `nil` the Swift version doesn't take;
convert the argument (`Int(value)`), or call the `RawValue` form on purpose.

Pointer parameters don't take `nil`, except where raylib gives `NULL` a meaning:
`LoadFontEx(path, 32, nil, 0)` loads the default characters, as in C, and so do
`LoadFontFromMemory` and `LoadFontData`; `GetDirectoryFileCountEx` takes a `nil` filter.

Typed fields and results take any raw value, as C does, since the enums are imported
open. `Texture.format` can hold `19`, a GL depth format rlgl uses that `PixelFormat`
doesn't name; `PixelFormat(rawValue: 19)!` stores it, and `texture.format.rawValue` reads
it back. Don't rely on a `switch` over such a field covering every value.

`ColorToInt` returns `UInt32`, the same bits as C's `int`, so `ColorToInt(.red)` is
`0xE62937FF` rather than a negative number, and goes straight back into `GetColor`.

Functions that return a C string raylib keeps return a `String` copied before the call
returns. In C, most point into one static buffer the next call overwrites, so
`TextToUpper(a)` and `TextToUpper(b)` would read the same text; the copies don't.
They're `String?` only where `NULL` means something: `GetFileExtension` (no extension),
`GetClipboardText` (no text), `GetKeyName` (no printable name), `GetWorkingDirectory`
(the working directory couldn't be read), and `GetGamepadName`, which is also `nil` for
a gamepad that isn't connected, since raylib's own doesn't check the index. raylib's text
helpers (`TextReplace`, `TextToUpper` and the rest) still cut their result at 1023 bytes,
as in C; Swift's own string methods have no limit. `TextInsert` is the exception: raylib
6.0's drops characters and reads past the end of its text, so raylib-swift's is written in
Swift, with no limit, and never calls raylib's (still there as `TextInsertRawValue`).
`TextInsertAlloc` has the same bug and the same fix; it still returns C memory you free
with `MemFree()`, as raylib's does. Functions that return memory you free
(`LoadFileText`, `TextReplaceAlloc`) keep their C form.

### Threads

raylib keeps its state in global variables, its OpenGL context belongs to the thread that
opened the window, and on macOS GLFW needs the main thread. So raylib-swift puts raylib's
functions on Swift's main actor, and calling one from another thread is a compile error,
not a crash:

```swift
Task.detached {
    let image = LoadImage("map.png")   // Fine: decoding runs on any thread
    DrawTexture(texture, 0, 0, .white) // Error: main actor-isolated
}
```

Top-level code in `main.swift` is on the main actor already. Elsewhere, use `@MainActor`
or the target's `defaultIsolation` setting ([Using it](#using-it)).

A few kinds of function are free to call from anywhere, because they touch only their
arguments or decode data on the CPU:

- collision checks, spline points, and color functions;
- image loading (`LoadImage`, `LoadImageFromMemory`), generation and manipulation,
  including `ImageDraw*`, but not the ones that read the GPU (`LoadImageFromTexture`,
  `LoadImageFromScreen`) or the default font (`ImageText`, `ImageDrawText`);
- `LoadFileData`, `LoadFileText` and their `Save` and `Unload` partners; `LoadWave`,
  `WaveCopy`, `WaveFormat` and the other `Wave` functions; `LoadFontData` and
  `GenImageFontAtlas`;
- `MemAlloc`, `MemRealloc`, `MemFree`, `TraceLog` and `SetTraceLogCallback`;
- raymath, and the camera math in rcamera.h (`GetCameraForward`, `CameraYaw`).

So assets can load in the background and become textures on the main actor:

```swift
let image = await Task.detached { LoadImage("map.png") }.value
let texture = LoadTextureFromImage(image)   // On the main actor
UnloadImage(image)
```

`Image` and `Wave` are `Sendable` for this. They own their memory, which copies share, so
don't change or unload one on one thread while another uses it. All of rlgl is on the
main actor.

A function given to raylib as a C callback, such as an audio stream callback, runs on
raylib's audio thread. In a target whose default isolation is the main actor, mark it
`nonisolated`; otherwise Swift's check that it runs on the main actor stops the program.

## How it's kept current

Nothing in `Sources/Raylib/Generated/`, `Sources/CRaylib/include/CRaylib.apinotes` or
`Sources/CRaylib/include/CRaylibIsolation.h` is written by hand. `raylib-swift-gen` reads the vendored `raylib.h` and writes them:

- **`CRaylib.apinotes`** tells Swift's importer to bring each raylib enum in as a Swift
  enum (or, for `ConfigFlags` and `Gesture`, an option set) and gives every case a
  camel-case name: `KEY_LEFT_SHIFT` becomes `leftShift`. Enums are imported open, so a
  value raylib adds later can't trap a `switch`. It also renames the struct fields in the
  generator's `Output.typedFields` table, which hold an enum as a plain `int`, and every
  other plain `int` field: `Camera3D.projection` becomes `projectionRawValue` in Swift,
  and `Texture.width` becomes `widthRawValue`. Every function with a Swift
  overload is renamed the same way: `GetScreenWidth` becomes `GetScreenWidthRawValue`. Renaming fields this way needs Swift 6.1.
- **`CRaylibIsolation.h`** declares each main-actor function a second time with Clang's
  `swift_attr("@MainActor")`, which merges into raylib's own declaration. (API notes
  can't carry the attribute.) A function is on the main actor unless the generator's
  `Output.IsolationTables` frees its section of raylib.h or the function itself, so one
  raylib adds later starts out on the main actor. The overloads of main-actor functions
  are `@MainActor` too.
- **`Colors.swift`** holds raylib's color macros as `Color` constants.
- **`Overloads.swift`** has an overload of each function that takes or returns an `int`,
  using `Int` instead. The generator's tables in `Output` cover the rest:
  `typedParameters` take a Swift enum or option set, `countParameters` and `countResults`
  turn `unsigned int` counts into `Int`, `typedResults` return a Swift enum, option
  set, or `Unicode.Scalar`, `nullableParameters` take an optional where raylib gives
  `NULL` a meaning, `bitPatternResults` return `UInt32`, and `stringResults` return a
  copied `String`. Functions in `handWritten` get no overload: their C form is renamed
  all the same, and the Swift one lives in `Sources/Raylib` (`TextInsert.swift`,
  `TraceLog.swift`).
- **`Fields.swift`** gives each renamed field a property of its Swift type under the
  field's own name, so `camera.projection` is a `CameraProjection` and `texture.width` an
  `Int`, and a memberwise initializer that takes them:
  `Camera3D(position:target:up:fovy:projection: .perspective)`. A struct with a C array
  field gets no initializer, since Swift would take the array as a tuple.
  It also reads each fixed-size `char` array (`ModelAnimation.name`) as a `String`; the API
  notes rename the C field to `nameRawValue`.

The generator reads `raylib.h` directly instead of raylib's `raylib_api.json`, which
isn't valid JSON in raylib 6.0. When the header changes in a way it doesn't expect (a
function in its table is renamed, say), it stops with an error and writes nothing.

To update by hand:

```sh
scripts/update-raylib.sh 6.2      # or no argument for the latest release
swift build && swift test
```

### Automation

- **CI** (`.github/workflows/ci.yml`) builds and tests on Linux and macOS for every push
  and pull request. One test checks that the generated files match the vendored header.
- **Update** (`.github/workflows/update.yml`) runs once a quarter, on January, April, July, and October 1. It picks the newest raylib
  release that's at least 14 days old, vendors it, regenerates, builds, and tests, and
  opens a pull request only if all of that passes.

For the update workflow to work, enable **Settings → Actions → General → Allow GitHub
Actions to create and approve pull requests**. GitHub doesn't run CI on pull requests
opened with the default token, so to get the macOS check on update PRs, add a
fine-grained personal access token (contents and pull requests: read and write) as the
`RAYLIB_UPDATE_TOKEN` secret.

## Known limitations

- **Linux uses X11.** It runs on Wayland desktops through XWayland. GLFW's native Wayland
  backend needs generated protocol headers and isn't enabled.
- **Windows is untested.** `Package.swift` links the libraries raylib's Makefile uses on
  Windows, but no build has run there and CI doesn't cover it.
- **No compute shaders.** raylib-swift builds raylib for OpenGL 3.3, where rlgl's compute
  functions are stubs, and macOS stops at OpenGL 4.1, so they couldn't run there anyway.
- **Stale enums after an update.** Clang's module cache doesn't track `.apinotes` files.
  If the Swift enums look wrong after regenerating, run `swift package clean`.
- One warning from raylib's bundled `stb_vorbis.c` shows when building this package
  itself. It's upstream code, and SwiftPM hides it when this package is a remote dependency.

## License

zlib, the same as raylib. See [LICENSE](LICENSE). raylib's own license is in
[`Sources/CRaylib/raylib/LICENSE`](Sources/CRaylib/raylib/LICENSE).
