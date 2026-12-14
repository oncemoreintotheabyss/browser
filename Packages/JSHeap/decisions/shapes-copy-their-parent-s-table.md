# Shapes copy their parent's table

Each shape holds its full key list and the entries alongside, copied from its parent when the transition is first made; past 8 keys it also holds a key-to-position table.
Lookup is a scan of at most 8 one-word keys or one hash, listing keys is one array, and the copying is bounded by the 64-property limit.
Rejected: walking parent links on every lookup (pointer chasing linear in the property count).
