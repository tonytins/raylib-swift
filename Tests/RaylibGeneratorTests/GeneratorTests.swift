import Foundation
@testable import RaylibGenerator
import Testing

/// A header in raylib's conventions, small enough to read at a glance.
private let sampleHeader = """
#define RAYLIB_VERSION  "9.9"
#define LIGHTGRAY  CLITERAL(Color){ 200, 200, 200, 255 }   // Light Gray
#define BLANK      CLITERAL(Color){ 0, 0, 0, 0 }           // Blank (Transparent)
    typedef enum bool { false = 0, true = !false } bool;
// System/Window config flags
typedef enum {
    FLAG_VSYNC_HINT         = 0x00000040,   // Set to try enabling V-Sync on GPU
    FLAG_MSAA_4X_HINT       = 0x00000020,   // Set to try enabling MSAA 4X
} ConfigFlags;
typedef enum {
    KEY_NULL            = 0,        // Key: NULL, used for no key pressed

    KEY_LEFT_SHIFT      = 340,      // Key: Shift left
    KEY_KP_0            = 320,      // Key: Keypad 0
} KeyboardKey;
typedef enum {
    GESTURE_NONE        = 0,        // No gesture
    GESTURE_TAP         = 1,        // Tap gesture
} Gesture;
typedef enum {
    CAMERA_PERSPECTIVE = 0,         // Perspective projection
    CAMERA_ORTHOGRAPHIC             // Orthographic projection
} CameraProjection;
typedef struct rAudioBuffer rAudioBuffer;
typedef struct Camera3D {
    Vector3 position;       // Camera position
    float fovy, near;       // Two names, one type
    float params[4];        // An array
    int projection;         // Camera projection: CAMERA_PERSPECTIVE or CAMERA_ORTHOGRAPHIC
} Camera3D;
RLAPI void SetConfigFlags(unsigned int flags);                  // Setup init configuration flags (view FLAGS)
RLAPI bool IsKeyDown(int key);                                // Check if a key is being pressed
RLAPI const char *GetKeyName(int key);                        // Get name of a QWERTY key
RLAPI void TraceLog(int logLevel, const char *text, ...);       // Show trace log messages
RLAPI void InitWindow(int width, int height, const char *title);  // Initialize window
"""

@Test func parsesEachShapeTheGeneratorReads() throws {
    let header = try RaylibHeader(parsing: sampleHeader)
    #expect(header.version == "9.9")
    #expect(header.colors == [
        ColorDefine(name: "LIGHTGRAY", components: [200, 200, 200, 255], comment: "Light Gray"),
        ColorDefine(name: "BLANK", components: [0, 0, 0, 0], comment: "Blank (Transparent)"),
    ])
    #expect(header.enums.map(\.name) == ["ConfigFlags", "KeyboardKey", "Gesture", "CameraProjection"])
    #expect(header.enums[1].constants == ["KEY_NULL", "KEY_LEFT_SHIFT", "KEY_KP_0"])

    let getKeyName = try #require(header.functions.first { $0.name == "GetKeyName" })
    #expect(getKeyName.returnType == "const char *")
    #expect(getKeyName.parameters == [CParameter(type: "int", name: "key")])

    let traceLog = try #require(header.functions.first { $0.name == "TraceLog" })
    #expect(traceLog.isVariadic)
    #expect(traceLog.parameters.map(\.type) == ["int", "const char *"])
}

@Test(arguments: [
    (["KEY_NULL", "KEY_LEFT_SHIFT", "KEY_KP_0"], ["null", "leftShift", "kp0"]),
    (["FLAG_VSYNC_HINT", "FLAG_MSAA_4X_HINT"], ["vsyncHint", "msaa4xHint"]),
    (["MOUSE_BUTTON_LEFT", "MOUSE_BUTTON_RIGHT"], ["left", "right"]),
    // A lone constant keeps its last word.
    (["NPATCH_NINE_PATCH"], ["patch"]),
    // A name that would start with a digit keeps the shared word before it.
    (["CUBE_1X6", "CUBE_6X1"], ["cube1x6", "cube6x1"]),
])
func caseNamesDropTheSharedPrefix(constants: [String], expected: [String]) throws {
    #expect(try Naming.caseNames(for: constants) == expected)
}

