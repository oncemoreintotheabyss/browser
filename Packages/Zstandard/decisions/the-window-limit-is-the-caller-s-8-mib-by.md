# The window limit is the caller's, 8 MiB by default

RFC 8878 recommends that decoders support windows of at least 8 MB, and the `zstd` content coding caps them there; a frame asking for more is `windowTooLarge`, not a reason to allocate.
