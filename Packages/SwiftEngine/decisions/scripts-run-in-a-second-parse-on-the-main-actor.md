# Scripts run in a second parse, on the main actor

The first parse (in `DocumentLoader`, off the main actor) settles the encoding and finds the external scripts; the second runs them at their `</script>`, from memory (see `PageScripts`' Decisions).
It is on the main actor because realms are: the DOM bindings (#420) will give scripts the tree while it is parsed.
A page without `script` or `noscript` is not parsed twice.
Script responses carry no status in `TransportResponse`, so an error page's body is run as a script and fails with a syntax error, which is only logged.
The script engine is fixed to JavaScriptCore here; choosing it per tab is the app's later.
