# Shortest decimal digits come from `Double.description`

It was measured to give the digits the specification asks for (see above), it is fast, and it is maintained by the Swift project.
Rejected: porting Ryu, Grisu or Schubfach, which would be several hundred lines and a table of constants to get the same digits.
The tests check on random doubles that the digits round-trip and that no shorter digits do.
