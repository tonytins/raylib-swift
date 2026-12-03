/// Renders the generated files from a parsed header. Output depends only on the header,
/// so running the generator twice gives the same bytes, and CI can check it with `git diff`.
public enum Output {
    /// Enums raylib uses as bit masks, imported as option sets rather than enums.
    public static let optionSets: Set<String> = ["ConfigFlags", "Gesture"]

    /// The parameters that take an enum value as a plain `int` or `unsigned int`, by
    /// function. Each gets an overload taking the Swift type instead.
    public static let typedParameters: [(function: String, parameter: String, type: String)] = [
        ("IsWindowState", "flag", "ConfigFlags"),
        ("SetWindowState", "flags", "ConfigFlags"),
        ("ClearWindowState", "flags", "ConfigFlags"),
        ("SetConfigFlags", "flags", "ConfigFlags"),
        ("BeginBlendMode", "mode", "BlendMode"),
        ("SetShaderValue", "uniformType", "ShaderUniformDataType"),
        ("SetShaderValueV", "uniformType", "ShaderUniformDataType"),
        ("SetTraceLogLevel", "logLevel", "TraceLogLevel"),
        ("IsKeyPressed", "key", "KeyboardKey"),
        ("IsKeyPressedRepeat", "key", "KeyboardKey"),
        ("IsKeyDown", "key", "KeyboardKey"),
        ("IsKeyReleased", "key", "KeyboardKey"),
        ("IsKeyUp", "key", "KeyboardKey"),
        ("GetKeyName", "key", "KeyboardKey"),
        ("SetExitKey", "key", "KeyboardKey"),
        ("IsGamepadButtonPressed", "button", "GamepadButton"),
        ("IsGamepadButtonDown", "button", "GamepadButton"),
        ("IsGamepadButtonReleased", "button", "GamepadButton"),
        ("IsGamepadButtonUp", "button", "GamepadButton"),
        ("GetGamepadAxisMovement", "axis", "GamepadAxis"),
        ("IsMouseButtonPressed", "button", "MouseButton"),
        ("IsMouseButtonDown", "button", "MouseButton"),
        ("IsMouseButtonReleased", "button", "MouseButton"),
        ("IsMouseButtonUp", "button", "MouseButton"),
        ("SetMouseCursor", "cursor", "MouseCursor"),
        ("SetGesturesEnabled", "flags", "Gesture"),
        ("IsGestureDetected", "gesture", "Gesture"),
        ("UpdateCamera", "mode", "CameraMode"),
        ("LoadImageRaw", "format", "PixelFormat"),
        ("ImageFormat", "newFormat", "PixelFormat"),
        ("LoadTextureCubemap", "layout", "CubemapLayout"),
        ("SetTextureFilter", "filter", "TextureFilter"),
        ("SetTextureWrap", "wrap", "TextureWrap"),
        ("GetPixelColor", "format", "PixelFormat"),
        ("SetPixelColor", "format", "PixelFormat"),
        ("GetPixelDataSize", "format", "PixelFormat"),
        ("LoadFontData", "type", "FontType"),
        ("SetMaterialTexture", "mapType", "MaterialMapIndex"),
    ]

    /// The pointer parameters raylib gives a meaning to `NULL` for, by function: "the default
    /// characters" for codepoints, "no filter" for a file filter. Each is optional in the
    /// overload. Other pointer parameters aren't, so `nil` can't reach a function that
    /// doesn't expect it, even where raylib happens to check for it.
    public static let nullableParameters: [(function: String, parameter: String)] = [
        ("LoadFontEx", "codepoints"),
        ("LoadFontFromMemory", "codepoints"),
        ("LoadFontData", "codepoints"),
        ("GetDirectoryFileCountEx", "filter"),
    ]

    /// The `unsigned int` parameters that hold a count or a size, by function. Each takes
    /// `Int`, clamped to `UInt32`, like an `int` parameter. Other `unsigned int` parameters
    /// (seeds, hex colors) are bit patterns, and stay `UInt32`.
    public static let countParameters: [(function: String, parameter: String)] = [
        ("LoadRandomSequence", "count"),
        ("MemAlloc", "size"),
        ("MemRealloc", "size"),
        ("LoadAudioStream", "sampleRate"),
        ("LoadAudioStream", "sampleSize"),
        ("LoadAudioStream", "channels"),
    ]

    /// The functions whose `unsigned int` result is a count or a length, returned as `Int`.
    /// Other `unsigned int` results (hashes) stay `UInt32`.
    public static let countResults: [String] = ["GetDirectoryFileCount", "GetDirectoryFileCountEx", "TextLength"]

    /// The functions whose `int` result is a bit pattern, returned as `UInt32` with the same
    /// bits. `ColorToInt` packs `0xRRGGBBAA`, which C's `int` makes negative for any red of
    /// 128 or more; as `UInt32` it prints as hex and goes straight back into `GetColor`.
    public static let bitPatternResults: [String] = ["ColorToInt"]

