# A page's script checks are a protocol of this package that the caller backs with CSPList

`ScriptPolicyChecking` lives here: the run, not the engine, prepares the page's `script` elements, so nothing else asks it.
Its caller backs it with WebSecurity's `CSPList` over the page's policies, as it backs `TrustedTypesEnforcement` and `WebSocketConnecting`.
Rejected: depending on WebSecurity, because WebSecurity's tests depend on this package.
Rejected: a protocol in ScriptEngineInterface, because the engine never asks it.
Rejected: a hook for external scripts in PageScripts' runner, because the run's `DocumentScripts` already sees each parser script first and can leave a blocked one out.
The parser's requests name no client: the host holds an empty tree while the document is parsed, so it cannot say which document it is.
A blocked parser script fires no `error`: the run has no way to fire one at an element it did not hand the engine (#3678).
