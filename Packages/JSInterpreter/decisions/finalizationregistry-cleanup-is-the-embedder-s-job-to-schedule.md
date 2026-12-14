# FinalizationRegistry cleanup is the embedder's job to schedule

A collection moves the held values of dead targets to the registry's `finalized`; `runFinalizationCleanup()` calls the callbacks, and the embedder calls it where HostEnqueueFinalizationRegistryCleanupJob's job would run, such as between tasks.
Promise jobs came next, through the job queue.
