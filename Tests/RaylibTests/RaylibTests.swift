// These run without a window or GPU: they check that the C library links and that the
// generated Swift layer matches raylib's own values.

import Foundation
import Raylib
import Synchronization
import Testing

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#elseif canImport(ucrt)
import ucrt
#endif

@Test @MainActor func versionMatchesVendoredHeader() {
    #expect(RAYLIB_VERSION_MAJOR >= 6)
}

@Test @MainActor func colorsMatchRaylibMacros() {
    #expect(Color.rayWhite == Color(r: 245, g: 245, b: 245, a: 255))
    #expect(Color.lightGray == Color(r: 200, g: 200, b: 200, a: 255))
    #expect(Color.blank == Color(r: 0, g: 0, b: 0, a: 0))
    #expect(ColorToInt(.red) == ColorToInt(Color(r: 230, g: 41, b: 55, a: 255)))
}

@Test @MainActor func enumsImportAsSwiftEnumsWithRaylibValues() {
    #expect(KeyboardKey.space.rawValue == 32)
    #expect(KeyboardKey.a.rawValue == 65)
    #expect(KeyboardKey.kp0.rawValue == 320)
    #expect(MouseButton.left.rawValue == 0)
    #expect(TraceLogLevel.warning.rawValue == 4)
    #expect(PixelFormat.uncompressedR8g8b8a8.rawValue == 7)
}

@Test @MainActor func flagEnumsImportAsOptionSets() {
    let flags: ConfigFlags = [.vsyncHint, .msaa4xHint]
    #expect(flags.contains(.vsyncHint))
    #expect(!flags.contains(.windowResizable))
    #expect(flags.rawValue == 0x40 | 0x20)
}

@Test @MainActor func raymathIsCallable() {
    let sum = Vector2Add(Vector2(x: 1, y: 2), Vector2(x: 3, y: 4))
    #expect(sum.x == 4 && sum.y == 6)
    #expect(Clamp(5, 0, 1) == 1)
}

@Test @MainActor func rcameraIsCallable() {
    // rcamera's functions are math on the camera, so they run without a window.
    var camera = Camera(position: .zero, target: Vector3(x: 0, y: 0, z: -10), up: .unitY, fovy: 45, projection: .perspective)
    let forward = GetCameraForward(&camera)
    #expect(forward.x == 0 && forward.y == 0 && forward.z == -1)

    CameraMoveForward(&camera, 2, false)
    #expect(camera.position.z == -2)
    #expect(camera.target.z == -12)

    CameraYaw(&camera, .pi / 2, false)
    #expect(abs(GetCameraForward(&camera).x - -1) < 1e-5)
}

@Test @MainActor func imagesWorkWithoutAWindow() {
    var image = GenImageColor(4, 2, .blue)
    defer { UnloadImage(image) }
    #expect(image.width == 4 && image.height == 2)
    #expect(GetImageColor(image, 1, 1) == .blue)

    ImageFormat(&image, .uncompressedGrayscale)
    #expect(image.format == .uncompressedGrayscale)
    #expect(image.formatRawValue == Int32(PixelFormat.uncompressedGrayscale.rawValue))
    #expect(GetPixelDataSize(4, 2, .uncompressedGrayscale) == 8)
}

@Test func imagesAndWavesLoadOffTheMainActor() async {
    // The pattern the free functions are for: decode on another thread, then hand the
    // result to the main actor, where LoadTextureFromImage would upload it.
    let image = await Task.detached { GenImageColor(4, 2, .red) }.value
    // A missing file gives an empty wave, which is enough to cross over.
    let wave = await Task.detached { LoadWave("/no/such/raylib-swift-wave.wav") }.value
    await MainActor.run {
        #expect(image.width == 4 && GetImageColor(image, 0, 0) == .red)
        #expect(!IsWaveValid(wave))
        UnloadImage(image)
    }
}

