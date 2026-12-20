# Font daemon calls go through Typesetting's lock

`CTFontCreateWithName` waits on the system's font daemon, and with several such calls in flight from one process the replies sometimes never come (#617): Raster's tests, drawing many fonts on many threads, hung 11 times in 25, every thread waiting in `XTCopyFontWithName`.
So `FontResolver` makes the call inside Typesetting's `FontDaemon.ask`, and the tests ran 75 times without a hang.
The lock works only if it is the only one in the process, since Typesetting makes the same calls while text is shaped, so Raster depends on Typesetting for it.
Rejected: a lock of Raster's own, which would still let one call from each package be in flight together, and is a second implementation of the same thing.
Rejected: a protocol the caller conforms with Typesetting's lock, which breaks every caller and leaves Raster's own tests needing a lock of their own.
Rejected: drawing with Typesetting's `CoreTextFontFactory`, which would put `CTFont` in Typesetting's contract.