    /// The functions whose `int` result holds an enum, option set or character, by function.
    /// An option set is returned as is, empty when nothing is set. An enum or
    /// `Unicode.Scalar` is optional, and `nil` where raylib returns 0 for "nothing queued";
    /// a code point that isn't a valid scalar is `nil` too.
    public static let typedResults: [(function: String, type: String)] = [
        ("GetKeyPressed", "KeyboardKey"),
        ("GetCharPressed", "Unicode.Scalar"),
        ("GetGamepadButtonPressed", "GamepadButton"),
        ("GetGestureDetected", "Gesture"),
    ]

    /// What a string result gives where raylib would return `NULL`.
    public enum NullString: Equatable, Sendable {
        /// An empty string. raylib doesn't return `NULL` for valid arguments; this guards
        /// against it anyway.
        case empty
        /// `nil`: `NULL` means something, such as "no extension" or "no clipboard text".
        case `nil`
        /// `nil` without calling raylib unless this Swift condition holds, for a function
        /// that doesn't check its own arguments; `nil` where it returns `NULL`, too.
        case nilUnless(String)
    }

    /// The functions that return a C string raylib owns (a static buffer the next call
    /// overwrites, a pointer into an argument, or GLFW's memory), by function. Each returns a
    /// Swift `String`, copied before the overload returns, so the buffer can't change under
    /// it. Functions that return memory the caller frees (`LoadFileText`, the `…Alloc` text
    /// functions) aren't here: a copy would change who frees it.
    public static let stringResults: [(function: String, null: NullString)] = [
        ("GetMonitorName", .empty),
        ("GetClipboardText", .nil),
        ("GetFileExtension", .nil),
        ("GetFileName", .empty),
        ("GetFileNameWithoutExt", .empty),
        ("GetDirectoryPath", .empty),
        ("GetPrevDirectoryPath", .empty),
        ("GetWorkingDirectory", .nil),
        ("GetApplicationDirectory", .empty),
        ("GetKeyName", .nil),
        // raylib reads its name array at any index; this checks the index first.
        ("GetGamepadName", .nilUnless("IsGamepadAvailable(gamepad)")),
        ("CodepointToUTF8", .empty),
        ("TextSubtext", .empty),
        ("TextRemoveSpaces", .empty),
        ("GetTextBetween", .empty),
        ("TextReplace", .empty),
        ("TextReplaceBetween", .empty),
        ("TextToUpper", .empty),
        ("TextToLower", .empty),
        ("TextToPascal", .empty),
        ("TextToSnake", .empty),
        ("TextToCamel", .empty),
    ]

    /// The functions raylib-swift writes by hand in place of raylib's, because raylib's has
    /// a bug or a C type an overload can't work around. The API notes rename the C function to
    /// `<name>RawValue`, as for an overload, but nothing is generated for it.
    ///
    /// - `TextInsert` and `TextInsertAlloc` read past the end of their text and drop
    ///   characters (raylib 6.0); the Swift ones are in TextInsert.swift.
    /// - `SetTraceLogCallback` takes a callback with a `va_list`, which Swift can't write on
    ///   Linux; the Swift one, in TraceLog.swift, takes the finished message.
    public static let handWritten: [String] = ["SetTraceLogCallback", "TextInsert", "TextInsertAlloc"]

    /// The overload tables together, so a test can pass just the ones it checks.
    struct OverloadTables {
        var typedParameters: [(function: String, parameter: String, type: String)] = []
        var countParameters: [(function: String, parameter: String)] = []
        var nullableParameters: [(function: String, parameter: String)] = []
        var countResults: [String] = []
        var bitPatternResults: [String] = []
        var typedResults: [(function: String, type: String)] = []
        var stringResults: [(function: String, null: NullString)] = []
        var handWritten: [String] = []

        /// The tables above, which the generated files use.
        static var raylib: OverloadTables {
            OverloadTables(
                typedParameters: Output.typedParameters, countParameters: Output.countParameters,
                nullableParameters: Output.nullableParameters, countResults: Output.countResults,
                bitPatternResults: Output.bitPatternResults, typedResults: Output.typedResults,
                stringResults: Output.stringResults, handWritten: Output.handWritten)
        }
    }

    /// The C name the API notes give every function that has an overload: `GetScreenWidth`
    /// becomes `GetScreenWidthRawValue`.
    static func rawFunctionName(_ function: String) -> String { function + "RawValue" }

    /// What the Swift overload of one function changes from the C function.
    struct OverloadPlan {
        var function: CFunction
        /// Parameters that take an enum or option set, by name.
        var typed: [String: String]
        /// `unsigned int` parameters that take `Int`.
        var counts: Set<String>
        /// Pointer parameters that take an optional.
        var nullable: Set<String> = []
        /// What the overload returns.
        var result: Result
        /// Whether any parameter's type differs from C's; otherwise only the result does.
        var changesParameters: Bool
    }

