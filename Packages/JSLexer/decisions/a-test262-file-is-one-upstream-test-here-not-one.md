# A test262 file is one upstream test here, not one per mode

The lexer tokenizes each file once, whatever modes its front matter asks for.
Rejected: counting a strict and a sloppy run per file as JSParser and JSInterpreter do, which would leave half of every row out of reach of a ratchet that has no modes.
