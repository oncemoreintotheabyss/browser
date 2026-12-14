# A tab follows its page with `Observations` in a task it cancels in `isolated deinit`; it reads `self.page` inside the observed closure, so switching engines is followed without restarting

Store errors while recording are ignored (`try?`): losing a visit must not disturb browsing.
