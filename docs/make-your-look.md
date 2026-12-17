# Make your familiar's look

Every familiar shares one art style, so yours sits next to Medusa like it came from the same sketchbook. You fill in the blanks about **who** your character is. The **style block** stays exactly as written.

## 1. Fill in your character

Replace each `[...]`. Keep answers short; a few words each.

| Blank | What to write | Medusa's answers |
|---|---|---|
| `[CHARACTER]` | Who or what they are | an ancient Greek gorgon |
| `[HAIR_OR_HEAD]` | Hair, hat, horns, ears, leaves… | wavy dark-green hair with four snakes curling out of it |
| `[EXPRESSION]` | Their face, in one mood | deadpan, half-lidded eyes, flat little mouth |
| `[SIDEKICKS]` | Small cheerful creatures or objects that hang around them (optional, but it's the house signature) | four tiny smiling snakes with dot eyes |
| `[OUTFIT]` | What's visible at the shoulders | a dark draped toga with a round green brooch |
| `[MAIN_COLOR]` | One main color family | muted sage and olive green |
| `[ACCENT]` | One small accent detail | a little "!" spark mark near the top |

**The house rule:** the main character is unimpressed; the sidekicks are delighted. That contrast is the whole vibe.

## 2. The avatar prompt (Higgsfield image, or Claude-made SVG)

Copy this, with your blanks filled in:

```
Cute flat vector sticker portrait of [CHARACTER], head and shoulders, centered.
[HAIR_OR_HEAD]. [OUTFIT].
Expression: [EXPRESSION] — calm, dry, mildly unimpressed.
Around them: [SIDEKICKS], drawn very simple, each with two dot eyes and a tiny happy smile, clearly much more cheerful than the main character.
Accent: [ACCENT].

STYLE (keep exactly): chibi proportions with a large head; thick, even, dark outlines;
flat colors with only one soft shade per color, no gradients, no texture;
a mostly single color family of [MAIN_COLOR] in 3 to 4 muted tones plus near-black;
tiny face: small dot or half-lidded eyes, a short line for a mouth, no nose detail;
smooth rounded shapes; sticker / app-icon look;
dark charcoal (#1c1c1c) rounded-square background filling the frame;
no text, no watermark, no extra characters, no realistic detail.
Square, 1024x1024.
```

Make 4 to 8 tries and keep the one whose face reads clearly at small size. It will be shown about 64 pixels wide.

## 3. The three animations (Higgsfield video, from your avatar image)

Start each one from your chosen avatar image so the character stays the same. Keep the camera still, the background the same, and loop it.

- **idle.webp**: `Subtle idle loop. The character blinks slowly once and stays deadpan. The [SIDEKICKS] sway and bob gently, happily. Camera locked, background unchanged, seamless loop, 3 to 4 seconds.`
- **busy.webp**: `Working loop. The character looks down and to the side, concentrating, eyes narrowed. The [SIDEKICKS] bounce eagerly as if helping. Camera locked, background unchanged, seamless loop, 3 seconds.`
- **alert.webp**: `Alert loop. The character's eyes open a little wider and look straight at the viewer. The [SIDEKICKS] perk up together, and the [ACCENT] pulses. Camera locked, background unchanged, seamless loop, 2 to 3 seconds.`

Tips: short loops look better than long ones. If the first and last frames don't match, ask for "the last frame matches the first frame". Then convert each video to webp (see [the commands in the README](../README.md#convert-the-animations-to-webp)) and keep each one under about 1 MB.

## 4. No Higgsfield? Ask Claude

Paste your filled-in table and say: *"Draw this character as a single SVG in the style block below, 512x512, then make two variants with different expressions."* Claude's SVGs work as a static avatar. Familiar uses the avatar when no animations are present.

Save the one you like as `avatar.svg`, then turn it into the `avatar.png` Familiar needs. In Terminal, in the folder with the SVG:

```bash
qlmanage -t -s 512 -o . avatar.svg && mv avatar.svg.png avatar.png
```

## 5. Put it in

Save `avatar.png` (square, 512 or bigger) and the three webp files (in `anim/`) into your copy of `personas/_template/`. Set your colors in `persona.json` to match `[MAIN_COLOR]`, then run `install.sh` (see the README).
