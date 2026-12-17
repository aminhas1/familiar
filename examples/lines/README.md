# Example bubble lines

Three finished `lines.txt` files in different tones, so you can start from one instead of a blank page. Every group the engine uses is filled in.

| File | Tone | Sounds like |
|---|---|---|
| `cozy.txt` | Cozy and encouraging | "Tea break? I'll keep an eye on things." |
| `calm.txt` | Calm and gentle | "Breathe in. Breathe out." |
| `playful.txt` | Bubbly and playful | "Boop! Just saying hi." |

(Medusa's dry, sarcastic lines are in `personas/medusa/lines.txt`. That tone is just Medusa's; your familiar can sound however you like.)

To use one: copy it over your persona's lines file, then make it yours.

```bash
cp examples/lines/cozy.txt personas/pip/lines.txt
```

## Matching phrases for persona.json

The `"phrases"` block in `persona.json` holds the fixed text in the dropdown, the tasks panel and alerts. Here's a matching set for each tone. Paste one over the `"phrases"` values in your `persona.json` (the `_` notes there say when each appears).

**Cozy**

```json
"phrases": {
  "loading": "Just a moment, getting cozy…",
  "mood_needs_you": "Something could use you, whenever you're ready.",
  "mood_new": "Something new arrived for you!",
  "mood_running": "Work is humming along nicely.",
  "mood_idle": "All calm and cozy.",
  "empty_needs_you": "Nothing needs you. Enjoy the quiet.",
  "ask_placeholder": "Ask me anything… (press Fn twice to talk)",
  "ask_sent": "Got it! I'll answer in my Home chat.",
  "bubbles_off": "Bubbles off. I'll be right here.",
  "bubbles_on": "Hello again! Bubbles are back.",
  "no_home_chat": "I couldn't find my Home chat. Is Orca open?",
  "tasks_morning": "Good morning! Today's list:",
  "tasks_empty": "Nothing for today. Lovely.",
  "tasks_add_placeholder": "Add something for today…",
  "tasks_pick": "Pick a task and I'll show you the details.",
  "tasks_big_hint": "All your tasks, nice and tidy. Change dates, move groups, add notes."
}
```

**Calm**

```json
"phrases": {
  "loading": "One moment…",
  "mood_needs_you": "Something is waiting for you.",
  "mood_new": "Something new has arrived.",
  "mood_running": "Work is moving along.",
  "mood_idle": "All is still.",
  "empty_needs_you": "Nothing needs you right now.",
  "ask_placeholder": "Ask me… (press Fn twice to talk)",
  "ask_sent": "Sent. I'll answer in my Home chat.",
  "bubbles_off": "Bubbles off. I'll stay quiet.",
  "bubbles_on": "Bubbles are back on.",
  "no_home_chat": "I couldn't find my Home chat. Is Orca open?",
  "tasks_morning": "Today, gently:",
  "tasks_empty": "Nothing for today.",
  "tasks_add_placeholder": "Add a task for today…",
  "tasks_pick": "Choose a task to see it in full.",
  "tasks_big_hint": "Every task and its details, in one quiet place."
}
```

**Playful**

```json
"phrases": {
  "loading": "Loading! Bzzzt…",
  "mood_needs_you": "Psst! Something needs you!",
  "mood_new": "Ooh, new stuff!",
  "mood_running": "Busy busy busy!",
  "mood_idle": "All quiet. Wheee.",
  "empty_needs_you": "Nothing needs you! Happy dance!",
  "ask_placeholder": "Ask me stuff! (press Fn twice to talk)",
  "ask_sent": "Zoom! Sent. I'll answer in my Home chat.",
  "bubbles_off": "Bubbles off. Shhh!",
  "bubbles_on": "I'm back! Did you miss me?",
  "no_home_chat": "Uh-oh, I can't find my Home chat. Is Orca open?",
  "tasks_morning": "Today's adventures:",
  "tasks_empty": "Nothing today! Free time!",
  "tasks_add_placeholder": "Add a thing for today!",
  "tasks_pick": "Pick a task! Any task!",
  "tasks_big_hint": "All the tasks! Change dates, move groups, scribble notes."
}
```
