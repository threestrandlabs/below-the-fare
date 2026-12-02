# Below the Fare: design plan (from James's doc, Dec 2 2026)

Below the Fare: Roguelite Game Design Plan
Dec 2, 2026 · @James
Concept
A turn-based exploration roguelite where Ren, a delivery rider short on rent, takes one odd job too many and finds a city under the city. Below the Fare is a working title, and the names and details here are proposals to change.
The player should feel curious, not cornered. These rules protect that:
No timers. The world moves only when the player does.
Show consequences first. Enemy moves, costs and likely rewards are visible before choosing.
Free undo within a turn, until something new is revealed.
Leaving is always allowed. Heading home keeps story items and most earnings.
Rent is story, not a countdown. Missing it changes scenes and dialogue, never ends the game.
Few choices at once. Two to four options per decision.
Storyboard
The story goes down in three acts, from money trouble, to a hidden economy, to the machine that runs both.
Scene
 | What the player sees
 | What happens
 | What it sets up
 | 1. Overdue
 | Cramped flat at night, a rent notice on the fridge
 | Ren counts coins and accepts a late delivery
 | Home base and money
 | 2. The city
 | Rain, neon signs, food stalls, shuttered shops
 | Tutorial jobs: deliver, bargain, avoid a debt collector
 | Movement and encounters
 | 3. The wrong address
 | A parcel for a floor the lift does not list
 | The lift goes down
 | First twist
 | 4. The Undermarket
 | Lantern-lit tunnels, traders who deal in favours and memories
 | Ren learns the pay is far better below
 | Factions and trading
 | 5. The ledger
 | A wall of names, including Ren's neighbours
 | Debts above are being collected below
 | Personal stakes
 | 6. The sealed line
 | An abandoned train platform with humming cables
 | A broken drone, Pip, asks for help and joins
 | Companion, shift to sci-fi
 | 7. The Engine
 | White halls, floating data, a copy of the city in miniature
 | An AI sets prices, rents and luck for everyone above
 | The truth
 | 8. The choice
 | The core, with the city visible on every wall
 | Shut it down, rewrite it, or run it
 | Three endings
 | Act 1, Surface (scenes 1–3) is grounded and warm. Act 2, Underground (4–5) is strange and folkloric. Act 3, The Engine (6–8) is clean and unsettling. Small hints of Act 3 appear early, such as a billboard that knows Ren's name.
Gameplay
Each run is one night out of about 20–30 minutes: explore, earn, learn something, come home.
Prepare at the flat: pick a job and pack three items.
Explore a district grid one tile per step, with fog hiding what is ahead.
Encounter people, hazards, shops and secrets.
Decide at each district exit: go deeper or head home.
Return: pay bills, upgrade the flat, talk to neighbours, unlock new routes.
Turn-based encounters. Ren is not a soldier, so most conflicts can be talked down, sneaked past or fought. Each turn gives 3 action points to spend on skill cards, such as Haggle, Dodge, Distract or Swing Helmet. Opponents show their next move. Health is called Composure.
Exploration. District layouts are shuffled each run, with hand-made story rooms placed inside them. Clues go into a notebook that stays between runs and opens shortcuts.
Progression
Kept between runs
 | Lost at the end of a run
 | Notebook clues and map shortcuts
 | Temporary buffs
 | Flat upgrades and friendships
 | Unused consumables
 | Unlocked skill cards
 | Part of the night's cash, only if Composure hits zero
 | Two ways to explore were considered. A branching node map is quicker to build but feels like picking from a menu. A tile grid takes more work but delivers the sense of exploring, so this plan uses the grid.
Look and feel
Use a 2D ink comic noir style on an isometric map: bold outlines, heavy shadows and one accent colour per layer so the descent is felt.
Still character portraits with a few expressions, instead of full animation.
Simple map tokens that slide from tile to tile.
Story scenes shown as comic panels that appear one at a time.
Fog drawn as ink wash that clears as Ren moves.
Layer
 | Colours
 | Sound
 | Feel
 | Surface
 | Black ink, grey wash, orange accent
 | Lo-fi beats, traffic, rain
 | Tired but homely
 | Underground
 | Black ink, deep shadow, green accent
 | Hand drums, dripping water, murmurs
 | Mysterious
 | Engine
 | Stark white, thin lines, cyan accent
 | Soft synth, low hum
 | Calm and wrong
 | Screen layout during play:
+--------------------------------------------------+
| Composure 8/10      $42       Night 3            |
+--------------------------------------+-----------+
|                                      | Notebook  |
|        isometric district map        | Bag (3)   |
|        with fog around Ren           | Go home   |
|                                      |           |
+--------------------------------------+-----------+
| [Haggle 1] [Dodge 1] [Distract 2]    | End turn  |
+--------------------------------------------------+
Text is short and large, with one speaker at a time.
Hovering or tapping a card previews its result on the target.
Quiet spots such as a noodle stall or a rooftop let the player rest and hear stories.
Godot build plan
Build a small playable Act 1 first, using Godot 4 and GDScript. Durations are rough estimates for one person working part-time with AI help.
Phase
 | Build
 | Done when
 | Estimate
 | 1. Movement
 | Grid movement, fog, one district with placeholder art
 | Walking around feels good
 | 2 weeks
 | 2. Encounters
 | Turn system, action points, 6 cards, 3 opponents, undo
 | A fight and a talk-down both work
 | 3 weeks
 | 3. Run loop
 | Flat, jobs, money, save and load
 | A full night can be played and repeated
 | 3 weeks
 | 4. Act 1 slice
 | Scenes 1–3, shuffled districts, first art and sound
 | Five testers play without help
 | 4–6 weeks
 | 5. Acts 2 and 3
 | New layers, companion, endings
 | All endings reachable
 | Plan after phase 4
 | Project structure
Scenes: Main, Home, District, Encounter, DialogueBox, HUD
Map: TileMapLayer for floors and walls, AStarGrid2D for pathfinding
Content: cards, opponents, items and jobs as custom Resource files, so new ones need no new code
Global scripts (autoloads): GameState, SaveManager, AudioManager
Working with AI. Ask for one system at a time, state the Godot version, and test each before moving on. Keep game rules separate from visuals so they are easy to check.
Open decisions
These choices would change the build, so settle them before phase 1.
☐ Platform: desktop, mobile or browser? This plan assumes desktop first.
☐ City: a fictional city, or one inspired by Singapore?
☐ Combat: skill cards as proposed, or simple fixed actions?
☐ Art source: your own ink drawings, bought asset packs or AI-assisted?
☐ Tone of the ending: hopeful, bittersweet or open?
