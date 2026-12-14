# The incremental decoder is a non-`Sendable` class; decoded images are `Sendable` values

`IncrementalImageDecoder` holds a `CGImageSource`, which ImageIO does not document as safe to use from two threads, and it changes as bytes arrive, so it is a class that is not `Sendable`: the compiler keeps it on whichever thread or actor owns it.
Rejected: an actor (every status check becomes `await`, for an object the loader drives from one place anyway); `@unchecked Sendable` (a promise ImageIO does not make).
What it produces, `DecodedImage`, is a `Sendable` struct, because CoreGraphics declares `CGImage` `Sendable` (it is immutable): no `@unchecked` anywhere in the package.
`currentImage()` decodes afresh from the bytes so far on each call; ImageIO fills rows it has not received.
`status` reports `readingHeader` until ImageIO knows the size, which for a progressive JPEG is once its first scan has begun.
