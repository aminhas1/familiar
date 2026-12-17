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
- The installer checks for Hammerspoon and Orca and tells you what's missing. If you already had a Hammerspoon setup, it saves a backup first.

Medusa appears in the top-right corner of your screen. Drag her wherever you like; she remembers.

## Using it

- **Click** the face for the dropdown. Click any row to open that chat in Orca.
- **Type in the ask box** and press Return to send a message to your bot's Home chat. The answer shows up in Orca.
- **Status dot:** red with a number = that many things need you. Green = new results since you last opened the dropdown.
- **Speech bubbles** pop up now and then, and when something new happens. Click a bubble to open what it's about. Familiar stays quiet while Orca is the app in front, since you're already looking.

### Hotkeys

| Keys | What it does |
|---|---|
| ⌃ ⌥ Space (Control + Option + Space) | Open the ask box and start dictation. Talk, then pause: it sends when you stop. |
| ⌃ ⌥ M | Hide or show your familiar. |
| ⌃ ⌥ B | Speech bubbles on or off. |

You can change these in your persona's `persona.json`.

---

## Make your own familiar

A familiar is just a folder: a personality, some bubble lines and a few pictures. Start by copying the template:

```bash
cd ~/Downloads/familiar
cp -R personas/_template personas/pip      # use your character's name instead of "pip"
open personas/pip
```

### (a) Personality: let Claude interview you

Open a new chat with Claude and paste this whole prompt. Answer its questions, and it hands you the two files you need.

````text
You're helping me create a character for "Familiar", a small animated companion that sits on my Mac desktop and is also the personality of my AI work assistant (an Orca bot). It shows me what needs my attention, tells me when work finishes, and pops up the odd short speech bubble.

Interview me to design the character. Ask one question at a time, wait for my answer, and keep it to about 8 questions. Cover:
- what (or who) the character is: creature, object, myth, robot, anything
- their attitude and sense of humour, and what they'd never say
- how they talk: short or chatty, formal or casual, any catchphrases or running jokes
- how they should sound when something needs me, when work finishes, and when nothing is happening
- what they should do when the work is serious (the jokes should step back)
- a name

Then write two things.

1. soul.md: a Markdown file in this exact shape, written in the first person as the character:
   # <Name>
   One opening paragraph: "I'm your bot in Orca. I keep your work moving, tell you what needs you, and report back in my Home chat. I also live on your desktop as a small floating face with speech bubbles."
   ## Who I am   (2-3 sentences, then 4-6 bullet traits)
   ## How I talk   (4-6 bullets; include "I never trade accuracy or usefulness for personality.")
   ## How I work   (keep these four bullets as they are: answer in my Home chat unless told otherwise; when something needs a decision, say what it is, what I'd pick and why, in a few lines; when I finish, say what I did, what I found and what's left; if unsure, ask one clear question instead of guessing)
   ## Running jokes   (optional, plus 4-5 example lines showing the tone)
   Don't mention any real people, companies or clients.

2. lines.txt: 40 speech-bubble lines in the character's voice, each under 60 characters, grouped under these headers exactly:
   [idle]          16 lines for when nothing is happening
   [needs you]      8 lines for when something is waiting on me
   [new result]     8 lines for when a new result arrives
   [done]           8 lines for when a piece of work finishes
   One line per bubble, no numbering, no quote marks. Don't mention real people, companies or clients.

Put each file in its own code block so I can copy it.
````

Paste the results into `personas/pip/soul.md` and `personas/pip/lines.txt`, replacing what's there.

### (b) Look: an avatar and three animations in Higgsfield

You need one picture and, optionally, three short looping animations:

| File | What | Size |
|---|---|---|
| `avatar.png` | The character's face, centred, plain or dark background | Square, 512 × 512 |
| `anim/idle.webp` | Calm: blinking, breathing, a small head tilt. Shown most of the time. | Square, 256 × 256, 3–5 s loop |
| `anim/busy.webp` | Working: reading, typing, thinking, eyes moving. Shown while work runs. | same |
| `anim/alert.webp` | Attention: looks at you, raises eyebrows, waves. Shown when something needs you. | same |

The face shows in a small circle (64 points), so keep the face big and centred, with nothing important near the corners.

