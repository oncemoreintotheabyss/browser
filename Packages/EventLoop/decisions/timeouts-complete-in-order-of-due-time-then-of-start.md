# Timeouts complete in order of due time, then of start

That satisfies step 4.2's ordering for every ordering identifier at once (an earlier timeout no longer than a later one is due no later, and ties go to the one started first), so the identifier is not a parameter.
Rejected: a queue per ordering identifier, which orders nothing more.
