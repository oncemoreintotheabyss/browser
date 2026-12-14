# A stopped navigation is reported, as `Reason.cancelled`, rather than hidden by the engine

The engine cannot know whether the app wants to react to a stop; the app decides not to show it as an error.
Rejected: leaving `lastNavigationFailure` `nil` on cancel.