    /// What an overload returns in place of the C result.
    enum Result: Equatable {
        /// C's own type.
        case unchanged
        /// `Int`, for an `int` or a count.
        case int
        /// `UInt32` with C's bits, from ``bitPatternResults``.
        case bitPattern
        /// An enum, option set or `Unicode.Scalar`, from ``typedResults``.
        case typed(String)
        /// A copied `String`, from ``stringResults``.
        case string(NullString)
    }

    /// The overload plan for every function that gets one, in header order. Checks the
    /// tables against the header; an entry the header doesn't match stops the generator.
    static func overloadPlans(
        for header: RaylibHeader, tables: OverloadTables = .raylib
    ) throws(GeneratorError) -> [OverloadPlan] {
        let enumNames = Set(header.enums.map(\.name))
        var typedByFunction: [String: [String: String]] = [:]
        for entry in tables.typedParameters {
            guard enumNames.contains(entry.type) else { throw GeneratorError.unknownEnum(entry.type) }
            typedByFunction[entry.function, default: [:]][entry.parameter] = entry.type
        }
        // Each function's result comes from one table at most; with two, the last wins.
        var resultByFunction: [String: (result: Result, cType: Set<String>)] = [:]
        for name in tables.countResults {
            resultByFunction[name] = (.int, ["unsigned int"])
        }
        for name in tables.bitPatternResults {
            resultByFunction[name] = (.bitPattern, ["int"])
        }
        for entry in tables.typedResults {
            guard entry.type == "Unicode.Scalar" || enumNames.contains(entry.type) else {
                throw GeneratorError.unknownEnum(entry.type)
            }
            resultByFunction[entry.function] = (.typed(entry.type), ["int"])
        }
        for entry in tables.stringResults {
            resultByFunction[entry.function] = (.string(entry.null), ["const char *", "char *"])
        }
        var countsByFunction: [String: Set<String>] = [:]
        for entry in tables.countParameters {
            countsByFunction[entry.function, default: []].insert(entry.parameter)
        }
        var nullableByFunction: [String: Set<String>] = [:]
        for entry in tables.nullableParameters {
            nullableByFunction[entry.function, default: []].insert(entry.parameter)
        }

        var plans: [OverloadPlan] = []
        var seen: Set<String> = []
        for function in header.functions {
            if tables.handWritten.contains(function.name) {
                seen.insert(function.name)
                continue
            }
            let typed = typedByFunction[function.name] ?? [:]
            let counts = countsByFunction[function.name] ?? []
            let nullable = nullableByFunction[function.name] ?? []
            for name in typed.keys.sorted() where !function.parameters.contains(where: { $0.name == name }) {
                throw GeneratorError.unknownParameter(function: function.name, parameter: name)
            }
            for name in counts.sorted() {
                guard let parameter = function.parameters.first(where: { $0.name == name }) else {
                    throw GeneratorError.unknownParameter(function: function.name, parameter: name)
                }
                guard parameter.type == "unsigned int" else {
                    throw GeneratorError.wrongType(function: function.name, name: name, type: parameter.type, expected: "unsigned int")
                }
            }
            for name in nullable.sorted() {
                guard let parameter = function.parameters.first(where: { $0.name == name }) else {
                    throw GeneratorError.unknownParameter(function: function.name, parameter: name)
                }
                guard parameter.type.hasSuffix("*") else {
                    throw GeneratorError.wrongType(function: function.name, name: name, type: parameter.type, expected: "a pointer")
                }
            }
            let tableResult = resultByFunction[function.name]
            if let tableResult, !tableResult.cType.contains(function.returnType) {
                let expected = tableResult.cType.sorted().joined(separator: " or ")
                throw GeneratorError.wrongType(function: function.name, name: "result", type: function.returnType, expected: expected)
            }
            let isInTable = !typed.isEmpty || !counts.isEmpty || !nullable.isEmpty || tableResult != nil
            if isInTable { seen.insert(function.name) }

            let changesParameters = !typed.isEmpty || !counts.isEmpty || !nullable.isEmpty
                || function.parameters.contains { $0.type == "int" }
            let result = tableResult?.result ?? (function.returnType == "int" ? .int : .unchanged)
            guard !function.isVariadic, changesParameters || result != .unchanged else { continue }
            let plan = OverloadPlan(
                function: function, typed: typed, counts: counts, nullable: nullable,
                result: result, changesParameters: changesParameters)
            // A function named in a table must get its overload; any other is skipped if
            // the generator can't spell one of its types, and keeps only its C form.
            if !isInTable, (try? overload(plan)) == nil { continue }
            plans.append(plan)
        }
        for entry in tables.typedParameters where !seen.contains(entry.function) {
            throw GeneratorError.unknownParameter(function: entry.function, parameter: entry.parameter)
        }
        for entry in tables.countParameters + tables.nullableParameters where !seen.contains(entry.function) {
            throw GeneratorError.unknownParameter(function: entry.function, parameter: entry.parameter)
        }
        let resultFunctions = tables.countResults + tables.bitPatternResults
            + tables.typedResults.map(\.function) + tables.stringResults.map(\.function)
        let tabled = tables.typedParameters.map(\.function) + tables.countParameters.map(\.function)
            + tables.nullableParameters.map(\.function) + resultFunctions
        for name in tables.handWritten {
            if tabled.contains(name) { throw GeneratorError.handWrittenAndGenerated(name) }
            if !seen.contains(name) { throw GeneratorError.unknownFunction(name) }
        }
        for name in resultFunctions where !seen.contains(name) {
            throw GeneratorError.unknownParameter(function: name, parameter: "result")
        }
        return plans
    }

