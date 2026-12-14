# Clearing history (`deleteVisits(in:)` and `deleteAllVisits()`) also deletes the icons of sites that no remaining page and no bookmark is on (issue 487), in the same transaction, so the icon table does not list the sites someone cleared

Deleting a single visit does not prune: it would read every page's URL for one row.
The hosts are compared in Swift with `SiteKey`, because the stored addresses are not split by host.
Zoom levels are kept: a zoom is a preference someone set, not a record of a visit.