@Test func caseNamesRejectCollisions() {
    #expect(throws: GeneratorError.duplicateName("leftShift", "KEY_LEFT_SHIFT", "KEY_LEFT__SHIFT")) {
        try Naming.caseNames(for: ["KEY_A", "KEY_LEFT_SHIFT", "KEY_LEFT__SHIFT"])
    }
}

@Test(arguments: [
    ("LIGHTGRAY", "lightGray"), ("DARKBLUE", "darkBlue"), ("SKYBLUE", "skyBlue"),
    ("RAYWHITE", "rayWhite"), ("RED", "red"), ("BLANK", "blank"),
])
func colorNamesSplitRaylibModifiers(macro: String, expected: String) {
    #expect(Naming.colorName(for: macro) == expected)
}

@Test(arguments: [
    ("int", false, "Int32"), ("unsigned int", false, "UInt32"), ("Camera *", false, "UnsafeMutablePointer<Camera>"),
    ("const void *", false, "UnsafeRawPointer"), ("const char *", true, "UnsafePointer<CChar>?"),
    ("Texture2D", false, "Texture2D"),
])
func cTypesMapToSwift(cType: String, isReturn: Bool, expected: String) throws {
    #expect(try Output.swiftType(for: cType, in: "F", isReturn: isReturn) == expected)
}

@Test func unsupportedTypesAreReported() {
    #expect(throws: GeneratorError.unsupportedType(function: "F", type: "char **")) {
        try Output.swiftType(for: "char **", in: "F", isReturn: false)
    }
}

@Test func apiNotesMarkFlagEnumsAsOptionSets() throws {
    let notes = try Output.apiNotes(for: try RaylibHeader(parsing: sampleHeader), typedFields: [], renamedFunctions: [])
    #expect(notes.contains("- Name: ConfigFlags\n  EnumKind: NSOptions\n"))
    #expect(notes.contains("- Name: KeyboardKey\n  EnumKind: NSEnum\n"))
    // Quoted, or YAML would read `null` as no value.
    #expect(notes.contains("- Name: KEY_NULL\n  SwiftName: 'null'\n"))
}

@Test func parsesStructFields() throws {
    let header = try RaylibHeader(parsing: sampleHeader)
    // The one-line forward declaration isn't a struct block.
    #expect(header.structs.map(\.name) == ["Camera3D"])
    #expect(header.structs[0].fields == [
        CField(type: "Vector3", name: "position", arrayCount: nil, comment: "Camera position"),
        CField(type: "float", name: "fovy", arrayCount: nil, comment: "Two names, one type"),
        CField(type: "float", name: "near", arrayCount: nil, comment: "Two names, one type"),
        CField(type: "float", name: "params", arrayCount: "4", comment: "An array"),
        CField(type: "int", name: "projection", arrayCount: nil, comment: "Camera projection: CAMERA_PERSPECTIVE or CAMERA_ORTHOGRAPHIC"),
    ])
}

@Test func typedFieldsRenameTheCFieldAndAddAProperty() throws {
    var text = sampleHeader
    text = text.replacingOccurrences(of: "    float params[4];        // An array\n", with: "")
    let header = try RaylibHeader(parsing: text)
    let table: [Output.TypedField] = [("Camera3D", "projection", "CameraProjection")]

    let notes = try Output.apiNotes(for: header, typedFields: table, renamedFunctions: [])
    #expect(notes.contains("- Name: Camera3D\n  Fields:\n  - Name: projection\n    SwiftName: projectionRawValue\n"))

    let fields = try Output.fields(for: header, typedFields: table)
    #expect(fields.contains("public var projection: CameraProjection {"))
    #expect(fields.contains("public init(position: Vector3, fovy: Float, near: Float, projection: CameraProjection) {"))
    #expect(fields.contains("projectionRawValue: Int32(truncatingIfNeeded: projection.rawValue)"))
}