    /// A struct field that holds an enum value as a plain C `int`. The API notes rename the
    /// C field to `<field>RawValue`, and `Fields.swift` puts a property of the Swift type
    /// under the field's own name, so `camera.projection = .perspective` reads as in C.
    public typealias TypedField = (structure: String, field: String, type: String)

    /// The struct fields that get a typed property; see ``TypedField``.
    public static let typedFields: [TypedField] = [
        ("Image", "format", "PixelFormat"),
        ("Texture", "format", "PixelFormat"),
        ("NPatchInfo", "layout", "NPatchLayout"),
        ("Camera3D", "projection", "CameraProjection"),
    ]

    /// The C name the API notes give a typed field: `projection` becomes `projectionRawValue`.
    static func rawFieldName(_ field: String) -> String { field + "RawValue" }

    /// Checks ``typedFields`` against the header, returning each entry's struct, in table order.
    static func typedFieldStructs(in header: RaylibHeader, _ typedFields: [TypedField]) throws(GeneratorError) -> [CStruct] {
        let enumNames = Set(header.enums.map(\.name))
        var structs: [CStruct] = []
        for entry in typedFields {
            guard enumNames.contains(entry.type) else { throw GeneratorError.unknownEnum(entry.type) }
            guard let structure = header.structs.first(where: { $0.name == entry.structure }),
                  let field = structure.fields.first(where: { $0.name == entry.field }) else {
                throw GeneratorError.unknownField(structure: entry.structure, field: entry.field)
            }
            guard field.type == "int", field.arrayCount == nil else {
                throw GeneratorError.untypedField(structure: entry.structure, field: entry.field, type: field.type)
            }
            if !structs.contains(where: { $0.name == structure.name }) { structs.append(structure) }
        }
        return structs
    }

    /// The fixed-size `char` arrays in raylib's structs, such as `ModelAnimation.name`, which
    /// Swift imports as tuples of `CChar`. The API notes rename each to `<field>RawValue`, and
    /// `Fields.swift` puts a read-only `String` under the field's own name.
    static func textFields(in header: RaylibHeader) -> [(structure: String, field: CField)] {
        header.structs.flatMap { structure in
            structure.fields.filter { $0.type == "char" && $0.arrayCount != nil }.map { (structure.name, $0) }
        }
    }

    /// The plain `int` fields in raylib's structs that aren't in `typedFields`: sizes,
    /// counts and offsets, such as `Texture.width` and `Model.meshCount`. The API notes
    /// rename each to `<field>RawValue`, and `Fields.swift` puts an `Int` under the field's
    /// own name, so it mixes with the `Int` the overloads take and return.
    static func intFields(in header: RaylibHeader, typedFields: [TypedField]) -> [(structure: String, field: CField)] {
        header.structs.flatMap { structure in
            structure.fields.filter { field in
                field.type == "int" && field.arrayCount == nil
                    && !typedFields.contains { $0.structure == structure.name && $0.field == field.name }
            }.map { (structure.name, $0) }
        }
    }

