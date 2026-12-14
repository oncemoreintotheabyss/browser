# Text is not drawn where it is only spaces and tabs

Layout gives a preserved tab its own fragment whose text is a tab and says it draws nothing; a run of hanging spaces is the same.
Such fragments are skipped rather than shaped into glyphs with no ink.