@Test(arguments: [
    (("Camera3D", "missing", "CameraProjection"), GeneratorError.unknownField(structure: "Camera3D", field: "missing")),
    (("Camera2D", "projection", "CameraProjection"), GeneratorError.unknownField(structure: "Camera2D", field: "projection")),
    (("Camera3D", "fovy", "CameraProjection"), GeneratorError.untypedField(structure: "Camera3D", field: "fovy", type: "float")),
    (("Camera3D", "projection", "NoSuchEnum"), GeneratorError.unknownEnum("NoSuchEnum")),
] as [(Output.TypedField, GeneratorError)])
func typedFieldsNeedAnIntFieldInTheHeader(entry: Output.TypedField, error: GeneratorError) throws {
    let header = try RaylibHeader(parsing: sampleHeader)
    #expect(throws: error) { try Output.apiNotes(for: header, typedFields: [entry], renamedFunctions: []) }
}

@Test func colorsRenderAsStaticConstants() throws {
    let colors = Output.colors(for: try RaylibHeader(parsing: sampleHeader))
    #expect(colors.contains("public static let lightGray = Color(r: 200, g: 200, b: 200, a: 255)"))
}

@Test func overloadsNeedEveryTableEntryInTheHeader() throws {
    // The sample lacks most of the table's functions, as a raylib release that renamed
    // them would; the generator must stop, not write a partial file.
    let header = try RaylibHeader(parsing: sampleHeader)
    #expect(throws: GeneratorError.self) { try Output.overloads(for: header) }
}

@Test(arguments: [
    "typedef enum {\n    KEY_A = 65,\n",                          // never closed
    "#define RAYLIB_VERSION \"1\"\nRLAPI void Broken(int key)\n",   // no semicolon
    "#define RAYLIB_VERSION \"1\"\n#define BAD CLITERAL(Color){ 1, 2, 3 }\n",
    "RLAPI void InitWindow(void);\n",                              // no version
    "#define RAYLIB_VERSION \"1\"\ntypedef struct A {\n    int x;\n",   // struct never closed
    "#define RAYLIB_VERSION \"1\"\ntypedef struct A {\n    int x;\n} B;\n", // wrong closing name
    "#define RAYLIB_VERSION \"1\"\ntypedef struct A {\n    void (*f)(int);\n} A;\n", // function pointer
])
func malformedHeadersThrow(text: String) {
    #expect(throws: GeneratorError.self) { try RaylibHeader(parsing: text) }
}

/// The vendored raylib.h renders to exactly the checked-in files, so nobody edited them
/// by hand and the generator is deterministic.
@Test func checkedInFilesMatchTheVendoredHeader() throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let header = try String(contentsOf: root.appendingPathComponent(Generator.Path.header), encoding: .utf8)
    for (path, contents) in try Generator.render(headerText: header) {
        let onDisk = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
        #expect(onDisk == contents, "\(path) is out of date; run swift run raylib-swift-gen")
    }
}

/// A header of functions that each fall under one overload rule.
private let overloadHeader = """
#define RAYLIB_VERSION "9.9"
RLAPI void InitWindow(int width, int height, const char *title);  // Initialize window
RLAPI int MeasureText(const char *text, int fontSize);           // Measure string width
RLAPI int GetScreenWidth(void);                                   // Get current screen width
RLAPI int TextToInteger(const char *text);                        // Get integer value from text
RLAPI unsigned int TextLength(const char *text);                  // Get text length
RLAPI unsigned int ComputeCRC32(unsigned char *data, int dataSize); // Compute CRC32 hash code
RLAPI int *LoadRandomSequence(unsigned int count, int min, int max); // Load random values sequence
RLAPI void SetRandomSeed(unsigned int seed);                      // Set the seed
RLAPI void TraceLog(int logLevel, const char *text, ...);         // Show trace log messages
RLAPI void LoadThing(char **names, int count);                    // A type the generator can't spell
RLAPI int CountThings(char **names);                              // Another one, int result only
"""

private func overloadPlans(_ text: String = overloadHeader) throws -> [Output.OverloadPlan] {
    try Output.overloadPlans(
        for: try RaylibHeader(parsing: text),
        tables: Output.OverloadTables(countParameters: [("LoadRandomSequence", "count")], countResults: ["TextLength"]))
}

private func renderedOverloads() throws -> String {
    try overloadPlans().map { try Output.overload($0) }.joined()
}

