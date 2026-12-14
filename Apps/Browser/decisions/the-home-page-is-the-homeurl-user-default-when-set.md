# The home page is the `HomeURL` user default when set, else `https://example.com/`

(Superseded: the home page is a setting, and `-HomeURL` overrides it, see above.)
There is no settings UI (plan milestone A-7); the default exists so the app can be launched at a chosen page (`open Browser.app --args -HomeURL <url>`), which is how a change is checked in the running app without typing into it.
Rejected: a custom launch argument parser; the arguments domain of `UserDefaults` already does this.
