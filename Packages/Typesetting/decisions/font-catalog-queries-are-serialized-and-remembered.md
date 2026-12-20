# Font catalog queries are serialized and remembered

Every CoreText call in this package that waits on the system's font daemon goes through one process-wide lock, `FontDaemon`: `CTFontDescriptorCreateMatchingFontDescriptors` in `SystemFontCatalog` and `CTFontCreateWithName` in `CoreTextFontFactory`.
Found the hard way: with several of those in flight at once from one process (Swift Testing runs tests in parallel), the replies sometimes stop coming and every caller hangs forever while the daemon sits idle.
Seen on macOS 27.2 and 27.3.
Locking only the catalog's query was not enough (#617): samples of SwiftEngine's hung tests showed one catalog query and two `CTFontCreateWithName` calls waiting on the daemon at once, the rest of the threads waiting on the catalog's lock.
With every such call behind the one lock, SwiftEngine's tests ran 150 times without a hang, against 3 hangs in 21 runs before.
A standalone program making the same calls from a dozen threads did not hang in 350 runs, so the trigger is more than concurrency alone, but serializing the calls removes it.
Rejected: serializing the tests that touch fonts, since the app styles and draws pages concurrently too.
`FontDaemon` is public because the lock only works if it is the only one: Raster makes fonts by name too, and a lock of its own would still let its call and one of ours be in flight together.
`SystemFontCatalog` also keeps each family's faces for the life of the process.
Known limit: a font installed while the process runs is not seen.
Add invalidation on `kCTFontManagerRegisteredFontsChangedNotification` when the browser can install fonts.