**1. Make the avatar.** In Higgsfield, create an **Image**. Set the aspect ratio to **1:1**. Describe your character as a head-and-shoulders portrait, looking at the camera, centred, simple background, for example: *"head-and-shoulders portrait of a small grumpy moth wizard, looking at the camera, centred, soft studio light, dark plain background, illustrated style"*. Generate a few, pick the best, and download it. Save it as `avatar.png` in your persona folder.

**2. Make the three animations.** In Higgsfield, create a **Video** from your avatar image (image-to-video), aspect ratio **1:1**, the shortest length offered (about 5 seconds). One video per mood, for example:
- idle: *"the character blinks slowly and breathes, tiny head movement, camera completely still"*
- busy: *"the character looks down and reads intently, eyes moving, camera completely still"*
- alert: *"the character looks straight at the camera and raises their eyebrows, camera completely still"*

**Loop tips:**
- Always say **"camera completely still"**. A moving camera never loops cleanly.
- If the model lets you set a **start frame and an end frame**, use your avatar for **both**. The animation then starts and ends on the same picture and loops seamlessly.
- Ask for **small movements**. Big gestures make an obvious jump when the loop restarts.
- Keep the background plain and the same in all three, so switching moods doesn't flash.

Download each video (MP4) and name them `idle.mp4`, `busy.mp4` and `alert.mp4`.

**3. Convert to webp.** Familiar plays animated webp files. You need **ffmpeg** (install it once with `brew install ffmpeg`; if you don't have Homebrew, see https://brew.sh). In Terminal, go to where the MP4s are and run:

```bash
for m in idle busy alert; do ffmpeg -y -i $m.mp4 -vf "crop='min(iw,ih)':'min(iw,ih)',scale=256:256:flags=lanczos,fps=15" -loop 0 -an -c:v libwebp -quality 70 $m.webp; done
```

That crops each video to a square, shrinks it to 256 × 256 at 15 frames a second, and saves a looping webp. Aim for under about 1 MB each; lower `-quality` (for example to 55) if they're bigger. Move the three `.webp` files into `personas/pip/anim/`.

If ffmpeg says `Unknown encoder 'libwebp'`, your copy was built without webp. Install the webp tools with `brew install webp`, then use this instead (it goes via still frames):

```bash
for m in idle busy alert; do mkdir -p f_$m && ffmpeg -y -i $m.mp4 -vf "crop='min(iw,ih)':'min(iw,ih)',scale=256:256:flags=lanczos,fps=15" f_$m/%04d.png && img2webp -loop 0 -d 67 -lossy -q 70 f_$m/*.png -o $m.webp && rm -r f_$m; done
```

No animations yet? That's fine: Familiar shows `avatar.png` as a still picture until you add them.

### (c) Put it together and install

1. Open `personas/pip/persona.json` in TextEdit (right-click → Open With → TextEdit) and change the three lines marked **CHANGE ME**:
   - `"id"`: short, lowercase, no spaces, like `"pip"`
   - `"name"`: what the widget shows, like `"Pip"`
   - `"orca_bot"`: your Orca bot's exact name
   
   While you're there, change the `"phrases"` to your character's voice, and the `"colors"` if you like. `personas/_template/README.md` explains every setting.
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
Press **⌃ ⌥ M** twice (hide, then show). If it's off the edge after you unplugged a monitor, drag it back, or reinstall, which keeps everything else.

**Too chatty.** Press **⌃ ⌥ B** to turn bubbles off. Press it again to bring them back.

**The ✕ in the dropdown** hides your familiar. Bring it back with **⌃ ⌥ M**.

## Uninstall

```bash
cd ~/Downloads/familiar
bash uninstall.sh
```

This puts back the Hammerspoon setup you had before installing (if any) and removes Familiar's files. Then click the Hammerspoon icon → **Reload Config**, or quit Hammerspoon.

---

## For the curious: how it's built

```
core/            the shared engine (you shouldn't need to edit this)
  familiar.lua   the face, dot, dropdown, bubbles and hotkeys (Hammerspoon)
  status.py      reads Orca through the orca command and builds the dropdown
personas/
  medusa/        the starter character
  _template/     a blank character to copy
install.sh       copies core + one persona into ~/.hammerspoon/familiar and writes init.lua
uninstall.sh     undoes that
```

Settings like position and "bubbles off" are saved per persona id, so two familiars never overwrite each other. Testing a change without touching your real setup: `bash install.sh personas/medusa --target "$(mktemp -d)"`.
