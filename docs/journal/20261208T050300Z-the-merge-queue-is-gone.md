# The merge queue is gone

Overnight, five agents wrote far more than CI could merge. The merge queue's 30-minute check timeout and about two macOS runners did not mix: groups timed out before their runs started, the queue rebuilt them, and the abandoned runs kept holding the runners, so nothing merged for hours. The queue was turned off. Every check now runs on the pull request, which merges when they pass, and CI runs again on `main` after each merge to catch two changes that pass apart and fail together.