@Test @MainActor func sizeFieldsAreInt() {
    var image = GenImageColor(4, 2, .blue)
    defer { UnloadImage(image) }
    let width = image.width
    #expect(type(of: width) == Int.self && width == 4)
    #expect(image.widthRawValue == 4)

    // raylib writes the C fields, and the Swift properties read them.
    ImageResize(&image, 6, 3)
    #expect(image.width == 6 && image.height == 3)
    // The fields mix with the Int overloads without conversions.
    #expect(GetImageColor(image, image.width - 1, image.height - 1) == .blue)

    var texture = Texture(id: 0, width: 16, height: 8, mipmaps: 1, format: .uncompressedR8g8b8a8)
    texture.height = 9
    #expect(texture.heightRawValue == 9 && texture.width == 16)
}

@Test @MainActor func sizeFieldsTrapOutsideInt32() async {
    await #expect(processExitsWith: .failure) {
        var texture = Texture()
        texture.width = Int(Int32.max) + 1
    }
}

@Test @MainActor func intOverloadsTakeAndReturnInt() {
    // MeasureText needs the font a window loads, so this uses another int-to-int function.
    let bound: Int = 7
    let value: Int = GetRandomValue(bound, bound)
    #expect(value == 7)

    var image = GenImageColor(4, 2, .green)
    defer { UnloadImage(image) }
    let x: Int = 1
    ImageDrawPixel(&image, x, 1, .red)
    #expect(GetImageColor(image, x, 1) == .red)
}

@Test @MainActor func resultOnlyFunctionsReturnIntAndKeepTheirCForm() {
    // No annotations: plain `let` picks the Int overload, which these checks pin down.
    let length = TextLength("raylib")
    let number = TextToInteger("-42")
    let width = GetScreenWidth()
    #expect(length == 6 && type(of: length) == Int.self)
    #expect(number == -42 && type(of: number) == Int.self)
    #expect(type(of: width) == Int.self)

    // The C functions are still there under their RawValue names.
    #expect(TextLengthRawValue("raylib") == UInt32(6))
    #expect(TextToIntegerRawValue("-42") == Int32(-42))
}

@Test @MainActor func typedResultsAreNilOrEmptyWithNothingQueued() {
    // With no window, raylib's input queues are empty and these return 0 in C.
    let key: KeyboardKey? = GetKeyPressed()
    let character: Unicode.Scalar? = GetCharPressed()
    let button: GamepadButton? = GetGamepadButtonPressed()
    let gesture: Gesture = GetGestureDetected()
    #expect(key == nil && character == nil && button == nil)
    #expect(gesture.isEmpty)
    #expect(GetKeyPressedRawValue() == 0)
}

@Test @MainActor func countParametersTakeInt() throws {
    let count = 5
    let sequence = try #require(LoadRandomSequence(count, 1, 5))
    defer { UnloadRandomSequence(sequence) }
    #expect(Set(UnsafeBufferPointer(start: sequence, count: count)) == [1, 2, 3, 4, 5])
}

@Test @MainActor func intArgumentsClampInsteadOfTrapping() {
    var image = GenImageColor(2, 2, .blue)
    defer { UnloadImage(image) }
    // Int.max doesn't fit an Int32; it clamps, lands off the image, and draws nothing.
    ImageDrawPixel(&image, Int.max, 0, .red)
    #expect(GetImageColor(image, 0, 0) == .blue)
}

@Test @MainActor func overloadedFunctionsHideTheirCFormBehindRawValue() {
    // Only the Swift overload has the plain name, so a call it doesn't fit is an error
    // rather than a quiet fallback to C. `.zero` used to be ambiguous with `Int32.zero`.
    #expect(!IsKeyDown(.zero))
    let loadFont: @MainActor (UnsafePointer<CChar>, Int, UnsafePointer<Int32>?, Int) -> Font = LoadFontEx
    let loadFontData: (UnsafePointer<UInt8>, Int, Int, UnsafePointer<Int32>?, Int, FontType, UnsafeMutablePointer<Int32>)
        -> UnsafeMutablePointer<GlyphInfo>? = LoadFontData
    _ = (loadFont, loadFontData)

    // The C functions are still there.
    var image = GenImageColor(2, 2, .blank)
    defer { UnloadImage(image) }
    ImageDrawPixelRawValue(&image, Int32(1), Int32(1), .red)
    #expect(GetImageColorRawValue(image, Int32(1), Int32(1)) == .red)
    #expect(!IsKeyDownRawValue(Int32(KeyboardKey.zero.rawValue)))
}

