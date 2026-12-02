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
        /// Whether the overload changes the result type.
        var changesResult: Bool
        /// The result's Swift type, from ``typedResults``, or `UInt32` for one of
        /// ``bitPatternResults``; `nil` for `Int`.
        var typedResult: String?
        /// Whether any parameter's type differs from C's; otherwise only the result does.
        var changesParameters: Bool
    }

    /// The overload plan for every function that gets one, in header order. Checks the
    /// tables against the header; an entry the header doesn't match stops the generator.
    static func overloadPlans(
        for header: RaylibHeader,
        typedParameters: [(function: String, parameter: String, type: String)] = typedParameters,
        countParameters: [(function: String, parameter: String)] = countParameters,
        countResults: [String] = countResults,
        typedResults: [(function: String, type: String)] = typedResults,
        nullableParameters: [(function: String, parameter: String)] = nullableParameters,
        bitPatternResults: [String] = bitPatternResults
    ) throws(GeneratorError) -> [OverloadPlan] {
        let enumNames = Set(header.enums.map(\.name))
        var typedByFunction: [String: [String: String]] = [:]
        for entry in typedParameters {
            guard enumNames.contains(entry.type) else { throw GeneratorError.unknownEnum(entry.type) }
            typedByFunction[entry.function, default: [:]][entry.parameter] = entry.type
        }
        var typedResultByFunction: [String: String] = [:]
        for entry in typedResults {
            guard entry.type == "Unicode.Scalar" || enumNames.contains(entry.type) else {
                throw GeneratorError.unknownEnum(entry.type)
            }
            typedResultByFunction[entry.function] = entry.type
        }
        var countsByFunction: [String: Set<String>] = [:]
        for entry in countParameters {
            countsByFunction[entry.function, default: []].insert(entry.parameter)
        }
        var nullableByFunction: [String: Set<String>] = [:]
        for entry in nullableParameters {
            nullableByFunction[entry.function, default: []].insert(entry.parameter)
        }

        var plans: [OverloadPlan] = []
        var seen: Set<String> = []
        for function in header.functions {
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
            let isCountResult = countResults.contains(function.name)
            if isCountResult, function.returnType != "unsigned int" {
                throw GeneratorError.wrongType(function: function.name, name: "result", type: function.returnType, expected: "unsigned int")
            }
            let isBitPattern = bitPatternResults.contains(function.name)
            let typedResult = isBitPattern ? "UInt32" : typedResultByFunction[function.name]
            if typedResult != nil, function.returnType != "int" {
                throw GeneratorError.wrongType(function: function.name, name: "result", type: function.returnType, expected: "int")
            }
            let isInTable = !typed.isEmpty || !counts.isEmpty || !nullable.isEmpty || isCountResult || typedResult != nil
            if isInTable { seen.insert(function.name) }

            let changesParameters = !typed.isEmpty || !counts.isEmpty || !nullable.isEmpty
                || function.parameters.contains { $0.type == "int" }
            let changesResult = function.returnType == "int" || isCountResult
            guard !function.isVariadic, changesParameters || changesResult else { continue }
            let plan = OverloadPlan(
                function: function, typed: typed, counts: counts, nullable: nullable,
                changesResult: changesResult, typedResult: typedResult, changesParameters: changesParameters)
            // A function named in a table must get its overload; any other is skipped if
            // the generator can't spell one of its types, and keeps only its C form.
            if !isInTable, (try? overload(plan)) == nil { continue }
            plans.append(plan)
        }
        for entry in typedParameters where !seen.contains(entry.function) {
            throw GeneratorError.unknownParameter(function: entry.function, parameter: entry.parameter)
        }
        for entry in countParameters + nullableParameters where !seen.contains(entry.function) {
            throw GeneratorError.unknownParameter(function: entry.function, parameter: entry.parameter)
        }
        for name in countResults + typedResults.map(\.function) + bitPatternResults where !seen.contains(name) {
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

    /// `CRaylib.apinotes`: imports each enum as a Swift enum or option set with camel-case
    /// case names. Enums are open (`NSEnum`), so a value raylib adds later can't trap a switch.
    /// The fields in ``typedFields`` are renamed to make room for their typed properties, and
    /// every function with an overload to make room for it. `renamedFunctions` defaults to
    /// the functions ``overloadPlans(for:typedParameters:countParameters:countResults:typedResults:nullableParameters:bitPatternResults:)``
    /// returns.
    public static func apiNotes(
        for header: RaylibHeader, typedFields: [TypedField] = typedFields, renamedFunctions: [CFunction]? = nil
    ) throws(GeneratorError) -> String {
        var renamed = renamedFunctions ?? []
        if renamedFunctions == nil {
            renamed = try overloadPlans(for: header).map(\.function)
        }
        var functions = ""
        for function in renamed {
            let labels = function.parameters.map { _ in "_:" }.joined()
            functions += "- Name: \(function.name)\n  SwiftName: '\(rawFunctionName(function.name))(\(labels))'\n"
        }
        for name in optionSets.sorted() where !header.enums.contains(where: { $0.name == name }) {
            throw GeneratorError.unknownEnum(name)
        }
        var tags = ""
        for structure in try typedFieldStructs(in: header, typedFields) {
            tags += "- Name: \(structure.name)\n  Fields:\n"
            for entry in typedFields where entry.structure == structure.name {
                tags += "  - Name: \(entry.field)\n    SwiftName: \(rawFieldName(entry.field))\n"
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
        var body = ""
        for plan in try overloadPlans(for: header) {
            body += try overload(plan)
        }
        return """
        // \(banner(header))

        import CRaylib

        \(body)
        """
    }

    static func overload(_ plan: OverloadPlan) throws(GeneratorError) -> String {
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
        switch plan.typedResult {
        case nil:
            returnType = plan.changesResult ? "Int" : cResult
            body = plan.changesResult ? "Int(\(call))" : call
        case "UInt32":
            returnType = "UInt32"
            body = "UInt32(bitPattern: \(call))"
        case let type? where optionSets.contains(type):
            returnType = type
            body = "\(type)(rawValue: \(type).RawValue(truncatingIfNeeded: \(call)))"
        case "Unicode.Scalar":
            returnType = "Unicode.Scalar?"
            body = "let raw = \(call)\n    return raw == 0 ? nil : Unicode.Scalar(UInt32(truncatingIfNeeded: raw))"
        case let type?:
            returnType = type + "?"
            body = "let raw = \(call)\n    return raw == 0 ? nil : \(type)(rawValue: \(type).RawValue(truncatingIfNeeded: raw))"
        }
        let arrow = returnType == "Void" ? "" : " -> \(returnType)"
        let comment = function.comment.isEmpty ? function.name : function.comment
        let doc = comment.hasSuffix(".") ? comment : comment + "."

        let clampTypes = (clamped.isEmpty ? ["Int32"] : clamped).map { "`\($0)`" }.joined(separator: " or ")
        var note = plan.changesParameters
            ? "Calls the C function, `\(cName)`, with `Int` arguments clamped to \(clampTypes) and typed arguments' raw values."
            : "The C function is `\(cName)`, which returns `\(cResult)`."
        if returnType == "UInt32", plan.typedResult == "UInt32" {
            note += " Returns the same bits as `UInt32`."
        } else if returnType.hasSuffix("?"), plan.typedResult != nil {
            note += " Returns `nil` where it returns 0."
        }
        return """
        /// \(doc)
        ///
        /// \(note)
        @inlinable
        public func \(function.name)(\(parameters.joined(separator: ", ")))\(arrow) {
            \(body)
        }


        """
    }

    /// `Fields.swift`: for each struct in ``typedFields``, a property of the Swift type under
    /// each typed field's own name, and a memberwise initializer that takes those types.
    public static func fields(for header: RaylibHeader, typedFields: [TypedField] = typedFields) throws(GeneratorError) -> String {
        var body = ""
        for structure in try typedFieldStructs(in: header, typedFields) {
            let typed = Dictionary(uniqueKeysWithValues: typedFields
                .filter { $0.structure == structure.name }
                .map { ($0.field, $0.type) })
            var members = ""
            for field in structure.fields {
                guard let type = typed[field.name] else { continue }
                let raw = rawFieldName(field.name)
                let doc = field.comment.isEmpty ? "The \(field.name) field." : (field.comment.hasSuffix(".") ? field.comment : field.comment + ".")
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
            }
            var parameters: [String] = []
            var arguments: [String] = []
            for field in structure.fields {
                guard field.arrayCount == nil else {
                    throw GeneratorError.unsupportedType(function: "\(structure.name).\(field.name)", type: field.type + "[]")
                }
                if let type = typed[field.name] {
                    parameters.append("\(field.name): \(type)")
                    arguments.append("\(rawFieldName(field.name)): Int32(truncatingIfNeeded: \(field.name).rawValue)")
                } else {
                    var swift = try swiftType(for: field.type, in: "\(structure.name).\(field.name)", isReturn: false)
                    // Pointer fields import as optionals, unlike pointer parameters.
                    if field.type.hasSuffix("*") { swift += "?" }
                    parameters.append("\(field.name): \(swift)")
                    arguments.append("\(field.name): \(field.name)")
                }
            }
            body += """
            extension \(structure.name) {
            \(members)    /// Creates a value from each field, taking the typed fields as their Swift types.
                public init(\(parameters.joined(separator: ", "))) {
                    self.init(\(arguments.joined(separator: ", ")))
                }
            }


            """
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
