# Repeated IDs are numbered by the adapter, not merged

Upstream data files repeat inputs; one name for two cases makes a list entry ambiguous.
Rejected: failing on a repeated ID, which would make each package invent its own disambiguation.
