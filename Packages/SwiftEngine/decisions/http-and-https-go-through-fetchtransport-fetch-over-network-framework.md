# `http` and `https` go through `FetchTransport` (Fetch over Network.framework) by default, so App Transport Security no longer refuses plain `http`

Fetch's `NetworkError.Kind` is sorted into the contract's reasons: `cannotConnect` and `connectionLost` are `cannotConnectToHost`, `notConnectedToInternet` is `noNetwork`, `secureConnectionFailed` is `tlsFailure`, `cannotFindHost`, `timedOut`, and `cancelled` are themselves, and `blocked`, `badServerResponse`, `fileNotFound`, and `other` are `other`; the description is the error's message.
`URLError`s are still sorted, for a caller that passes another transport.
