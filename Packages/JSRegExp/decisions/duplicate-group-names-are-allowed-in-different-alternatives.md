# Duplicate group names are allowed in different alternatives

The current text's early error uses MightBothParticipate (22.2.1.4).
The parser records each named group's place as the list of (disjunction, alternative) pairs that contain it; two groups may share a name if the first place where their lists differ is the same disjunction.
`\k<name>` is `.named(name)`, and `groupIndices(named:)` gives every group it may refer to.