    /// `CRaylib.apinotes`: imports each enum as a Swift enum or option set with camel-case
    /// case names. Enums are open (`NSEnum`), so a value raylib adds later can't trap a switch.
    /// The fields in ``typedFields``, ``intFields(in:typedFields:)`` and ``textFields(in:)``
    /// are renamed to make room for their Swift properties, and
    /// every function with an overload, or in ``handWritten``, to make room for the Swift one.
    /// `renamedFunctions` defaults to those.
    public static func apiNotes(
        for header: RaylibHeader, typedFields: [TypedField] = typedFields, renamedFunctions: [CFunction]? = nil
    ) throws(GeneratorError) -> String {
        var renamed = renamedFunctions ?? []
        if renamedFunctions == nil {
            let names = Set(try overloadPlans(for: header).map(\.function.name) + handWritten)
            renamed = header.functions.filter { names.contains($0.name) }
        }
        var functions = ""
        for function in renamed {
            let labels = function.parameters.map { _ in "_:" }.joined()
            functions += "- Name: \(function.name)\n  SwiftName: '\(rawFunctionName(function.name))(\(labels))'\n"
        }
        for name in optionSets.sorted() where !header.enums.contains(where: { $0.name == name }) {
            throw GeneratorError.unknownEnum(name)
        }
        // Renamed fields, in header order.
        _ = try typedFieldStructs(in: header, typedFields)
        let ints = intFields(in: header, typedFields: typedFields)
        let text = textFields(in: header)
        var tags = ""
        for structure in header.structs {
            let renamed = structure.fields.filter { field in
                typedFields.contains { $0.structure == structure.name && $0.field == field.name }
                    || ints.contains { $0.structure == structure.name && $0.field.name == field.name }
                    || text.contains { $0.structure == structure.name && $0.field.name == field.name }
            }
            guard !renamed.isEmpty else { continue }
            tags += "- Name: \(structure.name)\n  Fields:\n"
            for field in renamed {
                tags += "  - Name: \(field.name)\n    SwiftName: \(rawFieldName(field.name))\n"
            }
        }
        var enumerators = ""
        for cEnum in header.enums {
            let kind = optionSets.contains(cEnum.name) ? "NSOptions" : "NSEnum"
            tags += "- Name: \(cEnum.name)\n  EnumKind: \(kind)\n"
            for (constant, name) in zip(cEnum.constants, try Naming.caseNames(for: cEnum.constants)) {
                enumerators += "- Name: \(constant)\n  SwiftName: '\(name)'\n"
            }
        }
        return """
        # \(banner(header))
        ---
        Name: CRaylib
        Functions:
        \(functions)Tags:
        \(tags)Enumerators:
        \(enumerators)
        """
    }

    /// Which raylib functions are `@MainActor`. raylib keeps its state in globals, its
    /// OpenGL context belongs to the thread that opened the window, and on macOS GLFW needs
    /// the main thread, so every function is on the main actor unless it's listed here as
    /// free: one that touches only its arguments, such as a collision check, or decodes
    /// data on the CPU, so assets can load on another thread.
    ///
    /// A function raylib adds later is on the main actor until someone frees it: calling it
    /// elsewhere is then a compile error rather than a crash.
    struct IsolationTables: Sendable {
        /// raylib.h's section headings (``CFunction/section``) whose functions are free.
        var freeSections: [String] = []
        /// Functions outside those sections that are free.
        var freeFunctions: [String] = []
        /// Functions inside those sections that aren't: they read the GPU or the default
        /// font raylib loads with the window.
        var mainActorFunctions: [String] = []

        static var raylib: IsolationTables {
            IsolationTables(
                freeSections: [
                    "Spline segment point evaluation functions, for a given t [0.0f .. 1.0f]",
                    "Basic shapes collision detection functions",
                    "NOTE: These functions do not require GPU access",
                    "Image generation functions",
                    "Image manipulation functions",
                    "NOTE: Image software-rendering functions (CPU)",
                    "Color/pixel related functions",
                    "Collision detection functions",
                ],
                freeFunctions: [
                    // raylib logs from its audio thread too.
                    "TraceLog",
                    "MemAlloc", "MemRealloc", "MemFree",
                    "LoadFileData", "UnloadFileData", "SaveFileData",
                    "LoadFileText", "UnloadFileText", "SaveFileText",
                    "LoadFontData", "GenImageFontAtlas", "UnloadFontData",
                    "LoadWave", "LoadWaveFromMemory", "IsWaveValid", "UnloadWave",
                    "ExportWave", "ExportWaveAsCode",
                    "WaveCopy", "WaveCrop", "WaveFormat", "LoadWaveSamples", "UnloadWaveSamples",
                ],
                mainActorFunctions: [
                    "LoadImageFromTexture", "LoadImageFromScreen",
                    "ImageText", "ImageTextEx", "ImageDrawText", "ImageDrawTextEx",
                ]
            )
        }
    }

    /// The names of the functions on the main actor, after checking `tables` against the
    /// header.
    static func mainActorFunctions(in header: RaylibHeader, tables: IsolationTables = .raylib) throws(GeneratorError) -> Set<String> {
        let sections = Set(header.functions.map(\.section))
        for section in tables.freeSections where !sections.contains(section) {
            throw GeneratorError.unknownSection(section)
        }
        let names = Set(header.functions.map(\.name))
        for name in tables.freeFunctions + tables.mainActorFunctions where !names.contains(name) {
            throw GeneratorError.unknownIsolatedFunction(name)
        }
        let freeSections = Set(tables.freeSections)
        for name in tables.mainActorFunctions {
            guard let function = header.functions.first(where: { $0.name == name }),
                  freeSections.contains(function.section) else {
                throw GeneratorError.mainActorOutsideFreeSection(name)
            }
        }
        let free = Set(tables.freeFunctions)
        let pinned = Set(tables.mainActorFunctions)
        return Set(header.functions.filter { function in
            pinned.contains(function.name)
                || !(free.contains(function.name) || freeSections.contains(function.section))
        }.map(\.name))
    }

