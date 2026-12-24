# A visit is recorded when a tab's page has finished loading an `http`, `https`, or `file` address without failing and that address differs from the one this tab recorded last (`VisitRecorder`)

So a reload, or switching the tab's engine, is not a new visit; going back to the previous page is.
Failed and stopped loads are not visits.
A title that arrives after the visit updates the page's title in history.
A restored tab starts with its address as already recorded, so a relaunch does not add a visit per restored tab.
A local file is a place a person visits like any other (issue 1063); `about:`, `blob:`, and `data:` addresses are not, being empty, gone with the page that made them, or a whole page in the address.
Known limit: the app is sandboxed, so a file picked or dropped outside Downloads may not open from history after a relaunch, when its access has ended (issue 759).
Rejected: watching for the `isLoading` true-to-false edge (`Observations` may coalesce a fast load into one change) and hooking `load(_:)` (misses links followed inside the page).
