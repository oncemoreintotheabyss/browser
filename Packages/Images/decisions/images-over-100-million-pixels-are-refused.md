# Images over 100 million pixels are refused

`ImageDecoder.maximumPixelCount`: a small file can claim a size whose decoded form would exhaust memory. 100 million pixels is 400 MB decoded, more than any ordinary page image.
Checked from the header, before decoding.
Rejected: Raster's 16384 pixels per side, which would refuse a long, narrow image that is perfectly reasonable.
