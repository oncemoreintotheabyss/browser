# ProxyCredentials

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The browser's answer when a proxy asks for a user name and password (issue 712, part of 542): look in the saved passwords, else ask the user, and save what the user chose to save once the proxy has taken it. It does not show anything: the sign-in is a closure the app hands in, which `BrowserUI` answers. It does not speak HTTP either; Fetch asks it on a 407 and retries.

## Contract

Exposed:

- `PromptingProxyCredentialProvider(store:prompt:)`, an actor conforming to Fetch's `ProxyCredentialProvider`, given to `SwiftEngine(cookieStore:hstsStore:httpCache:proxyCredentials:)`.
- `ProxySignInRequest` (the proxy, its realm, and the user name it just refused) and `ProxySignIn` (a credential, and whether to save it): what the prompt closure takes and gives.
- `ProxyPasswordStore`, with `KeychainProxyPasswords` (the Keychain) and `InMemoryProxyPasswords`.

Consumed: `ProxyServer`, `ProxyCredential`, `AuthenticationChallenge`, `ProxyCredentialProvider` from Fetch.

## Conformance

None: there is no upstream suite for a browser's credential prompts.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The Keychain item is an internet password for an HTTP proxy with Basic authentication** (`kSecAttrProtocolHTTPProxy`, `kSecAttrAuthenticationTypeHTTPBasic`), by host, port, and realm as its security domain, labelled "host (proxy)", in the default keychain (the login keychain on macOS, without `kSecUseDataProtectionKeychain`, which needs an application identifier a locally signed build does not have). Saving replaces the item. The realm is that of the challenge Fetch answers (`AuthenticationChallenge.strongest(in:)`: Digest, then Basic; #725), and the item stays marked Basic whatever the scheme: a password is the same for both, and one item per proxy and realm means a proxy that moves from Basic to Digest keeps its saved password. Rejected: `kSecAttrAuthenticationTypeHTTPDigest` items, which would be a second item for the same password. Keychain calls are not tested here: a test runner's keychain may be locked or prompt, so the store is checked against a real proxy in the app, and the provider's logic is tested with `InMemoryProxyPasswords`.
- **A saved password is tried first, and once refused the user is asked**, with the refused user name filled in. Rejected: asking every time (the point of saving), and deleting a refused password before the user answers (cancelling the sign-in would lose it).
- **A password is saved only when the user chose to and the proxy then let a request through with it** (Fetch's `accept`). Rejected: saving when the user presses Sign In, which keeps typos.
- **Requests that meet the same proxy at once share one sign-in**, so a page with many subresources asks once.
