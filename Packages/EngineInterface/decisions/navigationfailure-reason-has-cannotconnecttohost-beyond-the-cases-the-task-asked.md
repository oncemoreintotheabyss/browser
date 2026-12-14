# `NavigationFailure.Reason` has `cannotConnectToHost` beyond the cases the task asked for (cannot find host, no network, timed out, TLS failure, cancelled, other)

A server that is down is one of the commonest failures and reads differently from a name that does not resolve.
Everything rarer is `other`, told apart only by `description`; add a case when the app needs to act on it differently, not before.
