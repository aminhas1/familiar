# Installing Familiar: instructions for an Orca bot

You are an Orca bot. Your owner pasted a link to this repo and asked you to install Familiar for them. These instructions are for you, not for them. Familiar is a small animated face on their Mac desktop that shows what you (their bot) are doing and sends their questions to your Home chat. The person may not be technical: explain every step in plain words, one step at a time.

## Rules

- **Ask before installing anything**, and before running `install.sh`. Say what it will do in one or two sentences, then wait for a yes.
- **Never use `sudo`.** Nothing here needs it.
- **Don't touch an existing Hammerspoon setup yourself.** `install.sh` backs up `~/.hammerspoon/init.lua` before it changes anything, and `uninstall.sh` restores it. Don't edit, move or delete other files in `~/.hammerspoon/`.
- **Don't clone into your own bot folder** (`~/.orca/bots/<you>/`). Use `~/familiar-kit` or another folder outside it. If your own rules say installs and code work go to a worker, hand the clone and install to a worker with these instructions.
- **Before creating any automation, run `orca automations trigger-options --bot "<your exact name>"`** and use only triggers it lists as available.
- Only a person can click macOS permission prompts. Tell them exactly what they'll see and what to click.
- When you finish, report in plain words what you did, where things are, and how to undo it (`bash ~/familiar-kit/uninstall.sh`).

## Steps

### 1. Confirm your own exact name

Run `orca bot list` and find yourself. Your exact name, with the same capitals and spaces, is the `--bot` value below. If it doesn't match exactly, the ask box can't find your Home chat. Also find your bot folder in `~/.orca/bots/` (for a bot named Medusa it's `~/.orca/bots/medusa`).

### 2. Check this is a Mac

Run `sw_vers`. Familiar only works on macOS. If this isn't a Mac, tell the person and stop.

### 3. Check Hammerspoon

Hammerspoon is the free app that draws Familiar on the screen. It's installed if `/Applications/Hammerspoon.app` or `~/Applications/Hammerspoon.app` exists.

If it's missing:
- If Homebrew is installed (`command -v brew` finds it), offer: *"I can install Hammerspoon, a free app Familiar needs, with Homebrew. OK?"* On yes, run `brew install --cask hammerspoon`.
- Otherwise, give them the link: **https://www.hammerspoon.org**. Tell them: click **Download**, open the downloaded zip, and drag **Hammerspoon** into **Applications**. Wait until they say it's done, then check again.

### 4. Get the Familiar files

Ask first, then:

```bash
git clone https://github.com/aminhas1/familiar.git ~/familiar-kit
```

If `~/familiar-kit` already exists, run `git -C ~/familiar-kit pull` instead. If `git` isn't available (macOS may offer to install developer tools; that's fine to accept, but ask the person first), download `https://github.com/aminhas1/familiar/archive/refs/heads/main.zip`, unzip it, and use that folder.

### 5. Install, with Medusa as the starter

Ask first, then run from the repo folder, with your exact name and your bot folder:

```bash
cd ~/familiar-kit
bash install.sh personas/medusa --bot "<your exact name>" --tasks-file ~/.orca/bots/<your folder>/tasks.json
```

It checks for Hammerspoon and Orca, copies Familiar into `~/.hammerspoon/familiar`, backs up any existing `~/.hammerspoon/init.lua`, and makes a launcher app (`~/Applications/Medusa.app`). Read its output. If it prints a ✗ line, explain the problem to the person in plain words and fix it with them. Don't add `--force` unless they ask.

The tasks file is the shared task list: you can add tasks for your owner there (the README's "Tasks" section explains the file format and the rules).

### 6. Open Hammerspoon and get past the Accessibility prompt

Run `open -a Hammerspoon`. Then tell the person, in plain words:

> A hammer icon appears in your menu bar (top right). macOS may ask whether Hammerspoon can *"control this computer using accessibility features."* That's what lets Familiar use keyboard shortcuts and dictation. Click **Open System Settings**, then turn on the switch next to **Hammerspoon**. If you missed it: **System Settings → Privacy & Security → Accessibility**, turn on **Hammerspoon**. Then click the hammer icon and choose **Reload Config**.

Wait for them to say it's done.

### 7. Check they can see it

Ask them to press **Control + Option + M**, or open the new **Medusa** app (Spotlight: type *Medusa*). Medusa should appear in the top-right corner of the screen. Ask them to confirm they see her, then to click her face: a dropdown should list what's waiting on them. If nothing shows, go through the README's "Troubleshooting" section with them. Remind them that Orca must stay open for the dropdown and ask box to work.

### 8. Offer more, one at a time, only if they want

Ask about each in turn. Skip any they decline.

1. **Make their own familiar.** Run the personality interview from the README ("Make your own familiar" → "(a) Personality") with them right here in the chat: ask its questions one at a time, then write `soul.md`, `lines.txt` and the `phrases` into a copy of the template (`cp -R personas/_template personas/<id>`, and set `id`, `name` and `orca_bot` in its `persona.json`). Help with the look using `docs/make-your-look.md`. Then reinstall with `bash install.sh personas/<id> --bot "<your exact name>" --tasks-file <same path as before>` and have them reload Hammerspoon. Offer to use the new `soul.md` as your own SOUL.md too, so you and the face sound alike.
2. **Connect their tools.** Follow the README's "Make your bot useful" → "Connect your tools": show Connect cards for what's missing (`orca bot connectors --offer google`, and so on).
3. **Daily reviews and role extras.** Before creating any automation, run `orca automations trigger-options --bot "<your exact name>"` to see which triggers you can use. The after-call review starts on Granola's "Notes for" email: `--on 'gmail.new_email from=notifications@mail.granola.ai subject="Notes for"'`. That needs Google connected in Orca on this computer; if `gmail.new_email` isn't listed, offer the Google Connect card (`orca bot connectors --offer google`) and set it up once they've connected. The rest run on schedules. Ask their role, then offer the README's three daily reviews and the extras for that role, one at a time, and set up each one they want as an automation. Use their real tasks file path in the end-of-day review.

### 9. Report

Tell them, in plain words: what you installed and where (`~/familiar-kit`, `~/.hammerspoon/familiar`, `~/Applications/<Name>.app`, the tasks file), the hotkeys (Control + Option + Space to ask, Control + Option + M to hide or show, Control + Option + T for tasks), and how to undo everything:

```bash
cd ~/familiar-kit
bash uninstall.sh
```

That puts back the Hammerspoon setup they had before, and removes Familiar's files and the launcher app.
