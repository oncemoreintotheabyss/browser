# Clearing a timer also stops its wait and gives back its handler

The standard leaves the wait running and lets the task find its ID gone.
Stopping the wait is not observable and keeps a long cleared timeout from waking the host; giving the handler back to the engine (which is the caller of `clearTimeout`) lets it drop the root at once.
A task already queued still checks the ID and unique handle, as steps 9.2 and 9.3 do.
