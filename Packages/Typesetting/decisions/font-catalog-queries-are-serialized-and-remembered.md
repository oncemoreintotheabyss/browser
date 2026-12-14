# Font catalog queries are serialized and remembered

`SystemFontCatalog` holds one process-wide lock around `CTFontDescriptorCreateMatchingFontDescriptors` and keeps each family's faces for the life of the process.
Found the hard way: that call waits on a reply from the system's font daemon, and with several in flight at once from one process (Swift Testing runs tests in parallel) the replies stop coming and every caller hangs forever.
Seen on macOS 27.2.
Known limit: a font installed while the process runs is not seen.
Add invalidation on `kCTFontManagerRegisteredFontsChangedNotification` when the browser can install fonts.