@Test func intParametersGetIntOverloads() throws {
    let output = try renderedOverloads()
    #expect(output.contains("public func InitWindow(_ width: Int, _ height: Int, _ title: UnsafePointer<CChar>) {"))
    #expect(output.contains("CRaylib.InitWindowRawValue(Int32(clamping: width), Int32(clamping: height), title)"))
    #expect(output.contains("public func MeasureText(_ text: UnsafePointer<CChar>, _ fontSize: Int) -> Int {"))
    #expect(output.contains("Int(CRaylib.MeasureTextRawValue(text, Int32(clamping: fontSize)))"))
    #expect(output.contains("Calls the C function, `InitWindowRawValue`, with `Int` arguments clamped to `Int32`"))
    #expect(!output.contains("TraceLog"))
    #expect(!output.contains("LoadThing"))
}

@Test func everyOverloadTakesTheNameAndRenamesTheCFunction() throws {
    let plans = try overloadPlans()
    // With both visible, a call the overload doesn't fit would quietly pick the C function.
    #expect(plans.map(\.function.name) == [
        "InitWindow", "MeasureText", "GetScreenWidth", "TextToInteger", "TextLength", "ComputeCRC32", "LoadRandomSequence",
    ])
    #expect(plans.filter { !$0.changesParameters }.map(\.function.name) == ["GetScreenWidth", "TextToInteger", "TextLength"])

    let output = try renderedOverloads()
    #expect(output.contains("public func GetScreenWidth() -> Int {\n    Int(CRaylib.GetScreenWidthRawValue())\n}"))
    #expect(output.contains("The C function is `GetScreenWidthRawValue`, which returns `Int32`."))
    #expect(output.contains("public func TextLength(_ text: UnsafePointer<CChar>) -> Int {\n    Int(CRaylib.TextLengthRawValue(text))\n}"))
    // Hashes and seeds are bit patterns; their unsigned int stays UInt32.
    #expect(output.contains("public func ComputeCRC32(_ data: UnsafeMutablePointer<UInt8>, _ dataSize: Int) -> UInt32 {"))
    #expect(!output.contains("SetRandomSeed"))
    // A function the generator can't spell keeps its C form and its C name.
    #expect(!output.contains("CountThings"))

    // The sample header has the enums the API notes check for.
    let notes = try Output.apiNotes(
        for: try RaylibHeader(parsing: sampleHeader), typedFields: [],
        renamedFunctions: plans.map(\.function))
    #expect(notes.contains("Functions:\n- Name: InitWindow\n  SwiftName: 'InitWindowRawValue(_:_:_:)'\n"))
    #expect(notes.contains("- Name: GetScreenWidth\n  SwiftName: 'GetScreenWidthRawValue()'\n"))
    #expect(notes.contains("- Name: TextLength\n  SwiftName: 'TextLengthRawValue(_:)'\n"))
    // Functions without an overload keep their C name.
    #expect(!notes.contains("TraceLog") && !notes.contains("CountThings") && !notes.contains("SetRandomSeed"))
}

@Test func countParametersTakeIntClampedToUInt32() throws {
    let output = try renderedOverloads()
    #expect(output.contains("public func LoadRandomSequence(_ count: Int, _ min: Int, _ max: Int) -> UnsafeMutablePointer<Int32>? {"))
    #expect(output.contains("CRaylib.LoadRandomSequenceRawValue(UInt32(clamping: count), Int32(clamping: min), Int32(clamping: max))"))
    #expect(output.contains("with `Int` arguments clamped to `UInt32` or `Int32`"))
}

@Test(arguments: [
    // The parameter is gone.
    ([("LoadRandomSequence", "total")], [], GeneratorError.unknownParameter(function: "LoadRandomSequence", parameter: "total")),
    // The parameter is a signed int now.
    ([("LoadRandomSequence", "min")], [], GeneratorError.wrongType(function: "LoadRandomSequence", name: "min", type: "int", expected: "unsigned int")),
    // The function is gone.
    ([], ["TextSize"], GeneratorError.unknownParameter(function: "TextSize", parameter: "result")),
    // The result isn't unsigned.
    ([], ["GetScreenWidth"], GeneratorError.wrongType(function: "GetScreenWidth", name: "result", type: "int", expected: "unsigned int")),
] as [([(function: String, parameter: String)], [String], GeneratorError)])
func countTablesNeedUnsignedIntsInTheHeader(parameters: [(function: String, parameter: String)], results: [String], error: GeneratorError) throws {
    let header = try RaylibHeader(parsing: overloadHeader)
    #expect(throws: error) {
        try Output.overloadPlans(for: header, tables: Output.OverloadTables(countParameters: parameters, countResults: results))
    }
}

