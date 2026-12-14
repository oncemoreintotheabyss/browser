# test262's built-ins run in `script/test`, on four threads locally

The full run (language and built-ins) is under two minutes at four threads, inside CI's 20-minute job, so it needs no separate script; CI runs it on every core.
The run used to take every core, which overheated a laptop shared with other agents, so outside CI it takes four, and `script/test <directories>` runs a subset while working.
Rejected: a separate `script/test262` left out of `script/cibuild`, since a ratchet CI does not run stops being a ratchet.
