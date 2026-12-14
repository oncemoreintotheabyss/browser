# The address bar's text input settings are in `addressInputTraits()`, the package's one `#if os(iOS)`: `textInputAutocapitalization` does not exist on macOS

The URL keyboard is not asked for, because `keyboardType` takes a UIKit type and the address bar also takes search terms.
