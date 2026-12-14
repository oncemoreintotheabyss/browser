# Downloads (issue 366): a page reports each download it starts by calling `downloadStarted`, a closure the app sets, with a `Download` object whose progress and state are observable and which it can cancel and retry

A closure, not observable state, because a download is an event the app must not miss even when two start between observations, and the download outlives the page (a closed tab's download goes on).
The app sets `downloadsFolder`; the engine names the file with `DownloadFilename`, which both engines share so they name files alike and never leave the folder (path separators and leading dots are dropped), and saves under a name not yet taken ("report 2.pdf").
Rejected: a list of downloads on `Page` (it would have to be emptied, and closing the tab would lose it), a download manager in the contract (keeping and listing downloads is the app's job), and resuming a download where it stopped (`retry()` starts over; neither engine can resume yet).
