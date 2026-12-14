# Session save: `BrowserModel.savedSession` is every open window's `savedWindow` plus the saved windows not restored yet (so a restore under way cannot lose them)

It is observed with `Observations`, and saved once it has not changed for `sessionSaveDelay` (one second by default), each change restarting the wait.
A window that closes (last tab closed, or `onDisappear`) leaves the session.
Known gap: a change made less than the delay before quitting is not saved, because there is no SwiftUI-only hook that runs reliably at quit.
