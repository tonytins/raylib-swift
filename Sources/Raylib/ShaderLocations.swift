// A shader's standard locations live in `locs`, a C array of `int` indexed by a
// ShaderLocationIndex. In Swift that indexing takes a raw value and an Int32 on each side;
// this subscript takes the enum and an Int.

extension Shader {
    /// The location of one of the shader's standard values, like `shader.locs[index]` in C.
    ///
    /// ```swift
    /// shader[.vectorView] = GetShaderLocation(shader, "viewPos")
    /// ```
    ///
    /// The locations are shared with every copy of the shader, as in C, so setting one
    /// through a `let` works. A location raylib hasn't found is -1.
    ///
    /// - Precondition: The shader has a location array (an unloaded `Shader()` doesn't),
    ///   and the index is below `RL_MAX_SHADER_LOCATIONS`, which holds for every named
    ///   `ShaderLocationIndex`.
    public subscript(_ index: ShaderLocationIndex) -> Int {
        get { Int(location(index).pointee) }
        nonmutating set { location(index).pointee = Int32(clamping: newValue) }
    }

    private func location(_ index: ShaderLocationIndex) -> UnsafeMutablePointer<Int32> {
        guard let locs else {
            preconditionFailure("Shader \(id) has no location array; load it with LoadShader first")
        }
        let offset = Int(index.rawValue)
        precondition(offset < Int(RL_MAX_SHADER_LOCATIONS), "Shader location \(offset) is past RL_MAX_SHADER_LOCATIONS")
        return locs + offset
    }
}

// raylib.h defines these as macros naming another constant, which Swift doesn't import.
extension ShaderLocationIndex {
    /// raylib's `SHADER_LOC_MAP_DIFFUSE`: another name for `.mapAlbedo`.
    public static var mapDiffuse: ShaderLocationIndex { .mapAlbedo }
    /// raylib's `SHADER_LOC_MAP_SPECULAR`: another name for `.mapMetalness`.
    public static var mapSpecular: ShaderLocationIndex { .mapMetalness }
}
