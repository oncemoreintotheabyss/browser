# The slips in "signature for MP3 without ID3" are read as their intent

Step 7 compares the frame size with `s - length`, never positive, so nothing would ever match; it is read as `length - s`.
"Match an mp3 header" says the sync bytes fail only when both are wrong; it is read as both required.
Its length check is taken from the header's offset, not from 0.
"Parse an mp3 frame" picks "mp2.5-rates" when `version & 1` is set, which is MPEG-1, and "compute an mp3 frame size" gives the scale 72 to version 1, which is reserved; an MPEG-1 frame, the common MP3, gets the wrong size and is never matched (web-platform-tests' `media/mp3-raw.mp3`, made by ffmpeg, is not).
MPEG-1 is read with "mp3-rates" and a scale of 144, MPEG-2 and 2.5 with "mp2.5-rates" and 72 (issue 1023).
Rejected: the tables as written, which an earlier version used because they are well defined.
WebM's "parse a vint" counts from `index` 0, read as the vint's first byte, and "matching a padded sequence" is read as zero bytes then "webm".
