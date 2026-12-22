# Familiar

## The easy way

Already have Orca and your own bot? Paste this into your bot's **Home Chat** (in Orca's left sidebar, under your bot's name in **Bots**) and it does the rest with you:

```text
Install Familiar for me: https://github.com/aminhas1/familiar. Follow INSTALL-WITH-ORCA.md in that repo, ask me before installing anything, and walk me through each step.
```

Prefer to do it yourself? Keep reading.

## Order of things

1. [ ] [Set up Orca and your own bot](#step-0-set-up-orca)
2. [ ] [Connect your tools and set up daily reviews](#make-your-bot-useful-connect-your-tools-and-set-up-daily-reviews)
3. [ ] [Install Hammerspoon](#then-install-hammerspoon-free)
4. [ ] [Install Familiar, with Medusa as the starter](#install-with-medusa-as-the-starter)
5. [ ] [Make your own familiar](#make-your-own-familiar) (optional, any time later)

---

Familiar puts a small animated character on your Mac desktop that shows what your Orca bot is up to: a red dot when something needs you, a green dot when new results are in, and the odd speech bubble in the character's own voice. Click it for a list of what needs you, what's new and what's running, or type (or say) a question that goes straight to your bot.

<!-- Screenshot / GIF goes here: docs/familiar.gif -->
> 📸 *Screenshot coming soon.*

It comes with **Medusa** as the starter character: a deadpan ancient goddess with four very cheerful snakes. When you're ready, you can [make your own](#make-your-own-familiar).

---

## Step 0: Set up Orca

Familiar is a desktop face for an **Orca bot**. Orca is a Mac app where you keep AI helpers ("bots") that work for you: each bot has a name, a personality and its own chat. Familiar doesn't do any work itself: it shows what your bot is doing and passes your questions to it. Without Orca and a bot of your own, it has nothing to show.

You don't need to be technical for any of this. It takes about 10 minutes.

### 1. Download Orca

1. Go to **https://orca.dev/download**.
2. Under **macOS**, pick the download that matches your Mac:
   - **Apple Silicon DMG** if your Mac has an M1, M2, M3 or newer chip (most Macs from 2021 on).
   - **Intel DMG** for older Macs.
   - Not sure? Click the Apple menu (top left of the screen) → **About This Mac**. If it says **Chip: Apple M…**, pick Apple Silicon. If it says **Processor: … Intel**, pick Intel.

### 2. Install and open it

1. Open the downloaded file (it's in your **Downloads** folder, named like `orca-macos-arm64.dmg`).
2. In the window that opens, drag **Orca** into the **Applications** folder.
3. Open **Applications** in Finder and double-click **Orca**. If macOS asks *"Are you sure you want to open it?"*, click **Open**.

### 3. Sign in

<!-- TODO: verify the first-launch sign-in screen on a fresh Mac (what it asks for and which account options it offers). Verified so far: Orca has Sign in / Sign out in its account menu, and Slack, GitHub, Linear and webhook connections need "Orca Cloud" sign-in. -->
When Orca asks you to sign in, follow its steps. If it doesn't ask, you can sign in later from Orca's account menu (it has **Sign in** and **Sign out**). Being signed in is what lets your bot connect to things like Slack, GitHub and Linear later.

<!-- TODO: verify how a brand-new user connects the AI agent a bot runs on (for example signing in to Claude). Orca runs bots on your own subscription (Claude Code, Codex and others), so the person needs one of those signed in; confirm the exact screens. -->
Orca's bots run on an AI subscription you already have (for example Claude). If Orca asks you to choose or sign in to one, pick the one your team uses and sign in.

### 4. Create your own bot and pick its name

<!-- Checked against Orca 1.4.318's own UI text: the left sidebar has a "Bots" section with a "New bot or group" button and a "New bot" option; the New bot window has "Name" ("Name your bot"), a "Who it is and what it does" box, an optional "Template" ("Browse templates") and "Create"; each bot has a "Home Chat"; bot settings are under Settings › Bots › <bot name> (also "Bot settings…" on the bot's row). Not yet clicked through on a fresh Mac. -->
1. In Orca's left sidebar, find the **Bots** section and choose **New bot** (it may be behind a **+** button labelled *New bot or group*). Skip templates for now.
2. **Name** (*Name your bot*): type your bot's name. Calling it **Medusa** makes the Familiar install a little shorter, but any name works.
3. **Who it is and what it does:** one sentence in that box, for example *"I keep my owner's daily work moving and tell them what needs them."* This becomes the first line of the bot's personality file (its SOUL.md); you'll replace it with a full personality later.
4. Click **Create**.
5. **Write down the bot's exact name**, with the same capitals and spaces. You'll give it to the Familiar installer as `--bot "Exact Name"`, and **it must match exactly** ("Medusa" and "medusa" are different bots to Familiar). Familiar uses it to find your bot's Home Chat.

### 5. Find your bot's Home Chat and settings

Every bot has one main conversation called its **Home Chat**. It's listed under your bot's name in the **Bots** section of Orca's left sidebar, labelled **Home Chat**. This is where you talk to your bot, and where it reports back. When you type in Familiar's ask box, your message lands here.

Your bot's settings (its **Soul**, **Memory**, **Tools**, **Connectors** and **Notifications**) are in **Settings › Bots**: open Orca's Settings, choose **Bots**, then click your bot. You can also choose **Bot settings…** from your bot's menu in the sidebar.

### 6. Give your bot its personality

Your bot's personality lives in a file called **SOUL.md**. Familiar comes with a matching personality for each character (`soul.md` in the character's folder), so the bot in Orca and the face on your desktop sound like the same character. You'll do this after installing Familiar: see [Give your Orca bot the same personality](#give-your-orca-bot-the-same-personality).

### Keep Orca running

**Orca must be open for Familiar to work.** The dropdown reads your bot's chats from Orca, and the ask box sends your message through Orca. If Orca is closed, the dropdown says it couldn't read Orca and the ask box can't reach your bot. Orca can stay in the background; it doesn't need to be the front window.


## Make your bot useful: connect your tools and set up daily reviews

Familiar is the face; the work happens in your Orca bot. Once your bot exists, connect the things it should read, then give it three standing jobs. This is how Medusa runs her owner's day.

### 1. Connect your tools (in Orca)

Ask your bot in its Home Chat: *"What's connected?"* It shows a Connect card for anything missing. Connect what you use:

- **Gmail + Google Calendar**: for the morning email brief and your schedule. Read only is enough.
- **Granola**: your meeting notes, so it can review each call. Add Granola as a connector in your Claude settings (claude.ai › Settings › Connectors), signed in to the same Granola account.
- **Slack, Linear, GitHub**: optional, if your work lives there.

<!-- TODO: Granola is not an Orca connector. Verified on the author's Mac: a Claude Code session inside Orca gets Granola from the claude.ai Granola connector. Not verified: whether a new bot sees claude.ai connectors by default. Orca 1.4.318's Tools section lists "N more from your Claude Code" next to the bot's own tools; confirm that this covers claude.ai connectors. -->
Granola works only if your bot runs on Claude and Claude is signed in with the same claude.ai account. If your bot says it can't see Granola, open **Settings › Bots › (your bot) › Tools** and turn on the tools from your Claude.

Your bot only reads what you connect, and only what your own accounts can already see.

### 2. Paste these to your bot, one at a time

Each one sets up an Orca automation. Change the words in [brackets] to fit you, or leave them as they are. Your bot confirms when and where each will run.

**Morning email brief (weekdays at 8am)**
```
Set up an automation: weekdays at 8am, brief me on my email in this chat.
Use Gmail read only (never send, reply, label or archive anything).
Look at the last 24 hours (72 on Mondays). Focus on [my manager's / my clients' / my team's] threads and skip newsletters, calendar invites and notifications.
For each thread that matters: who it's from and who they are, what was asked or decided, what I owe and by when, and one line on what I should do or ask.
End with open loops (questions waiting on me or on others) and dates coming up.
Keep it short and in your own voice. Link each thread.
```

**After each call (when Granola emails its notes)**

This one starts when Granola's "Notes for" email arrives, so it needs **Google connected in Orca** (step 1). Your bot should check that the email trigger is available (`orca automations trigger-options --bot <its name>` lists `gmail.new_email`) before it saves this; the trigger is `gmail.new_email from=notifications@mail.granola.ai subject="Notes for"`.
```
Set up an automation: each time a Granola "Notes for" email arrives, review that call in this chat.
Use Granola read only. Give me: who was there, what was decided, my action items with dates, open questions and who to ask, and anything I should learn from it.
Link the Granola note. Don't say who said something unless the transcript makes it clear.
```

**End-of-day review (weekdays at 5:30pm)**

Your Familiar task list is the file you gave `install.sh` with `--tasks-file` (for example `~/.orca/bots/medusa/tasks.json`). If you didn't give one, it's `~/.familiar/medusa/tasks.json` (use your familiar's id instead of `medusa`). Put that path in the last line.
```
Set up an automation: weekdays at 5:30pm, review all of today's calls in this chat.
Use Granola read only. For each call, 3 to 5 lines. Then: my action items, tomorrow's task list, open questions and who to ask.
Add each new to-do to my Familiar task list (the tasks file my widget shows, at [the path I gave install.sh with --tasks-file]), with why it matters, who's involved and a link to the source, and skip anything I deleted.
```

### 3. Pick extras for your role

The three reviews above suit anyone. These add-ons are tuned to a role. Paste the ones that fit, or ask your bot: *"I'm a [your role]. Suggest two more automations that would save me time."*

#### Customer success / account management

**Client follow-ups after each call** (add to the after-call review)
```
In each call review, if the call was with a client, also give me: what the client asked for, what we promised and by when, any risk or frustration you heard (quote the topic, not the person, unless the transcript makes the speaker clear), and a short draft follow-up email I can edit and send myself. Never send it.
```

**Weekly account health (Mondays at 9am)**
```
Set up an automation: Mondays at 9am, give me an account health check in this chat.
From last week's email and calls, for each client: last contact, open promises (ours and theirs) with dates, anything blocked, any sign of risk, and the next milestone (onboarding step, training, go-live, renewal).
Flag clients I haven't heard from in 2 weeks. Sort the riskiest first.
```

**Meeting prep (weekdays at 7:45am)**
```
Set up an automation: weekdays at 7:45am, for each of today's calendar events with someone outside my company, brief me in this chat: who's coming and their role, what we discussed last time, open promises, and the one thing I should get out of the meeting.
```

#### Product management

**Decision log** (add to the after-call review)
```
In each call review, list any product decision made, who made it, and any open product question with the person who can answer it.
```

**Weekly "what shipped and what's stuck" (Fridays at 3pm)**
```
Set up an automation: Fridays at 3pm, from Linear (read only) and this week's calls, tell me what shipped, what's stuck and why, and which decisions are waiting on me.
```

#### Engineering

**Morning PR and ticket check (weekdays at 9am)**
```
Set up an automation: weekdays at 9am, list my open pull requests with their checks and unanswered review comments, reviews requested from me, and Linear tickets assigned to me that changed since yesterday.
```

#### Sales or partnerships

**Pipeline nudges (weekdays at 8:30am)**
```
Set up an automation: weekdays at 8:30am, from email and calls, list prospects waiting on a reply from me, promised next steps due this week, and any thread that went quiet for more than 7 days, with a one-line suggested nudge for each.
```

**Rules that keep it safe, whatever the role:** read only by default; draft, never send; never put client or customer data anywhere outside your own tools.

**Tip:** the first few briefs will be too long or too short. Just tell your bot ("shorter", "skip X", "always include Y"); it remembers.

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

- Replace `Your bot's exact name` with your bot's name from [Step 0](#4-create-your-own-bot-and-pick-its-name), exactly as it appears in Orca (capitals and spaces count), keeping the quotes. If it doesn't match, the ask box can't find your bot's Home Chat. If your bot is called **Medusa**, you can leave off `--bot "…"` entirely.
- If `git` asks to install developer tools, say yes and run the line again. Or skip git: on the GitHub page click **Code → Download ZIP**, unzip it, and use `cd ~/Downloads/familiar-main` instead of the first three lines.
- Want the task list somewhere particular (for example where your bot already writes it)? Add `--tasks-file /path/to/tasks.json`. Otherwise it lives in `~/.familiar/<persona id>/tasks.json`.
- Suggested: keep it in your bot's own folder, so the bot finds it easily: `--tasks-file ~/.orca/bots/<your bot's folder>/tasks.json`. Each bot has a folder in `~/.orca/bots/`, named after the bot in lowercase (for a bot called Medusa: `--tasks-file ~/.orca/bots/medusa/tasks.json`). <!-- TODO: verified only for a one-word name; check the folder name Orca uses for a bot name with spaces or capitals in the middle. -->
- The installer checks for Hammerspoon and Orca and tells you what's missing. If you already had a Hammerspoon setup, it saves a backup first.
- It also puts a launcher app named after your familiar in your own **Applications** folder (`~/Applications/Medusa.app`, with her face as the icon). Open it from Spotlight, Launchpad or the Dock to bring her back if she's hidden; it starts Hammerspoon too if it isn't running. If an app with that name was already there, the installer moves it to `~/.familiar/launcher-backups/` and `uninstall.sh` puts it back. Don't want the launcher? Add `--no-launcher`.

Medusa appears in the top-right corner of your screen. Drag her wherever you like; she remembers.

## Using it

- **Click** the face for the dropdown. Click any row to open that chat in Orca.
- **Type in the ask box** and press Return to send a message to your bot's Home Chat. The answer shows up in Orca.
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
| `anim/idle.webp` | Calm: blinking, a little movement. Shown most of the time. | Square, 256 × 256, 2–4 s loop, under ~1 MB |
| `anim/busy.webp` | Working: concentrating, eyes moving. Shown while work runs. | same |
| `anim/alert.webp` | Attention: looks at you. Shown when something needs you. | same |

The face shows in a small circle (64 points), so keep the face big and centred, with nothing important near the corners.

**Every familiar shares one art style**, so yours looks like it came from the same sketchbook as Medusa. The prompts, the fill-in table and the style block are in **[docs/make-your-look.md](docs/make-your-look.md)** (a copy of the table and avatar prompt is also in `personas/_template/look.md`, ready to fill in). Make the avatar and the three videos there, then come back here to convert the videos.

#### Convert the animations to webp

Familiar plays animated **.webp** files, not videos. Medusa's were made in Higgsfield and converted exactly like this: 256 × 256, 15 frames a second, about 4 seconds, 700 KB to 1 MB each.

1. **Get the tools (once).** You need **ffmpeg** (cuts and shrinks the video) and **webp** (makes the animated webp). In Terminal: `brew install ffmpeg webp`. No Homebrew? Get it at https://brew.sh first. (Homebrew's ffmpeg can't write webp itself any more, which is why `webp` is needed too.)
2. **Download the three videos** from Higgsfield as MP4 and put them in one folder, named exactly `idle.mp4`, `busy.mp4` and `alert.mp4`.
3. **Convert.** In Terminal, go to that folder (type `cd `, drag the folder onto the Terminal window, press Return) and paste:

   ```bash
   for m in idle busy alert; do
     mkdir -p "frames_$m"
     ffmpeg -y -i "$m.mp4" -an -vf "crop='min(iw,ih)':'min(iw,ih)',scale=256:256:flags=lanczos,fps=15" "frames_$m/%04d.png"
     img2webp -loop 0 -d 67 -lossy -q 70 "frames_$m"/*.png -o "$m.webp"
     rm -r "frames_$m"
   done
   ls -lh *.webp
   ```

   That crops each video to a centred square, shrinks it to 256 × 256, takes 15 frames a second (`-d 67` is 67 ms per frame, to match), and saves a looping webp at quality 70. The last line shows the sizes.
4. **Check the size.** Aim for under about 1 MB each. Too big? Lower `-q 70` to `55`, or keep only the first 4 seconds by adding `-t 4` right after `-i "$m.mp4"`. The face is off-centre? Change the crop: `crop='min(iw,ih)':'min(iw,ih)':0:0` keeps the top-left square instead of the middle.
5. **Put them in place.** Move `idle.webp`, `busy.webp` and `alert.webp` into your persona's `anim` folder (`personas/pip/anim/`, next to `avatar.png`), with exactly those names. Then install (step (c) below) or, if it's already installed, run `bash install.sh personas/pip` again and click the Hammerspoon icon → **Reload Config**.

To preview one, drag the `.webp` onto a Chrome or Safari window.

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

1. In Orca, open your bot's **Home Chat**.
2. Send it: *"Please replace your personality (your SOUL.md) with the text below, exactly as written."* and paste the whole of your `soul.md` underneath.
3. Your bot saves it to its SOUL.md and uses that voice from then on. (If you'd rather do it by hand, open **Settings › Bots › (your bot) › Soul** and paste it there, or edit `SOUL.md` in your bot's folder in `~/.orca/bots/`, for example `~/.orca/bots/medusa/SOUL.md`.)

For Medusa, use `personas/medusa/soul.md`.

---

## Troubleshooting

**Nothing appears after installing.**
Click the Hammerspoon icon in the menu bar → **Reload Config**. Then check the top-right corner of your main screen. Still nothing? Press **⌃ ⌥ M**, in case it's hidden. If there's no hammer icon at all, open Hammerspoon from Applications.

**Hotkeys or dictation don't work.**
Hammerspoon needs Accessibility permission: **System Settings → Privacy & Security → Accessibility**, turn on **Hammerspoon**. If it's already on, turn it off and on again, then quit and reopen Hammerspoon.

**"Couldn't find my Home chat. Is Orca open?"**
Familiar sends your questions to your bot's Home Chat. Check that Orca is open, and that `orca_bot` in your persona.json matches your bot's name exactly (capitals and spaces count). To fix the name, run the install again with `--bot "Exact Name"`.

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
INSTALL-WITH-ORCA.md  instructions an Orca bot follows to install Familiar for you
LICENSE          MIT
```

Settings like position and "bubbles off" are saved per persona id, so two familiars never overwrite each other. Testing a change without touching your real setup: `bash install.sh personas/medusa --target "$(mktemp -d)"`, or run all the checks with `bash tests/run.sh`.

## License

Familiar is released under the [MIT License](LICENSE), including the Medusa character art and animations. Copyright (c) 2026 Abeer Minhas.
