# `decode(_:)` stops calling the library once the input is used up and the frame has ended

, even when the last chunk of output was full: another call with no input would begin reading a next frame's header, and `finish()` would then call the data truncated (zstd's `rle-first-block.zst` golden file, whose 1 MiB output ends on a chunk boundary).
