# Navigation commands are synchronous and return nothing; outcomes show up as state changes

Rejected: `async throws` commands, because nothing in the app needs the result yet.
Failure reporting is left out, not designed away.
