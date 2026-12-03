// A material's maps are a C array of MaterialMap indexed by a MaterialMapIndex. In Swift
// that indexing takes a raw value; this subscript takes the enum.

extension UnsafeMutablePointer where Pointee == MaterialMap {
    /// One of a material's maps, like `material.maps[index]` in C.
    ///
    /// ```swift
    /// model.materials[0].maps[.albedo].texture = texture
    /// ```
    ///
    /// It reads and writes the map in place, as the C array does. raylib gives every
    /// material 12 maps (`MAX_MATERIAL_MAPS`, which Swift can't see), and every named
    /// `MaterialMapIndex` is below that. As with the C array, nothing is checked.
    public subscript(_ index: MaterialMapIndex) -> MaterialMap {
        unsafeAddress { UnsafePointer(self + Int(index.rawValue)) }
        nonmutating unsafeMutableAddress { self + Int(index.rawValue) }
    }
}

// raylib.h defines these as macros naming another constant, which Swift doesn't import.
extension MaterialMapIndex {
    /// raylib's `MATERIAL_MAP_DIFFUSE`: another name for `.albedo`.
    public static var diffuse: MaterialMapIndex { .albedo }
    /// raylib's `MATERIAL_MAP_SPECULAR`: another name for `.metalness`.
    public static var specular: MaterialMapIndex { .metalness }
}
