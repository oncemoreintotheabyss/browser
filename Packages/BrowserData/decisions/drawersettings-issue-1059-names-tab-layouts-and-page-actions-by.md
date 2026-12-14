# `DrawerSettings` (issue 1059) names tab layouts and page actions by `BrowserUI`'s string identifiers rather than by enums here: what the layouts and actions are belongs to the interface, which can add one without a change in this package

It keeps the hidden ones, not the enabled ones, so a layout or action added later is shown until turned off.
Rejected: moving the interface's enums here, as was done for `SearchProvider` (a provider is data a store must understand; a layout is not).