    /// `CRaylibIsolation.h`: a second declaration of each main-actor function, carrying
    /// Swift's `@MainActor` as a Clang attribute. Clang merges it into raylib's own
    /// declaration, so the C function (under its `RawValue` name, where it has one) is
    /// isolated too. API notes can't carry the attribute in Swift 6.2.
    ///
    /// Variadic functions are left out: Swift can't call them.
    public static func isolationHeader(for header: RaylibHeader) throws(GeneratorError) -> String {
        try isolationHeader(for: header, tables: .raylib)
    }

    static func isolationHeader(for header: RaylibHeader, tables: IsolationTables) throws(GeneratorError) -> String {
        let isolated = try mainActorFunctions(in: header, tables: tables)
        var body = ""
        for function in header.functions where isolated.contains(function.name) && !function.isVariadic {
            let parameters = function.parameters.isEmpty
                ? "void"
                : function.parameters.map { "\($0.type)\($0.type.hasSuffix("*") ? "" : " ")\($0.name)" }.joined(separator: ", ")
            let space = function.returnType.hasSuffix("*") ? "" : " "
            body += "CRAYLIB_MAIN_ACTOR \(function.returnType)\(space)\(function.name)(\(parameters));\n"
        }
        return """
        // \(banner(header))
        //
        // Puts raylib's functions on Swift's main actor, except those Output.IsolationTables
        // frees. CRaylib.h includes this after raylib.h.

        #ifndef CRAYLIB_ISOLATION_H
        #define CRAYLIB_ISOLATION_H

        #define CRAYLIB_MAIN_ACTOR __attribute__((swift_attr("@MainActor")))

        \(body)
        #endif

        """
    }

    /// `Colors.swift`: raylib's color macros, which Swift can't import as written.
    public static func colors(for header: RaylibHeader) -> String {
        var body = ""
        for color in header.colors {
            let c = color.components
            let doc = color.comment.isEmpty ? color.name : color.comment
            body += """
                /// \(doc) (`\(color.name)`).
                public static let \(Naming.colorName(for: color.name)) = Color(r: \(c[0]), g: \(c[1]), b: \(c[2]), a: \(c[3]))

            """
        }
        return """
        // \(banner(header))

        import CRaylib

        extension Color {
        \(body)}

        """
    }

    /// `Overloads.swift`: a Swift-typed overload of each function that takes or returns an
    /// `int`, or appears in one of the tables.
    ///
    /// Each `int` parameter becomes `Int`, Swift's everyday integer, and an `int` result is
    /// returned as `Int`. The parameters in ``typedParameters`` take their enum or option
    /// set, those in ``countParameters`` take `Int`, and those in ``nullableParameters`` an
    /// optional; the functions in ``countResults`` return `Int`, those in ``typedResults``
    /// their Swift type, and those in ``bitPatternResults`` `UInt32`. Variadic functions get
    /// no overload, nor do ones with a type ``swiftType(for:in:isReturn:)`` can't spell.
    ///
    /// Every overload takes the plain name, and the API notes rename the C function to
    /// `<name>RawValue`. With both visible, a call the overload doesn't fit, such as one
    /// passing `nil` or `Int32`, quietly picked the C function instead.
    public static func overloads(for header: RaylibHeader) throws(GeneratorError) -> String {
        let isolated = try mainActorFunctions(in: header)
        var body = ""
        for plan in try overloadPlans(for: header) {
            body += try overload(plan, isMainActor: isolated.contains(plan.function.name))
        }
        return """
        // \(banner(header))

        import CRaylib

        \(body)
        """
    }

