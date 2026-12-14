# A universal selector without a namespace prefix is not written back when the compound selector has anything else

That is the CSSOM's rule (`*.a` serializes as `.a`); wpt accepts either.
It stays in the parsed data as `typeSelector`, so a serialized list parses to one that serializes the same but need not be equal.
