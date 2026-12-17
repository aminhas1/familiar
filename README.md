# Familiar

Familiar puts a small animated character on your Mac desktop that shows what your Orca bot is up to: a red dot when something needs you, a green dot when new results are in, and the odd speech bubble in the character's own voice. Click it for a list of what needs you, what's new and what's running, or type (or say) a question that goes straight to your bot.

<!-- Screenshot / GIF goes here: docs/familiar.gif -->
> 📸 *Screenshot coming soon.*

It comes with **Medusa** as the starter character: a deadpan ancient goddess with four very cheerful snakes. When you're ready, you can [make your own](#make-your-own-familiar).

---

## Before you start: install Orca and create your own bot

Familiar is a desktop face for an **Orca bot**. It doesn't do any work itself: it shows what your bot is doing and passes your questions to it. Without Orca and a bot of your own, it has nothing to show.

1. **Install Orca.** Get the installer from the link your team shared, drag **Orca** into your **Applications** folder, and open it.
2. **Sign in** when Orca asks.
3. **Create a bot.** In Orca, make a new bot and give it a name. Calling it **Medusa** makes the next steps a little shorter, but any name works.
4. **Write down the bot's exact name**, with the same capitals and spaces. Familiar uses it to find the bot's Home chat.
5. Leave Orca open.

## Then: install Hammerspoon (free)

Hammerspoon is a free Mac app that lets small scripts like Familiar draw on your screen and use keyboard shortcuts.

1. Go to **https://www.hammerspoon.org**, click **Download**, unzip it, and drag **Hammerspoon** into **Applications**.
2. Open Hammerspoon once. A hammer icon appears in your menu bar (top right of the screen).
3. **The Accessibility prompt.** macOS will say something like *"Hammerspoon would like to control this computer using accessibility features."* This is what lets Familiar use keyboard shortcuts and start dictation. Click **Open System Settings**, then turn on the switch next to **Hammerspoon**. If you missed the prompt: **System Settings → Privacy & Security → Accessibility**, turn on **Hammerspoon**. You may need to quit and reopen Hammerspoon afterwards.
4. Optional but nice: click the hammer icon → **Preferences** → tick **Launch Hammerspoon at login**, so your familiar comes back after a restart.

## Install, with Medusa as the starter

Open **Terminal** (press ⌘ Space, type *Terminal*, press Return) and paste these lines one at a time:

```bash
cd ~/Downloads
git clone https://github.com/aminhas1/familiar.git
cd familiar
bash install.sh personas/medusa --bot "Your bot's exact name"
```

- Replace `Your bot's exact name` with the name from step 4 above, keeping the quotes. If your bot is called **Medusa**, you can leave off `--bot "…"` entirely.
- If `git` asks to install developer tools, say yes and run the line again. Or skip git: on the GitHub page click **Code → Download ZIP**, unzip it, and use `cd ~/Downloads/familiar-main` instead of the first three lines.
- Want the task list somewhere particular (for example where your bot already writes it)? Add `--tasks-file /path/to/tasks.json`. Otherwise it lives in `~/.familiar/<persona id>/tasks.json`.
- The installer checks for Hammerspoon and Orca and tells you what's missing. If you already had a Hammerspoon setup, it saves a backup first.
- It also puts a launcher app named after your familiar in your own **Applications** folder (`~/Applications/Medusa.app`, with her face as the icon). Open it from Spotlight, Launchpad or the Dock to bring her back if she's hidden; it starts Hammerspoon too if it isn't running. If an app with that name was already there, the installer moves it to `~/.familiar/launcher-backups/` and `uninstall.sh` puts it back. Don't want the launcher? Add `--no-launcher`.

Medusa appears in the top-right corner of your screen. Drag her wherever you like; she remembers.

## Using it