    static func overload(_ plan: OverloadPlan, isMainActor: Bool = false) throws(GeneratorError) -> String {
        let function = plan.function
        var parameters: [String] = []
        var arguments: [String] = []
        var clamped: [String] = []
        for parameter in function.parameters {
            let name = swiftIdentifier(parameter.name)
            if let enumType = plan.typed[parameter.name] {
                parameters.append("_ \(name): \(enumType)")
                let integer = try swiftType(for: parameter.type, in: function.name, isReturn: false)
                arguments.append("\(integer)(truncatingIfNeeded: \(name).rawValue)")
            } else if parameter.type == "int" || plan.counts.contains(parameter.name) {
                let integer = try swiftType(for: parameter.type, in: function.name, isReturn: false)
                parameters.append("_ \(name): Int")
                arguments.append("\(integer)(clamping: \(name))")
                if !clamped.contains(integer) { clamped.append(integer) }
            } else {
                var type = try swiftType(for: parameter.type, in: function.name, isReturn: false)
                if plan.nullable.contains(parameter.name) { type += "?" }
                parameters.append("_ \(name): \(type)")
                arguments.append(name)
            }
        }
        let cName = rawFunctionName(function.name)
        let call = "CRaylib.\(cName)(\(arguments.joined(separator: ", ")))"
        let cResult = try swiftType(for: function.returnType, in: function.name, isReturn: true)
        let returnType: String
        let body: String
        var resultNote = ""
        switch plan.result {
        case .unchanged:
            returnType = cResult
            body = call
        case .int:
            returnType = "Int"
            body = "Int(\(call))"
        case .bitPattern:
            returnType = "UInt32"
            body = "UInt32(bitPattern: \(call))"
            resultNote = " Returns the same bits as `UInt32`."
        case .typed(let type) where optionSets.contains(type):
            returnType = type
            body = "\(type)(rawValue: \(type).RawValue(truncatingIfNeeded: \(call)))"
        case .typed("Unicode.Scalar"):
            returnType = "Unicode.Scalar?"
            body = "let raw = \(call)\n    return raw == 0 ? nil : Unicode.Scalar(UInt32(truncatingIfNeeded: raw))"
            resultNote = " Returns `nil` where it returns 0."
        case .typed(let type):
            returnType = type + "?"
            body = "let raw = \(call)\n    return raw == 0 ? nil : \(type)(rawValue: \(type).RawValue(truncatingIfNeeded: raw))"
            resultNote = " Returns `nil` where it returns 0."
        case .string(let null):
            // String(cString:) replaces invalid UTF-8 rather than failing.
            let copy = "\(call).map { String(cString: $0) }"
            resultNote = " Copies the C string into a `String` before returning, since raylib may reuse or free it."
            switch null {
            case .empty:
                returnType = "String"
                body = copy + " ?? \"\""
            case .nil:
                returnType = "String?"
                body = copy
                resultNote += " Returns `nil` where it returns `NULL`."
            case .nilUnless(let condition):
                returnType = "String?"
                body = "guard \(condition) else { return nil }\n    return \(copy)"
                resultNote += " Returns `nil` without calling it unless `\(condition)`, and where it returns `NULL`."
            }
        }
        let arrow = returnType == "Void" ? "" : " -> \(returnType)"
        let comment = function.comment.isEmpty ? function.name : function.comment
        let doc = comment.hasSuffix(".") ? comment : comment + "."

        let clampTypes = (clamped.isEmpty ? ["Int32"] : clamped).map { "`\($0)`" }.joined(separator: " or ")
        var note = plan.changesParameters
            ? "Calls the C function, `\(cName)`, with `Int` arguments clamped to \(clampTypes) and typed arguments' raw values."
            : "The C function is `\(cName)`, which returns `\(cResult)`."
        note += resultNote
        return """
        /// \(doc)
        ///
        /// \(note)
        \(isMainActor ? "@MainActor\n" : "")@inlinable
        public func \(function.name)(\(parameters.joined(separator: ", ")))\(arrow) {
            \(body)
        }


        """
    }

