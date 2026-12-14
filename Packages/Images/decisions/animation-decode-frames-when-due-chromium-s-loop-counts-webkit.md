# Animation: decode frames when due; Chromium's loop counts; WebKit's and Firefox's minimum delay

`AnimationDecoder` keeps the `CGImageSource` and decodes a frame when asked, so a long animation (WPT's AVIF has 1801 frames) never holds them all.
`AnimationTimeline` is plain data: a compositor asks `frameIndex(at:)` for the time since the animation began.
Rejected: `CGAnimateImageDataWithBlock` (`CGImageAnimation.h`), which owns the clock and calls back on a queue of its choosing, the opposite of a compositor that drives frames.

Delays come from ImageIO's per-format dictionaries (`{GIF}`, `{PNG}`, `{WebP}`, `{AVIS}`, `{HEICS}`; keys in `CGImageProperties.h`): the frame's own `UnclampedDelayTime` if it has one, else its `DelayTime`, else the container's `FrameInfo` entry (AVIF and HEIC sequences only have that).
ImageIO's `DelayTime` is clamped to 100 ms (50 ms for APNG), which browsers do not do.
The HTML standard sets no minimum delay.
The rule used is WebKit's, which says it follows Firefox: a delay under 11 ms (that is, 10 ms or less, GIF's 0 and 1 centiseconds) becomes 100 ms (`ImageDecoderCG::frameDurationAtIndex`, `Source/WebCore/platform/graphics/cg/ImageDecoderCG.cpp`, WebKit commit `cdccd9bd2d3f`).
Chromium's equivalent was not found in its current image decoders and is not claimed here.

ImageIO reports each format's loop count raw.
GIF's NETSCAPE count is repeats after the first play, so `n` is `n + 1` plays; APNG's `num_plays`, WebP's loop count, and the AVIF and HEIC sequences' count plays. 0 is forever, and a GIF without the extension plays once.
Source for the difference: Chromium's `webp_image_decoder.cc` ("Repetition count is treated as n + 1 cycles for GIF.
WebP defines loop count as the number of cycles, with 0 meaning infinite", commit `60e35bb563cc`).
WebKit treats every format's count as GIF's.
The AVIF and HEIC reading is an assumption with no fixture that has a finite count.
Only formats with an animation dictionary animate: an ICO's entries are not frames.
Frames come back at canvas size; whether ImageIO composites partial frames correctly is untested, since no fixture has partial frames.
