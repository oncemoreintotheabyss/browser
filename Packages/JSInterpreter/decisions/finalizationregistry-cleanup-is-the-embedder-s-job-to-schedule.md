# FinalizationRegistry cleanup is the embedder's job to schedule

A collection moves the held values of dead targets to the registry's `finalized`, and the embedder decides when callbacks run.
A host with an event loop polls `hasPendingFinalizationCleanup` after script runs and takes one `FinalizationCleanupJob` per registry, as the promise job queue hands over `PromiseJob`s; HTML queues each as a task and reports what it throws.
A shell calls `runFinalizationCleanup()`, which runs every job and prints what callbacks throw.
Rejected: a host callback when a collection finds a dead target, since collections happen at safepoints with the runtime borrowed `inout`, and the callback could reach neither the runtime nor the event loop's context there.
