# External scripts are fetched before the parse that runs them

The parser is not incremental and its script handler is synchronous (see `DocumentParser`'s Decisions), so a page is parsed once without scripts, `ExternalScripts` lists what that parse found, the caller fetches it all, and a second parse runs the scripts from memory at the same pauses.
Scripts see the document as far as it was parsed, as they should.
Differences from a browser: a script that another script inserts is not fetched (none can be inserted yet), and a `<base>` after a script affects how the caller resolves it.
A caller that can wait for a fetch inside the handler sets `PageScriptRunner.externalScripts` just before the `runScript` that needs it instead, so a script's request can depend on what ran before it: WPTTestharness does, for pages that test how scripts load.
An app cannot block its main thread on the network, so reading them all first stays the default.
Rejected: running every script after parsing, which shows scripts nodes that come after them.