    /// `Fields.swift`: for each struct with a field in ``typedFields`` or
    /// ``intFields(in:typedFields:)``, a property of the Swift type under each such field's
    /// own name, and a memberwise initializer that takes those types; and for each of
    /// ``textFields(in:)``, a read-only `String` under the field's own name.
    ///
    /// A struct with a C array field gets no initializer: Swift sees the array as a tuple,
    /// which makes a poor parameter. Its imported initializers still work.
    public static func fields(for header: RaylibHeader, typedFields: [TypedField] = typedFields) throws(GeneratorError) -> String {
        _ = try typedFieldStructs(in: header, typedFields)
        let ints = intFields(in: header, typedFields: typedFields)
        var body = ""
        for structure in header.structs {
            let typed = Dictionary(uniqueKeysWithValues: typedFields
                .filter { $0.structure == structure.name }
                .map { ($0.field, $0.type) })
            let intNames = Set(ints.filter { $0.structure == structure.name }.map(\.field.name))
            guard !typed.isEmpty || !intNames.isEmpty else { continue }

            var members = ""
            for field in structure.fields {
                let raw = rawFieldName(field.name)
                let doc = field.comment.isEmpty ? "The \(field.name) field." : (field.comment.hasSuffix(".") ? field.comment : field.comment + ".")
                if let type = typed[field.name] {
                    members += """
                        /// \(doc)
                        ///
                        /// raylib stores this as a C `int`, which Swift sees as `\(raw)`.
                        public var \(field.name): \(type) {
                            // The enum is imported open, so any raw value converts, even one
                            // raylib adds later; the unwrap can't fail.
                            get { \(type)(rawValue: \(type).RawValue(truncatingIfNeeded: \(raw)))! }
                            set { \(raw) = Int32(truncatingIfNeeded: newValue.rawValue) }
                        }


                    """
                } else if intNames.contains(field.name) {
                    members += """
                        /// \(doc)
                        ///
                        /// raylib stores this as a C `int`, which Swift sees as `\(raw)`. Setting a
                        /// value outside `Int32`'s range traps.
                        public var \(field.name): Int {
                            get { Int(\(raw)) }
                            set { \(raw) = Int32(newValue) }
                        }


                    """
                }
            }

            var initializer = ""
            if !structure.fields.contains(where: { $0.arrayCount != nil }) {
                var parameters: [String] = []
                var arguments: [String] = []
                for field in structure.fields {
                    if let type = typed[field.name] {
                        parameters.append("\(field.name): \(type)")
                        arguments.append("\(rawFieldName(field.name)): Int32(truncatingIfNeeded: \(field.name).rawValue)")
                    } else if intNames.contains(field.name) {
                        parameters.append("\(field.name): Int")
                        arguments.append("\(rawFieldName(field.name)): Int32(\(field.name))")
                    } else {
                        var swift = try swiftType(for: field.type, in: "\(structure.name).\(field.name)", isReturn: false)
                        // Pointer fields import as optionals, unlike pointer parameters.
                        if field.type.hasSuffix("*") { swift += "?" }
                        parameters.append("\(field.name): \(swift)")
                        arguments.append("\(field.name): \(field.name)")
                    }
                }
                let trapNote = intNames.isEmpty ? "" : " An `Int`\n    /// outside `Int32`'s range traps."
                initializer = """
                    /// Creates a value from each field, taking the typed fields as their Swift types.\(trapNote)
                    public init(\(parameters.joined(separator: ", "))) {
                        self.init(\(arguments.joined(separator: ", ")))
                    }

                """
            } else {
                members = String(members.dropLast())
            }
            body += """
            extension \(structure.name) {
            \(members)\(initializer)}


            """
        }
        var textStructs: [String] = []
        let text = textFields(in: header)
        for entry in text where !textStructs.contains(entry.structure) { textStructs.append(entry.structure) }
        for structure in textStructs {
            var members = ""
            for entry in text where entry.structure == structure {
                let field = entry.field
                let raw = rawFieldName(field.name)
                let doc = field.comment.isEmpty ? "The \(field.name) field." : (field.comment.hasSuffix(".") ? field.comment : field.comment + ".")
                members += """
                    /// \(doc)
                    ///
                    /// raylib stores this as a C `char[\(field.arrayCount ?? "")]`, which Swift sees as the tuple
                    /// `\(raw)`. This reads it up to its first zero byte, and replaces invalid UTF-8.
                    public var \(field.name): String {
                        withUnsafeBytes(of: \(raw)) { bytes in
                            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
                        }
                    }


                """
            }
            body += "extension \(structure) {\n\(members.dropLast())}\n\n\n"
        }
        return """
        // \(banner(header))

        import CRaylib

        \(body.dropLast())
        """
    }

    /// The Swift spelling of a C type, as Swift imports it. Pointer parameters are
    /// non-optional; pointer returns are optional, since raylib returns `NULL` on failure.
    static func swiftType(for cType: String, in function: String, isReturn: Bool) throws(GeneratorError) -> String {
        let scalars: [String: String] = [
            "void": "Void", "bool": "Bool", "int": "Int32", "unsigned int": "UInt32",
            "float": "Float", "double": "Double", "char": "CChar", "unsigned char": "UInt8",
            "unsigned short": "UInt16",
        ]
        if let scalar = scalars[cType] { return scalar }

        let isPointer = cType.hasSuffix(" *")
        guard isPointer, !cType.hasSuffix("**") else {
            guard cType.isIdentifier else { throw GeneratorError.unsupportedType(function: function, type: cType) }
            return cType
        }
        var base = String(cType.dropLast(2))
        let isConst = base.hasPrefix("const ")
        if isConst { base = String(base.dropFirst("const ".count)) }

        let pointer: String
        if base == "void" {
            pointer = isConst ? "UnsafeRawPointer" : "UnsafeMutableRawPointer"
        } else if let scalar = scalars[base] ?? (base.isIdentifier ? base : nil) {
            pointer = isConst ? "UnsafePointer<\(scalar)>" : "UnsafeMutablePointer<\(scalar)>"
        } else {
            throw GeneratorError.unsupportedType(function: function, type: cType)
        }
        return isReturn ? pointer + "?" : pointer
    }

    private static func swiftIdentifier(_ name: String) -> String {
        let keywords: Set<String> = ["default", "in", "inout", "func", "var", "let", "repeat", "where", "case", "protocol", "self", "Type"]
        return keywords.contains(name) ? "`\(name)`" : name
    }

    private static func banner(_ header: RaylibHeader) -> String {
        "Generated by raylib-swift-gen from raylib \(header.version)'s raylib.h. Don't edit; run scripts/update-raylib.sh."
    }
}
