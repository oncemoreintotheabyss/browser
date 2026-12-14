# macOS's own window tabbing is still there (View > Show Tab Bar, Window > Merge All Windows, and its own disabled Show Next Tab items)

Turning it off is `NSWindow.allowsAutomaticWindowTabbing`, which is AppKit, so it stays.
To keep the two apart, this package's commands are named Select Next Tab and Select Previous Tab.
