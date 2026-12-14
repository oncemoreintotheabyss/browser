# Inputs are named by flag, one per stage

`--styled-tree`, `--fragment-tree`, `--display-list` say which stage a file comes from, so the tool never guesses from a file's contents, and a new stage at the front (`--html`) is one more flag.
A fragment tree needs its styled tree too, because Paint reads colors and borders from it.