@Test @MainActor func colorToIntKeepsTheBitsAsUInt32() {
    let packed = ColorToInt(.red)
    #expect(packed == 0xE62937FF)
    #expect(String(packed, radix: 16) == "e62937ff")
    #expect(GetColor(packed) == .red)
    #expect(ColorToInt(.blank) == 0)
    // C's int is negative for this color.
    #expect(ColorToIntRawValue(.red) == Int32(bitPattern: 0xE62937FF))
}

@Test @MainActor func stringResultsAreCopiedStrings() {
    // raylib writes these into one static buffer; each result is a copy, so the second
    // call doesn't change the first.
    let upper = TextToUpper("raylib")
    let lower = TextToLower("SWIFT")
    #expect(upper == "RAYLIB" && lower == "swift")
    #expect(TextSubtext("raylib", 0, 3) == "ray")
    #expect(TextReplace("a-b-c", "-", "+") == "a+b+c")

    // GetFileName points into its argument, which only lives for the call; the copy is
    // made inside it.
    #expect(GetFileName("/tmp/assets/scarfy.png") == "scarfy.png")
    #expect(GetFileNameWithoutExt("/tmp/assets/scarfy.png") == "scarfy")
    #expect(GetDirectoryPath("/tmp/assets/scarfy.png") == "/tmp/assets")

    // nil where NULL means something.
    #expect(GetFileExtension("scarfy.png") == ".png")
    #expect(GetFileExtension("README") == nil)
    #expect(GetWorkingDirectory() != nil)

    var size: Int32 = 0
    #expect(CodepointToUTF8(0x2605, &size) == "★" && size == 3)
}

@Test @MainActor func textInsertIsSwiftsOwn() {
    // raylib 6.0's gives "ralib" here, and reads past the end of the text.
    #expect(TextInsert("rylib", "a", 1) == "raylib")
    #expect(TextInsert("lib", "ray", 0) == "raylib")
    #expect(TextInsert("ray", "lib", 3) == "raylib")
    #expect(TextInsert("ray", "lib", 99) == "raylib")
    #expect(TextInsert("lib", "ray", -5) == "raylib")
    #expect(TextInsert("★", "x", 1) == "\u{FFFD}x\u{FFFD}\u{FFFD}")
    #expect(TextInsert(String(repeating: "a", count: 2000), "b", 0).utf8.count == 2001)
}

@Test @MainActor func textInsertAllocIsSwiftsOwnAndFreesWithMemFree() throws {
    let joined = try #require(TextInsertAlloc("rylib", "a", 1))
    defer { MemFree(joined) }
    #expect(String(cString: joined) == "raylib")

    for (position, expected) in [(0, "araylib"), (6, "raylib!"), (99, "raylib!"), (-3, "araylib")] {
        let insert = expected.hasPrefix("a") ? "a" : "!"
        let result = try #require(TextInsertAlloc("raylib", insert, position))
        #expect(String(cString: result) == expected)
        MemFree(result)
    }
}

@Test @MainActor func shaderLocationsTakeTheEnum() {
    let locs = UnsafeMutablePointer<Int32>.allocate(capacity: Int(RL_MAX_SHADER_LOCATIONS))
    locs.initialize(repeating: -1, count: Int(RL_MAX_SHADER_LOCATIONS))
    defer { locs.deallocate() }
    let shader = Shader(id: 0, locs: locs)

    #expect(shader[.vectorView] == -1)
    shader[.vectorView] = 7
    #expect(locs[Int(ShaderLocationIndex.vectorView.rawValue)] == 7)
    // A copy shares the array, as in C.
    let copy = shader
    #expect(copy[.vectorView] == 7)
    shader[.mapDiffuse] = 3
    #expect(shader[.mapAlbedo] == 3)
}

@Test @MainActor func materialMapsTakeTheEnum() {
    let maps = UnsafeMutablePointer<MaterialMap>.allocate(capacity: 12)
    maps.initialize(repeating: MaterialMap(), count: 12)
    defer { maps.deallocate() }
    var material = Material()
    material.maps = maps

    material.maps[.albedo].color = .red
    #expect(maps[Int(MaterialMapIndex.albedo.rawValue)].color == .red)
    #expect(material.maps[.diffuse].color == .red)
    material.maps[.specular].value = 0.5
    #expect(maps[Int(MaterialMapIndex.metalness.rawValue)].value == 0.5)
}

