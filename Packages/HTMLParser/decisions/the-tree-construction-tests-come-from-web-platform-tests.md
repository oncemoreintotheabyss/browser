# The tree-construction tests come from web-platform-tests

html5lib-tests deleted `tree-construction/` in June 2026 (its commit 224991ec, "Tree construction tests have moved to WPT"), so the commit this package pins for the tokenizer tests does not have them.
They are fetched from `html/syntax/parsing/resources/` of WPT at the commit the other packages pin.
Rejected: pinning a second, older html5lib-tests commit, which would freeze the tests at their last state before the move.
