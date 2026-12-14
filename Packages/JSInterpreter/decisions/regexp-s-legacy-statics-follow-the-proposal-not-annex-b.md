# RegExp's legacy statics follow the proposal, not Annex B's old prose

They live in internal slots on each realm's %RegExp%, and a RegExp remembers its realm and whether legacy features are on (made by that realm's %RegExp% itself, not a subclass).
A match by a subclass instance invalidates them, so reading one throws; `compile` throws for a subclass instance or another realm's RegExp.
Rejected: properties updated on every match regardless of origin, which test262's `annexB/built-ins/RegExp/legacy-accessors` tests reject.
