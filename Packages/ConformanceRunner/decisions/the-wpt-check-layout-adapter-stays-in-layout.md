# The WPT check-layout adapter stays in Layout

Its discovery needs WPTSubtests (and through it HTMLParser), and its run needs Layout's whole pipeline; moving it here would give every ratchet package those dependencies.
