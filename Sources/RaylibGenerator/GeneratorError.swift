/// A reason the generator stopped. Each one means raylib's header changed in a way the
/// generator's tables or parser need updating for.
public enum GeneratorError: Error, Equatable, CustomStringConvertible {
    /// A line had a recognized shape but couldn't be read.
    case malformed(line: Int, String)
    /// A `typedef enum {` block had no closing `} Name;`.
    case unterminatedEnum
    /// A `typedef struct Name {` block had no closing `} Name;`.
    case unterminatedStruct
    /// The header has no `RAYLIB_VERSION`.
    case missingVersion
    /// Two constants of one enum would get the same Swift name.
    case duplicateName(String, String, String)
    /// A table names an enum that the header doesn't declare.
    case unknownEnum(String)
    /// The typed-overload table names a function or parameter the header doesn't declare.
    case unknownParameter(function: String, parameter: String)
    /// The typed-field table names a struct or field the header doesn't declare.
    case unknownField(structure: String, field: String)
    /// A typed-field table entry's field is no longer a plain `int`.
    case untypedField(structure: String, field: String, type: String)
    /// A table entry's parameter or result (`name`) is now `type`, not the `expected` C type.
    case wrongType(function: String, name: String, type: String, expected: String)
    /// ``Output/handWritten`` names a function the header doesn't declare.
    case unknownFunction(String)
    /// ``Output/handWritten`` names a function another table would generate an overload for.
    case handWrittenAndGenerated(String)
    /// ``Output/IsolationTables`` names a section heading the header no longer has.
    case unknownSection(String)
    /// ``Output/IsolationTables`` names a function the header doesn't declare.
    case unknownIsolatedFunction(String)
    /// ``Output/IsolationTables/mainActorFunctions`` names a function outside the free
    /// sections, which is on the main actor already.
    case mainActorOutsideFreeSection(String)
    /// A C type the generator has no Swift spelling for.
    case unsupportedType(function: String, type: String)
    /// A file couldn't be read or written.
    case io(path: String, reason: String)

    public var description: String {
        switch self {
        case .malformed(let line, let text):
            "raylib.h:\(line): couldn't read: \(text)"
        case .unterminatedEnum:
            "raylib.h: a typedef enum block never closes"
        case .unterminatedStruct:
            "raylib.h: a typedef struct block never closes"
        case .missingVersion:
            "raylib.h: no RAYLIB_VERSION define"
        case .duplicateName(let name, let first, let second):
            "\(first) and \(second) would both be named '\(name)'"
        case .unknownEnum(let name):
            "raylib.h no longer declares enum \(name); update the generator's tables"
        case .unknownParameter(let function, let parameter):
            "raylib.h has no parameter '\(parameter)' on \(function); update Output's tables"
        case .unknownField(let structure, let field):
            "raylib.h has no field '\(field)' on struct \(structure); update Output.typedFields"
        case .untypedField(let structure, let field, let type):
            "\(structure).\(field) is now '\(type)', not int; update Output.typedFields"
        case .wrongType(let function, let name, let type, let expected):
            "\(function)'s \(name) is now '\(type)', not \(expected); update Output's tables"
        case .unknownFunction(let name):
            "raylib.h no longer declares \(name); update Output.handWritten and its Swift version"
        case .handWrittenAndGenerated(let name):
            "\(name) is in Output.handWritten and another of Output's tables; pick one"
        case .unknownSection(let section):
            "raylib.h has no section '\(section)'; update Output.IsolationTables.freeSections"
        case .unknownIsolatedFunction(let name):
            "raylib.h no longer declares \(name); update Output.IsolationTables"
        case .mainActorOutsideFreeSection(let name):
            "\(name) isn't in a free section, so it's on the main actor already; remove it from Output.IsolationTables.mainActorFunctions"
        case .unsupportedType(let function, let type):
            "\(function): no Swift spelling for C type '\(type)'"
        case .io(let path, let reason):
            "\(path): \(reason)"
        }
    }
}
