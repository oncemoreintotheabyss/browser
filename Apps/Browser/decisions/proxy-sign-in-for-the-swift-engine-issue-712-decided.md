# Proxy sign-in for the Swift engine (issue 712, decided with the owner on 542): the app makes one `SignInPrompts`, gives it to `BrowserModel`, and gives the Swift engine a `ProxyCredentials.PromptingProxyCredentialProvider` over `KeychainProxyPasswords` whose prompt asks it (`ProxySignInProvider`, which converts between the two packages' types)

A proxy that answers 407 is answered from the Keychain first, else the sheet asks in the window in front, and a password the user chose to save is saved once the proxy takes it.
WebKit keeps answering proxies its own way.
The project lists `ProxyCredentials` as a direct package dependency.
