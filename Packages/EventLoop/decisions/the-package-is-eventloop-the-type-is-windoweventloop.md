# The package is `EventLoop`; the type is `WindowEventLoop`

Neither Foundation nor Dispatch has an `EventLoop` type (Foundation has `RunLoop`), and the standard's name for this loop is "window event loop".
Giving the type the module's name would make every module-qualified name in the package ambiguous; worker event loops can come later as another type.