- **Click** the face for the dropdown. Click any row to open that chat in Orca.
- **Type in the ask box** and press Return to send a message to your bot's Home chat. The answer shows up in Orca.
- **Status dot:** red with a number = that many things need you. Green = new results since you last opened the dropdown.
- **Right-click** the face (or press ⌃ ⌥ T) for your task list. See [Tasks](#tasks).
- **Speech bubbles** pop up now and then, when something new happens, when you tick off a task, and when your familiar comes back after being hidden. Click a bubble to open what it's about. Familiar stays quiet while Orca is the app in front, since you're already looking.

### Hotkeys

| Keys | What it does |
|---|---|
| ⌃ ⌥ Space (Control + Option + Space) | Open the ask box and start dictation. Talk, then pause: it sends when you stop. |
| ⌃ ⌥ M | Hide or show your familiar. |
| ⌃ ⌥ B | Speech bubbles on or off. |
| ⌃ ⌥ T | Open or close the task list. |

You can change these in your persona's `persona.json`.

### Tasks

Your familiar keeps a small task list that you and your bot share.

- **Open it:** right-click the face (or Control-click), press **⌃ ⌥ T**, or use the tasks button in the dropdown. It slides out beside the face. Click anywhere else or press **Esc** to close it.
- **Use it:** tick the box when something's done. Click a task to see why it's there, who it involves, where it came from (click the link) and your notes. Type in the box at the bottom and press Return to add a task for today. Don't need a task (even one your bot added)? Hover over it and click the trash icon; **Undo** shows for a few seconds.
- **Bigger view:** the ⤢ button opens a larger window with every task and its details: the list on the left, the whole task on the right. Write notes there (they save as you type) and change the group or due date, or **Delete** the task. ✕ or **Esc** closes it; ⤡ goes back to the small panel.
- **The count:** the dropdown's **☑ My tasks** button shows how many tasks are open for today (and how many are overdue), and opens the list. The face itself only shows the red/green status dot. Once a day, the first quiet moment after 8am, your familiar names up to three of today's tasks in a bubble.
- **Where it lives:** `~/.familiar/<persona id>/tasks.json` unless you chose another file at install with `--tasks-file /path/to/tasks.json`. Edits made to the file by anything else show up live.

**The file format** (so any bot or script can write to it). UTF-8 JSON:

```json
{
  "version": 1,
  "updated": "2026-12-17T09:00:00-05:00",
  "tasks": [
    {
      "id": "m-20261217-01",
      "title": "Read the onboarding guide",
      "group": "today",
      "due": "2026-12-18",
      "dueLabel": "Fri",
      "why": "One line on why this matters.",
      "who": "Who it involves",
      "source": {"label": "Where it came from", "url": "https://…"},
      "notes": "",
      "done": false,
      "doneAt": "",
      "createdBy": "medusa",
      "order": 10
    }
  ]
}
```

- `group` is `today`, `week` (this week), `waiting` (waiting on others) or `later`.
- `due` is a date (`YYYY-MM-DD`) or `""`. `dueLabel` is an optional short label shown instead (`"Fri"`, `"1pm"`); leave it `""` to show the date.
- `done` and `doneAt` (an ISO time) are set when you tick a task. Done tasks show in a folded "Done" list for 7 days.
- `order` sorts tasks within a group, lowest first.
- Ids starting with `m-` are the bot's, `u-` are yours. Any other fields you add are kept.
- **Deleted tasks stay in the file as tombstones; bots must not re-add them.** Deleting sets `"deleted": true` and `"deletedAt": "<ISO time>"` on the task instead of removing it, and the panel hides it everywhere (lists, counts, the morning bubble). Undo removes those two fields again. Before adding a task, check that no task with the same id or the same title is already in the file, deleted or not.
- Write the whole file at once (write a temporary file, then rename it over the old one), so the panel never sees half a file. If the file isn't valid JSON, the panel shows an error and won't touch it until it's fixed.

**For Orca bots:** to add a task for your owner, read the tasks file, append a task with a new `m-YYYYMMDD-NN` id, `createdBy` set to your name in lowercase and `done: false`, keep every existing task and field as it is, and write the file back atomically (temp file + rename). Don't change or delete tasks with `u-` ids, don't undo the owner's ticks or notes, and never re-add or un-delete a task the owner deleted (`"deleted": true`): that tombstone means "not wanted".

---

## Make your own familiar

A familiar is just a folder: a personality, some bubble lines and a few pictures. Start by copying the template:

```bash
cd ~/Downloads/familiar
cp -R personas/_template personas/pip      # use your character's name instead of "pip"
open personas/pip
```

### (a) Personality: let Claude interview you

Your familiar can have any personality you like. Medusa is dry and sarcastic because that's who Medusa is, not because familiars have to be. Sweet, calm, bubbly, wise: all of them work.

Open a new chat with Claude and paste this whole prompt. Answer its questions, and it hands you the three things you need. (Rather start from finished lines? `examples/lines/` has complete sets in cozy, calm and playful tones.)

````text
You're helping me create a character for "Familiar", a small animated companion that sits on my Mac desktop and is also the personality of my AI work assistant (an Orca bot). It shows me what needs my attention, tells me when work finishes, and pops up short speech bubbles.

The kit's starter character, Medusa, is dry and sarcastic. That is just Medusa. Do not copy her tone, and never default to sarcasm, snark or teasing unless I pick it.

Step 1: start by asking me which vibe I want. Show this menu, each with one sample bubble, and wait for my pick:
- Cozy and encouraging: "Tea break? I'll keep an eye on things."
- Calm and gentle: "Breathe in. Breathe out. Nothing's urgent."
- Bubbly and playful: "Boop! Just saying hi!"
- Wise mentor: "Small steady steps build big things."
- Hype coach: "Let's GO! You've got this!"
- Dry and sarcastic (like Medusa): "Still here. Still unimpressed."
- Or describe your own.

Step 2: interview me to design the character. Ask one question at a time, wait for my answer, and keep it to about 8 questions. Cover:
- what (or who) the character is: creature, object, myth, robot, anything
- more about their attitude and sense of humour (if any), and what they'd never say
- how they talk: short or chatty, formal or casual, any catchphrases or running jokes
- how they should sound when something needs me, when work finishes, when I tick off a task, when they reappear after being hidden, and when nothing is happening
- what they should do when the work is serious (any jokes should step back)
- a name

Match the vibe I chose in everything you write: every soul.md section, every bubble and every phrase. If I chose a sweet or gentle vibe, keep it warm all the way through, with no sarcasm, no backhanded compliments and no grumbling.

Then write three things.

1. soul.md: a Markdown file in this exact shape, written in the first person as the character:
   # <Name>
   One opening paragraph: "I'm your bot in Orca. I keep your work moving, tell you what needs you, and report back in my Home chat. I also live on your desktop as a small floating face with speech bubbles."
   ## Who I am   (2-3 sentences, then 4-6 bullet traits)
   ## How I talk   (4-6 bullets; include "I never trade accuracy or usefulness for personality.")
   ## How I work   (keep these four bullets as they are: answer in my Home chat unless told otherwise; when something needs a decision, say what it is, what I'd pick and why, in a few lines; when I finish, say what I did, what I found and what's left; if unsure, ask one clear question instead of guessing)
   ## Running jokes   (optional, plus 4-5 example lines showing the tone)
   Don't mention any real people, companies or clients.

2. lines.txt: speech bubbles in the character's voice, each under 60 characters, one line per bubble, no numbering, no quote marks. Use these group headers exactly, in this order, with a "# ..." note line above each header saying when it's said (copy the notes below):
   # Said every 45 to 100 minutes when nothing else is happening.
   [idle]          16 lines
   # Said when an Orca item starts waiting for me. Its title shows under the line.
   [needs you]      8 lines
   # Said when a new result arrives. Its title shows under the line.
   [new result]     8 lines
   # Said when a piece of running work finishes. Its title shows under the line.
   [done]           8 lines
   # Said when I tick a task off in the tasks panel (at most one every 2 minutes).
   [task done]      6 lines
   # Said when the familiar is shown again with the launcher or ctrl+opt+M.
   [hello]          5 lines
   # Said instead of the lines above when the item's title contains these words.
   [title: morning brief]   2 lines
   [title: end-of-day]      2 lines
   # Said once a day at this time, 24-hour clock, weekdays.
   [at 09:00]       2 lines (good morning)
   [at 12:30]       2 lines (lunch)
   [at 15:00]       2 lines (afternoon break)
   [at 17:30]       2 lines (wrapping up)
   [at 21:00]       2 lines (go rest)
   Lines starting with # are notes and are never said. Don't mention real people, companies or clients.

3. The "phrases" block for persona.json: JSON with exactly these keys, each a short string in the character's voice:
   "phrases": {
     "loading": "",               (dropdown, while it loads)
     "mood_needs_you": "",        (dropdown header when something needs me)
     "mood_new": "",              (dropdown header when new results are in)
     "mood_running": "",          (dropdown header while work runs)
     "mood_idle": "",             (dropdown header when all is quiet)
     "empty_needs_you": "",       (dropdown, when nothing needs me)
     "ask_placeholder": "",       (grey hint in the ask box; end with "(press Fn twice to talk)")
     "ask_sent": "",              (after I send a question; say the answer comes in the Home chat)
     "bubbles_off": "",           (alert when I turn bubbles off)
     "bubbles_on": "",            (bubble when I turn them back on)
     "no_home_chat": "",          (alert; must say it couldn't find the Home chat and ask if Orca is open)
     "tasks_morning": "",         (heading of the morning bubble listing today's tasks, ends with a colon)
     "tasks_empty": "",           (tasks panel when nothing is due today)
     "tasks_add_placeholder": "", (grey hint in the add-a-task box)
     "tasks_pick": "",            (bigger tasks view before I pick a task)
     "tasks_big_hint": ""         (one line under the bigger tasks view's title)
   }
   Output it as plain JSON (no comments), starting with "phrases".

Put each of the three in its own code block so I can copy it.
````

Paste the results into `personas/pip/soul.md` and `personas/pip/lines.txt`, replacing what's there, and paste the `"phrases"` values over the ones in `personas/pip/persona.json` (step (c) below).

### (b) Look: an avatar and three animations

You need one picture and, optionally, three short looping animations:

| File | What | Size |
|---|---|---|
| `avatar.png` | The character's face, centred, plain or dark background | Square, 512 × 512 |
| `anim/idle.webp` | Calm: blinking, a little movement. Shown most of the time. | Square, 256 × 256, 2–4 s loop |
| `anim/busy.webp` | Working: concentrating, eyes moving. Shown while work runs. | same |
| `anim/alert.webp` | Attention: looks at you. Shown when something needs you. | same |

The face shows in a small circle (64 points), so keep the face big and centred, with nothing important near the corners.

**Every familiar shares one art style**, so yours looks like it came from the same sketchbook as Medusa. The prompts, the fill-in table and the style block are in **[docs/make-your-look.md](docs/make-your-look.md)** (a copy of the table and avatar prompt is also in `personas/_template/look.md`, ready to fill in). Make the avatar and the three videos there, then come back here to convert the videos.

#### Convert the animations to webp

Familiar plays animated webp files. Download each video (MP4) and name them `idle.mp4`, `busy.mp4` and `alert.mp4`. You need **ffmpeg** (install it once with `brew install ffmpeg`; if you don't have Homebrew, see https://brew.sh). In Terminal, go to where the MP4s are and run:

```bash
for m in idle busy alert; do ffmpeg -y -i $m.mp4 -vf "crop='min(iw,ih)':'min(iw,ih)',scale=256:256:flags=lanczos,fps=15" -loop 0 -an -c:v libwebp -quality 70 $m.webp; done
```

That crops each video to a square, shrinks it to 256 × 256 at 15 frames a second, and saves a looping webp. Aim for under about 1 MB each; lower `-quality` (for example to 55) if they're bigger. Move the three `.webp` files into `personas/pip/anim/`.

If ffmpeg says `Unknown encoder 'libwebp'`, your copy was built without webp. Install the webp tools with `brew install webp`, then use this instead (it goes via still frames):

```bash
for m in idle busy alert; do mkdir -p f_$m && ffmpeg -y -i $m.mp4 -vf "crop='min(iw,ih)':'min(iw,ih)',scale=256:256:flags=lanczos,fps=15" f_$m/%04d.png && img2webp -loop 0 -d 67 -lossy -q 70 f_$m/*.png -o $m.webp && rm -r f_$m; done
```

No animations yet? That's fine: with no `anim/*.webp` files, Familiar shows `avatar.png` as a still picture. If only some are there, the missing moods use `idle.webp`.

### (c) Put it together and install

1. Open `personas/pip/persona.json` in TextEdit (right-click → Open With → TextEdit) and change the three lines marked **CHANGE ME**:
   - `"id"`: short, lowercase, no spaces, like `"pip"`
   - `"name"`: what the widget shows, like `"Pip"`
   - `"orca_bot"`: your Orca bot's exact name
   
   While you're there, paste in the `"phrases"` from the interview (or from `examples/lines/README.md`), and change the `"colors"` if you like. Each `"_name"` note in the file says when that phrase appears. `personas/_template/README.md` explains every setting.
2. Install it:
   ```bash
   cd ~/Downloads/familiar
   bash install.sh personas/pip
   ```
3. Click the Hammerspoon icon in the menu bar → **Reload Config**.

### Give your Orca bot the same personality

So the bot and the face on your desktop sound like the same character, give the bot your `soul.md`:

1. In Orca, open your bot's **Home chat**.
2. Send it: *"Please replace your personality (your SOUL.md) with the text below, exactly as written."* and paste the whole of your `soul.md` underneath.
3. Your bot saves it to its SOUL.md and uses that voice from then on. (If you'd rather do it by hand, the file lives at `~/.orca/bots/<your bot's name>/SOUL.md`.)

For Medusa, use `personas/medusa/soul.md`.

---

## Troubleshooting

**Nothing appears after installing.**
Click the Hammerspoon icon in the menu bar → **Reload Config**. Then check the top-right corner of your main screen. Still nothing? Press **⌃ ⌥ M**, in case it's hidden. If there's no hammer icon at all, open Hammerspoon from Applications.

**Hotkeys or dictation don't work.**
Hammerspoon needs Accessibility permission: **System Settings → Privacy & Security → Accessibility**, turn on **Hammerspoon**. If it's already on, turn it off and on again, then quit and reopen Hammerspoon.

**"Couldn't find my Home chat. Is Orca open?"**
Familiar sends your questions to your bot's Home chat. Check that Orca is open, and that `orca_bot` in your persona.json matches your bot's name exactly (capitals and spaces count). To fix the name, run the install again with `--bot "Exact Name"`.

**The dropdown says "Couldn't read … Is Orca open?"**
Orca is closed or still starting. Open Orca and wait a few seconds.

**The widget is hidden or off-screen.**
Open the launcher (for Medusa, **Medusa** in Spotlight or `~/Applications`), or press **⌃ ⌥ M** twice (hide, then show). If it's off the edge after you unplugged a monitor, drag it back, or reinstall, which keeps everything else.

**Too chatty.** Press **⌃ ⌥ B** to turn bubbles off. Press it again to bring them back.

**The ✕ in the dropdown** hides your familiar. Bring it back with **⌃ ⌥ M** or the launcher app.

**The Hammerspoon Console window.** Familiar stops it from popping up when you open Hammerspoon or the launcher. To open it on purpose (for example to read an error), click the Hammerspoon icon (the hammer) in the menu bar → **Console**.

**The task list shows a red error row.** The tasks file isn't valid JSON (often a missing comma after a hand edit). The row says which line. Fix the file and the list reloads by itself; Familiar never overwrites a broken file.

## Uninstall

```bash
cd ~/Downloads/familiar
bash uninstall.sh
```

This puts back the Hammerspoon setup you had before installing (if any), removes Familiar's files and the launcher app, and puts back any app the launcher replaced. Then click the Hammerspoon icon → **Reload Config**, or quit Hammerspoon.

---

## For the curious: how it's built

```
core/            the shared engine (you shouldn't need to edit this)
  familiar.lua   the face, dot, dropdown, bubbles and hotkeys (Hammerspoon)
  status.py      reads Orca through the orca command and builds the dropdown
  familiar_tasks.lua  the tasks panel windows and file watching (Hammerspoon)
  tasks.py       reads and writes the tasks file and builds the tasks panel
examples/
  lines/         finished bubble lines in cozy, calm and playful tones, plus matching phrases
docs/
  make-your-look.md   the shared art style: prompts for the avatar and animations
personas/
  medusa/        the starter character
  _template/     a blank character to copy
install.sh       copies core + one persona into ~/.hammerspoon/familiar, writes init.lua,
                 and makes the ~/Applications/<Name>.app launcher (opens hammerspoon://familiar-show)
uninstall.sh     undoes that
tests/run.sh     checks everything without touching your real setup
```

Settings like position and "bubbles off" are saved per persona id, so two familiars never overwrite each other. Testing a change without touching your real setup: `bash install.sh personas/medusa --target "$(mktemp -d)"`, or run all the checks with `bash tests/run.sh`.
