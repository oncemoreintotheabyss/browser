# Retrying loads `failure.url` again; the Reload button does the same while a failure is showing

The engine's page still holds the content from before the failure, so `reload()` would load the wrong thing.
`reload()` is the fallback only when the failure has no URL.