@Test @MainActor func gamepadNameChecksTheIndex() {
    // raylib's GetGamepadName reads its name array at any index.
    #expect(GetGamepadName(0) == nil)
    #expect(GetGamepadName(1000) == nil)
    #expect(GetGamepadName(-1) == nil)
}

@Test @MainActor func charArrayFieldsReadAsStrings() {
    var animation = ModelAnimation()
    #expect(animation.name == "")
    withUnsafeMutableBytes(of: &animation.nameRawValue) { bytes in
        for (index, byte) in "walk ★".utf8.enumerated() { bytes[index] = byte }
    }
    #expect(animation.name == "walk ★")

    // A name that fills the array has no zero byte; the read stops at the end.
    withUnsafeMutableBytes(of: &animation.nameRawValue) { bytes in
        for index in bytes.indices { bytes[index] = UInt8(ascii: "a") }
    }
    #expect(animation.name == String(repeating: "a", count: 32))
}

@Test @MainActor func filePathListCopiesItsPaths() throws {
    #expect(FilePathList().strings == [])

    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("raylib-swift-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    for name in ["a.txt", "b ★.png"] {
        try Data("x".utf8).write(to: directory.appendingPathComponent(name))
    }

    let list = LoadDirectoryFiles(directory.path)
    let paths = list.strings
    UnloadDirectoryFiles(list)
    // The copies outlive the list.
    #expect(Set(paths.map { GetFileName($0) }) == ["a.txt", "b ★.png"])
}

@Test @MainActor func typedOverloadsTakeIntForTheirOtherParameters() {
    let gamepad: Int = 0
    // No gamepad is connected in tests, so this reads as not pressed.
    #expect(!IsGamepadButtonDown(gamepad, .leftFaceUp))
}

@Test @MainActor func vectorOperatorsMatchRaymath() {
    var a = Vector2(x: 1, y: 2)
    let b = Vector2(x: 3, y: 4)
    #expect(a + b == Vector2(x: 4, y: 6))
    #expect(b - a == Vector2(x: 2, y: 2))
    #expect(a * 2 == Vector2(x: 2, y: 4))
    #expect(2 * a == a * 2)
    #expect(b / 2 == Vector2(x: 1.5, y: 2))
    #expect(-a == Vector2(x: -1, y: -2))
    a += b
    #expect(a == Vector2(x: 4, y: 6))
    #expect(Vector2.zero + .one == .one)
    #expect(Vector3.unitX + .unitY + .unitZ == .one)
}

@Test @MainActor func textFormatMatchesPrintf() {
    #expect(TextFormat("FPS: %i (target: %i)", Int32(60), Int32(30)) == "FPS: 60 (target: 30)")
    #expect(TextFormat("Frame time: %02.02f ms", Float(0.016667)) == "Frame time: 0.02 ms")
    #expect(TextFormat("Box position Y: %03i", Int32(5)) == "Box position Y: 005")
    #expect(TextFormat("%ld", Int.max) == "\(Int.max)")
    #expect(TextFormat("100%%") == "100%")
    #expect(TextFormat("no arguments") == "no arguments")
}

@Test @MainActor func textFormatHasNoLengthLimit() {
    // raylib's TextFormat stops at 1024 bytes; this one doesn't.
    let long = String(repeating: "a", count: 4000).withCString { TextFormat("%s", $0) }
    #expect(long.utf8.count == 4000)
}

@Test @MainActor func textFormatKeepsUTF8() {
    #expect(TextFormat("%i★", Int32(3)) == "3★")
}

/// Messages the trace log callback in `TraceLogCallbackTests` received. Other tests log
/// in parallel, so it's behind a lock.
private let loggedMessages = Mutex<[(level: TraceLogLevel, text: String)]>([])

/// How many marker messages each handler in `handlerCanBeReplacedWhileLogging` received.
private let swapCounts = Mutex((first: 0, second: 0))

