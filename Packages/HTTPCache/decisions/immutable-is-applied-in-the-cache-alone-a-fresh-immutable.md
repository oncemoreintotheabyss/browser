# `immutable` is applied in the cache alone: a fresh `immutable` response ignores the request's `max-age`

, which Fetch's "no-cache" mode (a reload) sends.
A force reload is Fetch's "reload" or "no-store" mode, which never asks the cache, so Fetch needs no flag for it.
Request `no-cache` and `Pragma` still validate.
