# The encoder never uses the dynamic table

A client sends few, small header lists per connection, and without the table nothing it sends can block the server, it needs no encoder stream, and it never has to track acknowledgments.
The decoder does keep one, since servers compress with it when allowed.
Rejected for now: a dynamic-table encoder; measure first.
