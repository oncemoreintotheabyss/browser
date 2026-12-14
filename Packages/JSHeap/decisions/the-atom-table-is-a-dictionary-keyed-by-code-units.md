# The atom table is a dictionary keyed by code units

The table maps an atom's code-unit array to its row.
The array buffer is shared with the string's row, so an atom is stored once.
`atomize` turns an existing string into the atom when there is none yet, without copying it.
