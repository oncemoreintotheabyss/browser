# A control's value and checkedness are kept in the bindings and caught up

An `input` or `textarea` keeps its value, its checkedness, and their dirty flags in `ControlState.js`, by handle, since the DOM keeps no control state.
A control no script has changed follows its content attributes (a textarea its child text) when read, so nothing is stored for the controls of a page no script touches.
The bindings are not told of the parser's mutations, so a radio button group no script has looked at is checked as the parser leaves it: the last radio button with a `checked` attribute.
From the first look, each control remembers whether it had a `checked` attribute, and the attribute's change steps run on the next read when that differs; a removal and re-adding between two reads is missed.
Rejected: hooking `setAttribute()` and friends to run the change steps at once, since the parser, `innerHTML`, and the other tree mutations would still go unseen, and the two paths would disagree.
Rejected: storing the state in the DOM package, a contract change for state that only scripts and the entry list read so far.
This follows `Selectedness.js`, which keeps option selectedness the same way.
