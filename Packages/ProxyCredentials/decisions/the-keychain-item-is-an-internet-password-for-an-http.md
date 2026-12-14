# The Keychain item is an internet password for an HTTP proxy with Basic authentication

(`kSecAttrProtocolHTTPProxy`, `kSecAttrAuthenticationTypeHTTPBasic`), by host, port, and realm as its security domain, labelled "host (proxy)", in the default keychain (the login keychain on macOS, without `kSecUseDataProtectionKeychain`, which needs an application identifier a locally signed build does not have).
Saving replaces the item.
The realm is that of the challenge Fetch answers (`AuthenticationChallenge.strongest(in:)`: Digest, then Basic; #725), and the item stays marked Basic whatever the scheme: a password is the same for both, and one item per proxy and realm means a proxy that moves from Basic to Digest keeps its saved password.
Rejected: `kSecAttrAuthenticationTypeHTTPDigest` items, which would be a second item for the same password.
Keychain calls are not tested here: a test runner's keychain may be locked or prompt, so the store is checked against a real proxy in the app, and the provider's logic is tested with `InMemoryProxyPasswords`.
