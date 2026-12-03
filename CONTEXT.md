# ShiftIt domain language

**Action** — one window operation that a user can start from a shortcut or the menu, for example Left, Maximize or Move Right. Each action has a stable identifier.

**Shortcut** — the key and modifiers that start an action. The shortcuts module (`SIShortcuts`) is the only owner of stored and active shortcuts.

**Preferences** — all user settings other than shortcuts: margins, size change, move distance, size cycling and Accessibility driver options. `SIPreferences` is the only owner of their keys, defaults and units. Other code asks it for values with a meaning, not for keys.

**Size cycling** — when the same action repeats, the window changes to the next size. It is off by default.
