# ProxyCredentials

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The browser's answer when a proxy asks for a user name and password (issue 712, part of 542): look in the saved passwords, else ask the user, and save what the user chose to save once the proxy has taken it.
It does not show anything: the sign-in is a closure the app hands in, which `BrowserUI` answers.
It does not speak HTTP either; Fetch asks it on a 407 and retries.

## Contract

Exposed:

- `PromptingProxyCredentialProvider(store:prompt:)`, an actor conforming to Fetch's `ProxyCredentialProvider`, given to `SwiftEngine(cookieStore:hstsStore:httpCache:proxyCredentials:)`.
- `ProxySignInRequest` (the proxy, its realm, and the user name it just refused) and `ProxySignIn` (a credential, and whether to save it): what the prompt closure takes and gives.
- `ProxyPasswordStore`, with `KeychainProxyPasswords` (the Keychain) and `InMemoryProxyPasswords`.

Consumed: `ProxyServer`, `ProxyCredential`, `AuthenticationChallenge`, `ProxyCredentialProvider` from Fetch.

## Conformance

None: there is no upstream suite for a browser's credential prompts.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
