// Image and Wave hold their pixels and samples behind a raw pointer, so Swift doesn't treat
// them as Sendable. Without that, an image decoded on another thread couldn't reach the main
// actor to become a texture, which is what LoadImage and LoadWave are free of the main
// actor for.

/// An image owns its pixel memory, and nothing in raylib keeps a reference to it, so it can
/// move to another thread. Copies share that memory, so don't change or unload an image on
/// one thread while another still uses it.
extension Image: @unchecked @retroactive Sendable {}

/// A wave owns its sample memory, and nothing in raylib keeps a reference to it, so it can
/// move to another thread. Copies share that memory, so don't change or unload a wave on
/// one thread while another still uses it.
extension Wave: @unchecked @retroactive Sendable {}
