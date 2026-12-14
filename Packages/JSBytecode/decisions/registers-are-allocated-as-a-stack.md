# Registers are allocated as a stack

Locals of a scope are allocated on entry and freed on exit; temporaries above them are freed after each statement or operand.
A call's callee, `this`, and arguments are allocated as one run at the top, which makes the callee's frame start there without copying.
An operand that is a variable kept in a register is used in place unless something evaluated before the value is used may assign to it (any assignment or update in the source range of the later operands, a conservative test found by binary search over their start offsets).
