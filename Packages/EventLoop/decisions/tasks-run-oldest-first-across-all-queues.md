# Tasks run oldest first across all queues

The standard lets the loop pick any task queue with a runnable task.
This takes the one whose first runnable task was queued earliest, so the order is deterministic and is the order things were queued.
Rejected for now: priorities (user interaction or rendering first), which no test here needs and which a host can add later by replacing the choice in `TaskQueues`.