/// The callback is global, so these run one at a time.
@Suite(.serialized) struct TraceLogCallbackTests {
    @Test @MainActor func traceLogReachesRaylibsLogging() {
        // Other tests may log while the callback is set, so this checks what arrived
        // rather than the exact list.
        loggedMessages.withLock { $0 = [] }
        SetTraceLogCallback { level, text in loggedMessages.withLock { $0.append((level, text)) } }
        defer {
            SetTraceLogCallback(nil)
            SetTraceLogLevel(.info)
        }

        SetTraceLogLevel(.info)
        TraceLog(.warning, "100% of \(3) ★")
        TraceLog(.debug, "below the level")
        // Longer than the C side's stack buffer, so it takes the heap path.
        let long = String(repeating: "raylib ", count: 200)
        TraceLog(.info, long)
        // raylib's own messages arrive formatted from its C format and arguments.
        var size: Int32 = 0
        #expect(LoadFileData("/no/such/raylib-swift-file", &size) == nil)

        let messages = loggedMessages.withLock { $0 }
        #expect(messages.contains { $0.level == .warning && $0.text == "100% of 3 ★" })
        #expect(!messages.contains { $0.text == "below the level" })
        #expect(messages.contains { $0.level == .info && $0.text == long })
        #expect(messages.contains {
            $0.level == .warning && $0.text == "FILEIO: [/no/such/raylib-swift-file] Failed to open file"
        })
    }

    // Not on the main actor: the closure passed to concurrentPerform would be isolated to it
    // too, and run on other threads.
    @Test func handlerCanBeReplacedWhileLogging() async {
        let marker = "raylib-swift handler swap"
        let first: @Sendable (TraceLogLevel, String) -> Void = { _, text in
            if text == marker { swapCounts.withLock { $0.first += 1 } }
        }
        let second: @Sendable (TraceLogLevel, String) -> Void = { _, text in
            if text == marker { swapCounts.withLock { $0.second += 1 } }
        }
        swapCounts.withLock { $0 = (0, 0) }
        await MainActor.run { SetTraceLogLevel(.info) }
        SetTraceLogCallback(first)
        defer { SetTraceLogCallback(nil) }

        // One thread swaps the handler back and forth while the others log. The handler is
        // never nil during the run, so every message reaches one of them.
        let loggers = 7, messagesEach = 500
        DispatchQueue.concurrentPerform(iterations: loggers + 1) { index in
            if index == 0 {
                for swap in 0..<2000 { SetTraceLogCallback(swap.isMultiple(of: 2) ? second : first) }
            } else {
                for _ in 0..<messagesEach { TraceLog(.info, marker) }
            }
        }

        let counts = swapCounts.withLock { $0 }
        #expect(counts.first + counts.second == loggers * messagesEach)
    }
}

@Test @MainActor func angleConversionsMatchRaylibsMacros() {
    #expect(DEG2RAD == PI / 180.0)
    #expect(RAD2DEG == 180.0 / PI)
    #expect(abs(90 * DEG2RAD - PI / 2) < 1e-6)
    // raymath's own conversions agree with them.
    #expect(abs(Vector2Angle(Vector2(x: 1, y: 0), Vector2(x: 0, y: 1)) * RAD2DEG - 90) < 1e-4)
}

@Test @MainActor func enumFieldsAreTyped() {
    var camera = Camera3D(position: .zero, target: .zero, up: .unitY, fovy: 45, projection: .orthographic)
    #expect(camera.projection == .orthographic)
    #expect(camera.projectionRawValue == Int32(CameraProjection.orthographic.rawValue))
    camera.projection = .perspective
    #expect(camera.projectionRawValue == Int32(CameraProjection.perspective.rawValue))

    // Camera is raylib's alias for Camera3D, and Texture2D for Texture.
    let alias = Camera(position: .zero, target: .zero, up: .unitY, fovy: 45, projection: .perspective)
    #expect(alias.projection == .perspective)
    let texture = Texture2D(id: 0, width: 1, height: 1, mipmaps: 1, format: .uncompressedR8g8b8a8)
    #expect(texture.format == .uncompressedR8g8b8a8)

    var patch = NPatchInfo()
    patch.layout = .threePatchHorizontal
    #expect(patch.layout == .threePatchHorizontal)
}

@Test @MainActor func enumFieldsAcceptValuesRaylibMightAdd() {
    // A value no case names, as a newer raylib might store, reads back without trapping.
    var image = Image()
    image.formatRawValue = 9999
    #expect(image.format.rawValue == 9999)
}
