# The cache is a class behind a `Mutex`, with a linear search for the least recently used

`ImageCache` is shared by whoever decodes (the loader's side) and whoever draws (Raster's caller), possibly on different threads, so it is a `final class` that is `Sendable` because its only mutable state sits in a `Synchronization.Mutex`.
Rejected: an actor, which would make the rasterizer's caller `await` to build `RasterResources` for every frame; a `DispatchQueue` (more ceremony, same effect).
The budget counts decoded bytes (`DecodedImage.byteCount`), which is what memory pressure is about; encoded bytes are not kept.
An image larger than the whole budget is refused rather than emptying the cache for nothing.
Eviction finds the oldest use by scanning every entry: a page has hundreds of images, not millions.
Replace it with a linked list when a profile says so.
The cache holds one image per identifier: for an animation, the caller stores the frame now showing.
