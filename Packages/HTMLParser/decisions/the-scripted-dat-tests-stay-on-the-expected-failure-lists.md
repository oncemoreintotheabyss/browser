# The `scripted_*.dat` tests stay on the expected-failure lists

Their six tests expect a script to change the document while it is being parsed (`document.write`, moving a table, changing an attribute).
Nothing in this package runs scripts.
They are run and listed, not excluded, so that they start passing visibly when a consumer can run them.