/// The sample header, which has the enums, plus functions that return one as an `int`.
private let typedResultHeader = sampleHeader + "\n" + """
RLAPI int GetKeyPressed(void);       // Get key pressed (keycode), returns 0 when the queue is empty
RLAPI int GetCharPressed(void);      // Get char pressed (unicode), returns 0 when the queue is empty
RLAPI int GetGestureDetected(void);  // Get latest detected gesture
RLAPI float GetFrameTime(void);      // Get time in seconds for last frame drawn
"""

@Test func typedResultsReturnTheirSwiftType() throws {
    let plans = try Output.overloadPlans(
        for: try RaylibHeader(parsing: typedResultHeader),
        tables: Output.OverloadTables(
            typedResults: [("GetKeyPressed", "KeyboardKey"), ("GetCharPressed", "Unicode.Scalar"), ("GetGestureDetected", "Gesture")]))
    #expect(plans.filter { !$0.changesParameters }.map(\.function.name) == ["GetKeyPressed", "GetCharPressed", "GetGestureDetected"])
    let output = try plans.map { try Output.overload($0) }.joined()

    // An enum is optional, nil for raylib's 0.
    #expect(output.contains("""
        public func GetKeyPressed() -> KeyboardKey? {
            let raw = CRaylib.GetKeyPressedRawValue()
            return raw == 0 ? nil : KeyboardKey(rawValue: KeyboardKey.RawValue(truncatingIfNeeded: raw))
        }
        """))
    #expect(output.contains("Returns `nil` where it returns 0."))
    #expect(output.contains("""
        public func GetCharPressed() -> Unicode.Scalar? {
            let raw = CRaylib.GetCharPressedRawValue()
            return raw == 0 ? nil : Unicode.Scalar(UInt32(truncatingIfNeeded: raw))
        }
        """))
    // An option set isn't: empty already means none.
    #expect(output.contains("""
        public func GetGestureDetected() -> Gesture {
            Gesture(rawValue: Gesture.RawValue(truncatingIfNeeded: CRaylib.GetGestureDetectedRawValue()))
        }
        """))
}

@Test(arguments: [
    (("GetKeyPressed", "NoSuchEnum"), GeneratorError.unknownEnum("NoSuchEnum")),
    (("GetKeyReleased", "KeyboardKey"), GeneratorError.unknownParameter(function: "GetKeyReleased", parameter: "result")),
    (("GetFrameTime", "KeyboardKey"), GeneratorError.wrongType(function: "GetFrameTime", name: "result", type: "float", expected: "int")),
] as [((function: String, type: String), GeneratorError)])
func typedResultsNeedAnIntResultInTheHeader(entry: (function: String, type: String), error: GeneratorError) throws {
    let header = try RaylibHeader(parsing: typedResultHeader)
    #expect(throws: error) {
        try Output.overloadPlans(for: header, tables: Output.OverloadTables(typedResults: [entry]))
    }
}

/// Functions for the nullable-parameter and bit-pattern tables.
private let pointerHeader = """
#define RAYLIB_VERSION "9.9"
RLAPI Font LoadFontEx(const char *fileName, int fontSize, const int *codepoints, int codepointCount); // Load font
RLAPI int ColorToInt(Color color);                                // Get hexadecimal value for a Color (0xRRGGBBAA)
RLAPI int GetFPS(void);                                           // Get current FPS
"""

private func pointerPlans(
    nullable: [(function: String, parameter: String)] = [("LoadFontEx", "codepoints")],
    bitPatterns: [String] = ["ColorToInt"]
) throws -> [Output.OverloadPlan] {
    try Output.overloadPlans(
        for: try RaylibHeader(parsing: pointerHeader),
        tables: Output.OverloadTables(nullableParameters: nullable, bitPatternResults: bitPatterns))
}

@Test func nullableParametersTakeAnOptionalAndOthersDont() throws {
    let output = try pointerPlans().map { try Output.overload($0) }.joined()
    #expect(output.contains(
        "public func LoadFontEx(_ fileName: UnsafePointer<CChar>, _ fontSize: Int, _ codepoints: UnsafePointer<Int32>?, _ codepointCount: Int) -> Font {"))
}

@Test func bitPatternResultsKeepTheirBitsAsUInt32() throws {
    let output = try pointerPlans().map { try Output.overload($0) }.joined()
    #expect(output.contains("public func ColorToInt(_ color: Color) -> UInt32 {\n    UInt32(bitPattern: CRaylib.ColorToIntRawValue(color))\n}"))
    #expect(output.contains("Returns the same bits as `UInt32`."))
    // A plain int result is still an Int.
    #expect(output.contains("public func GetFPS() -> Int {"))
}

@Test(arguments: [
    // The parameter is gone.
    ([("LoadFontEx", "glyphs")], [], GeneratorError.unknownParameter(function: "LoadFontEx", parameter: "glyphs")),
    // The parameter isn't a pointer.
    ([("LoadFontEx", "fontSize")], [], GeneratorError.wrongType(function: "LoadFontEx", name: "fontSize", type: "int", expected: "a pointer")),
    // The function is gone.
    ([("LoadFontData", "codepoints")], [], GeneratorError.unknownParameter(function: "LoadFontData", parameter: "codepoints")),
    // The result isn't an int.
    ([], ["LoadFontEx"], GeneratorError.wrongType(function: "LoadFontEx", name: "result", type: "Font", expected: "int")),
    // The function is gone.
    ([], ["ColorToHex"], GeneratorError.unknownParameter(function: "ColorToHex", parameter: "result")),
] as [([(function: String, parameter: String)], [String], GeneratorError)])
func pointerTablesNeedAMatchInTheHeader(
    nullable: [(function: String, parameter: String)], bitPatterns: [String], error: GeneratorError
) throws {
    #expect(throws: error) { try pointerPlans(nullable: nullable, bitPatterns: bitPatterns) }
}

/// Functions for the string-result table, and a struct with a fixed-size char array.
private let stringHeader = """
#define RAYLIB_VERSION "9.9"
typedef struct ModelAnimation {
    int boneCount;          // Number of bones
    char name[32];          // Animation name
} ModelAnimation;
RLAPI const char *GetFileExtension(const char *fileName);         // Get pointer to extension for a filename string
RLAPI const char *TextSubtext(const char *text, int position, int length); // Get a piece of a text string
RLAPI char *TextToUpper(const char *text);                         // Get upper case version of provided string
RLAPI const char *GetGamepadName(int gamepad);                     // Get gamepad internal name id
RLAPI char *LoadFileText(const char *fileName);                    // Load text data from file
"""

private func stringPlans(_ entries: [(function: String, null: Output.NullString)]) throws -> [Output.OverloadPlan] {
    try Output.overloadPlans(for: try RaylibHeader(parsing: stringHeader), tables: Output.OverloadTables(stringResults: entries))
}

@Test func stringResultsReturnACopiedString() throws {
    let plans = try stringPlans([
        ("GetFileExtension", .nil), ("TextSubtext", .empty), ("TextToUpper", .empty),
        ("GetGamepadName", .nilUnless("IsGamepadAvailable(gamepad)")),
    ])
    let output = try plans.map { try Output.overload($0) }.joined()

    #expect(output.contains("""
        public func GetFileExtension(_ fileName: UnsafePointer<CChar>) -> String? {
            CRaylib.GetFileExtensionRawValue(fileName).map { String(cString: $0) }
        }
        """))
    #expect(output.contains("""
        public func TextSubtext(_ text: UnsafePointer<CChar>, _ position: Int, _ length: Int) -> String {
            CRaylib.TextSubtextRawValue(text, Int32(clamping: position), Int32(clamping: length)).map { String(cString: $0) } ?? ""
        }
        """))
    // A non-const char * is borrowed too.
    #expect(output.contains("public func TextToUpper(_ text: UnsafePointer<CChar>) -> String {"))
    #expect(output.contains("""
        public func GetGamepadName(_ gamepad: Int) -> String? {
            guard IsGamepadAvailable(gamepad) else { return nil }
            return CRaylib.GetGamepadNameRawValue(Int32(clamping: gamepad)).map { String(cString: $0) }
        }
        """))
    #expect(output.contains("since raylib may reuse or free it. Returns `nil` where it returns `NULL`."))
    // Owned strings keep their C form, and their C name.
    #expect(!output.contains("LoadFileText"))
}

@Test(arguments: [
    ("GetFileStem", GeneratorError.unknownParameter(function: "GetFileStem", parameter: "result")),
    ("TextSubtext", nil),
] as [(String, GeneratorError?)])
func stringResultsNeedAStringResultInTheHeader(function: String, error: GeneratorError?) throws {
    if let error {
        #expect(throws: error) { try stringPlans([(function, .empty)]) }
    } else {
        #expect(try stringPlans([(function, .empty)]).contains { $0.function.name == function && $0.result == .string(.empty) })
    }
    // An int result isn't a string.
    let header = try RaylibHeader(parsing: overloadHeader)
    #expect(throws: GeneratorError.wrongType(function: "GetScreenWidth", name: "result", type: "int", expected: "char * or const char *")) {
        try Output.overloadPlans(for: header, tables: Output.OverloadTables(stringResults: [("GetScreenWidth", .empty)]))
    }
}

@Test func charArrayFieldsBecomeStrings() throws {
    // The sample header has the enums the API notes check for.
    let header = try RaylibHeader(parsing: sampleHeader + "\n" + """
        typedef struct ModelAnimation {
            int boneCount;          // Number of bones
            char name[32];          // Animation name
        } ModelAnimation;
        """)
    let fields = try Output.fields(for: header, typedFields: [])
    #expect(fields.contains("""
        extension ModelAnimation {
            /// Animation name.
            ///
            /// raylib stores this as a C `char[32]`, which Swift sees as the tuple
            /// `nameRawValue`. This reads it up to its first zero byte, and replaces invalid UTF-8.
            public var name: String {
                withUnsafeBytes(of: nameRawValue) { bytes in
                    String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
                }
            }
        }
        """))

    let notes = try Output.apiNotes(for: header, typedFields: [], renamedFunctions: [])
    #expect(notes.contains("""
        - Name: ModelAnimation
          Fields:
          - Name: boneCount
            SwiftName: boneCountRawValue
          - Name: name
            SwiftName: nameRawValue

        """))
}

@Test func intFieldsBecomeInt() throws {
    let header = try RaylibHeader(parsing: sampleHeader + "\n" + """
        typedef enum {
            PIXELFORMAT_UNCOMPRESSED_GRAYSCALE = 1, // 8 bit per pixel (no alpha)
        } PixelFormat;

        typedef struct Texture {
            unsigned int id;        // OpenGL texture id
            int width;              // Texture base width
            int format;             // Data format (PixelFormat type)
        } Texture;
        """)
    let table: [Output.TypedField] = [("Texture", "format", "PixelFormat")]
    let fields = try Output.fields(for: header, typedFields: table)
    #expect(fields.contains("""
            public var width: Int {
                get { Int(widthRawValue) }
                set { widthRawValue = Int32(newValue) }
            }
        """))
    // A typed field keeps its enum, and an unsigned one stays as imported.
    #expect(fields.contains("public var format: PixelFormat {"))
    #expect(!fields.contains("public var id:"))
    #expect(fields.contains("public init(id: UInt32, width: Int, format: PixelFormat) {"))
    #expect(fields.contains("self.init(id: id, widthRawValue: Int32(width), formatRawValue: Int32(truncatingIfNeeded: format.rawValue))"))
    // Camera3D has a float array, so its plain int field gets a property but no initializer.
    #expect(fields.contains("public var projection: Int {"))
    #expect(!fields.contains("public init(position:"))

    let notes = try Output.apiNotes(for: header, typedFields: table, renamedFunctions: [])
    #expect(notes.contains("""
        - Name: Texture
          Fields:
          - Name: width
            SwiftName: widthRawValue
          - Name: format
            SwiftName: formatRawValue

        """))
    #expect(!notes.contains("SwiftName: idRawValue"))
}

@Test func handWrittenFunctionsAreRenamedButNotGenerated() throws {
    let header = try RaylibHeader(parsing: stringHeader)
    let plans = try Output.overloadPlans(
        for: header, tables: Output.OverloadTables(stringResults: [("TextSubtext", .empty)], handWritten: ["GetGamepadName"]))
    #expect(plans.map(\.function.name) == ["TextSubtext"])

    #expect(throws: GeneratorError.unknownFunction("TextInsert")) {
        try Output.overloadPlans(for: header, tables: Output.OverloadTables(handWritten: ["TextInsert"]))
    }
    #expect(throws: GeneratorError.handWrittenAndGenerated("TextSubtext")) {
        try Output.overloadPlans(
            for: header, tables: Output.OverloadTables(stringResults: [("TextSubtext", .empty)], handWritten: ["TextSubtext"]))
    }
}

/// Functions under three section headings, for the isolation tables.
private let isolationHeader = """
#define RAYLIB_VERSION "9.9"
//------------------------------------------------------------------------------------
// Window-related functions
RLAPI void InitWindow(int width, int height, const char *title);  // Initialize window
RLAPI const char *GetClipboardText(void);                         // Get clipboard text
// Collision functions
RLAPI bool CheckCollisionRecs(Rectangle rec1, Rectangle rec2);    // Check collision
RLAPI Image LoadImageFromScreen(void);                            // Read the screen
// Misc. functions
RLAPI void TraceLog(int logLevel, const char *text, ...);         // Log a message
RLAPI void TakeScreenshot(const char *fileName);                  // Take a screenshot
"""

private let isolationTables = Output.IsolationTables(
    freeSections: ["Collision functions"],
    freeFunctions: ["TraceLog"],
    mainActorFunctions: ["LoadImageFromScreen"]
)

@Test func functionsRecordTheirSection() throws {
    let header = try RaylibHeader(parsing: isolationHeader)
    #expect(header.functions.map(\.section) == [
        "Window-related functions", "Window-related functions",
        "Collision functions", "Collision functions",
        "Misc. functions", "Misc. functions",
    ])
}

@Test func functionsAreOnTheMainActorUnlessFreed() throws {
    let header = try RaylibHeader(parsing: isolationHeader)
    #expect(try Output.mainActorFunctions(in: header, tables: isolationTables)
        == ["InitWindow", "GetClipboardText", "LoadImageFromScreen", "TakeScreenshot"])

    let text = try Output.isolationHeader(for: header, tables: isolationTables)
    #expect(text.contains("CRAYLIB_MAIN_ACTOR void InitWindow(int width, int height, const char *title);\n"))
    #expect(text.contains("CRAYLIB_MAIN_ACTOR const char *GetClipboardText(void);\n"))
    #expect(text.contains("CRAYLIB_MAIN_ACTOR Image LoadImageFromScreen(void);\n"))
    #expect(!text.contains("CheckCollisionRecs"))
    #expect(!text.contains("TraceLog"))
}

@Test(arguments: [
    (Output.IsolationTables(freeSections: ["Shapes functions"]), GeneratorError.unknownSection("Shapes functions")),
    (Output.IsolationTables(freeFunctions: ["DrawPixel"]), GeneratorError.unknownIsolatedFunction("DrawPixel")),
    (Output.IsolationTables(mainActorFunctions: ["InitWindow"]), GeneratorError.mainActorOutsideFreeSection("InitWindow")),
])
func isolationTablesNeedAMatchInTheHeader(tables: Output.IsolationTables, error: GeneratorError) throws {
    let header = try RaylibHeader(parsing: isolationHeader)
    #expect(throws: error) { try Output.mainActorFunctions(in: header, tables: tables) }
}

@Test func overloadsOfMainActorFunctionsAreMainActor() throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let header = try RaylibHeader(parsing: String(contentsOf: root.appendingPathComponent(Generator.Path.header), encoding: .utf8))
    let overloads = try Output.overloads(for: header)
    #expect(overloads.contains("@MainActor\n@inlinable\npublic func InitWindow("))
    // GetImageColor reads only its image, so it's free.
    #expect(overloads.contains("values.\n@inlinable\npublic func GetImageColor("))
}
