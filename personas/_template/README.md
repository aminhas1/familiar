# Persona template

Copy this whole folder, rename the copy (for example `personas/pip`), and fill it in.

| File | What it is |
|---|---|
| `persona.json` | Name, Orca bot, colors, hotkeys, bubble timing, quiet rules, phrases. |
| `lines.txt` | Speech bubbles, one per line, grouped by when they're said. |
| `soul.md` | The personality. Paste it into your Orca bot too. |
| `look.md` | Fill-in table and avatar prompt for the shared art style (full guide: `docs/make-your-look.md`). |
| `avatar.png` | Square picture, at least 256 x 256. Replace the blue square. |
| `anim/idle.webp`, `anim/busy.webp`, `anim/alert.webp` | Optional looping animations. See `anim/README.txt`. |

## persona.json, field by field

You must change three things: `id`, `name` and `orca_bot`. Everything else has a working default.

- **id**: short, lowercase, no spaces (`pip`, `night-owl`). It keeps this familiar's saved position and settings separate from any other.
- **name**: shown in the dropdown, notifications and alerts.
- **orca_bot**: your bot's exact name in Orca. The ask box sends to this bot's Home chat. If it's wrong you'll see "Couldn't find my Home chat".
- **show_other_bots**: `true` lists results and running work from all your Orca bots; `false` lists only this bot's.
- **size**: avatar size in points. 64 is the default.
- **colors**: hex colors. `bg` panel and bubble background, `fg` main text, `muted` quiet text, `accent` titles and bubble headings, `accent_dark` send button and bubble border, `surface` header and hover, `button` buttons, `input` the ask box, `line` dividers, `ring` the circle around the avatar, `ring_alert` that circle when something needs you, `warn`/`red`/`green` status colors.
- **hotkeys**: written like `ctrl+alt+space`. Modifiers: `ctrl`, `alt` (Option), `cmd`, `shift`. Use `""` to turn one off. If two familiars run at once, give them different hotkeys.
- **bubbles**: how often idle lines appear (a random gap between the two numbers, in minutes), whether `[at HH:MM]` lines skip weekends, and how many bubbles can queue up.
- **quiet**: apps that make the familiar stay quiet while they're in front (Orca by default, since you're already looking at it), whether "needs you" bubbles still show, and whether Mac notifications are sent.
- **close_button**: what the ✕ in the dropdown does. `hide` hides the familiar (bring it back with the hide/show hotkey). `quit` quits Hammerspoon.
- **hotkeys.tasks**: opens the tasks panel (default `ctrl+alt+t`).
- **tasks**: the tasks panel. `panel` turns it on or off. `title` is the panel's name (for example `"Pip's list"`). `file` is where the task list lives; leave it `""` to use `~/.familiar/<id>/tasks.json`, or pass a path at install with `--tasks-file`. `morning_bubble` and `morning_after` control the once-a-day bubble naming up to three of today's tasks. There's no count on the avatar: the count of today's tasks shows on the "☑ My tasks" button in the dropdown, so the red/green dot stays the only thing on the face.
- **phrases**: every fixed bit of text the familiar shows: the dropdown (`loading`, `mood_*`, `empty_needs_you`, `ask_placeholder`, `ask_sent`), alerts and bubbles (`bubbles_off`, `bubbles_on`, `no_home_chat`, `tasks_morning`) and the tasks panel (`tasks_empty`, `tasks_add_placeholder`, `tasks_pick`, `tasks_big_hint`). The `"_name"` line above each one says when it appears. Write them in your character's voice; `examples/lines/README.md` has ready-made sets in cozy, calm and playful tones.

## lines.txt groups

`[idle]`, `[needs you]`, `[new result]`, `[done]`, `[task done]` (you ticked off a task, at most one every 2 minutes), `[hello]` (shown again with the launcher or the hide/show hotkey), any number of `[title: words]` and `[at HH:MM]`. The notes in `lines.txt` say when each is said. Finished examples: `examples/lines/`.
