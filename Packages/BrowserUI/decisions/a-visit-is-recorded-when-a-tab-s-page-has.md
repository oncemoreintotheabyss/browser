# A visit is recorded when a tab's page has finished loading an `http` or `https` address without failing and that address differs from the one this tab recorded last (`VisitRecorder`)

So a reload, or switching the tab's engine, is not a new visit; going back to the previous page is.
Failed and stopped loads are not visits.
A title that arrives after the visit updates the page's title in history.
A restored tab starts with its address as already recorded, so a relaunch does not add a visit per restored tab.
Rejected: watching for the `isLoading` true-to-false edge (`Observations` may coalesce a fast load into one change) and hooking `load(_:)` (misses links followed inside the page).
