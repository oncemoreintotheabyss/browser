# Switching a tab's engine (`BrowserTabViewModel.switchEngine(to:)`) replaces the tab's page with a new one from the other engine and loads the address the tab was showing

History does not carry over: it belongs to the engine's page, and the contract has no way to move it.
The tab keeps its identity and its place in the tab bar.
