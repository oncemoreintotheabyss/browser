# Escaping and newline handling work on Unicode scalars, not `Character`s: Swift holds CR LF as one `Character`, so replacing `\n` by `Character` misses it
