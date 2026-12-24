# Entity nesting is limited to 40, and recursion is fatal

An entity whose replacement text refers, directly or through others, to itself is a fatal error, found when it is expanded.
Expanding entities nested more than 40 deep is a fatal error too.
libxml2 allows 20 by default and 40 with `XML_PARSE_HUGE` (`parser.c`); 40 accepts every document libxml2 accepts.
Expansion keeps an explicit stack of the entities being expanded, so both checks are a lookup and a count, never deep recursion.
