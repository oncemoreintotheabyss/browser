# Decoded images are 8-bit premultiplied RGBA in sRGB, converted when decoded

Every frame is drawn into a new sRGB bitmap context (`premultipliedLast`, 8 bits per channel), which is Raster's own `Bitmap` layout.
CoreGraphics converts from the embedded profile, so a Display P3 image is matched to sRGB and colors outside sRGB are clipped.
That agrees with `DisplayList`, whose colors are sRGB only today, and with CSS Color 4, which treats untagged images as sRGB.
Decoding happens now, not lazily inside a later draw, so the cost is paid off the drawing path and the memory is known (`byteCount`) for a cache budget.
Rejected: keeping the source color space, or decoding to Display P3 or extended sRGB.
Raster's surface is sRGB, so wide-gamut pixels would be clipped there anyway; when `DisplayList` gains `displayP3`, decode to the surface's space instead.
Rejected: handing ImageIO's `CGImage` to Raster unconverted (it decodes lazily, on whichever thread draws first, in whatever layout the codec chose).
