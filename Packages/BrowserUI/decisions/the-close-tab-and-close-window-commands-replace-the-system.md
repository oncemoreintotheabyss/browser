# The Close Tab and Close Window commands replace the system's Close only while a browser window has the focus (`if window != nil` in `BrowserCommands`)

Seen in the running app: with them always in place, Command-W did nothing in the Settings window, because the replacement was disabled there and the system's Close was gone.
