# Testing Forever Controller Tweaks in game

The specs (see [CONTRIBUTING.md](../CONTRIBUTING.md)) cover the logic. This checklist covers what only the game can show. Run the parts your change touches. Run all of them before a release.

## Setup

1. Link or copy `ForeverControllerTweaks/` and its four `ForeverControllerTweaks_*` module folders into `_forever_/Interface/AddOns/`. **Restart the game completely** after adding new files.
2. Turn on **Enable Gamepad UI (Beta)**, and turn off any other addon that writes the controller config.
3. In chat:
   - `/fct selftest`
   - `/console taintLog 2`
   - `/console scriptErrors 1`
4. When you finish, `/reload`, then check `Logs/taint.log`. **No line may name ForeverControllerTweaks.**

**Every part must also show:** no Lua error, no "Blizzard blocked …" chat line from the addon, and no "blocked from an action" popup.

## A. Layout, glyphs, combat

1. Choose **Left = bars, Right = targeting**, in the first-start guide or with `/fct preset split`.
2. Each hold opens the right thing:

   | Hold | Opens |
   |---|---|
   | L2 | left bar |
   | L1 | right bar |
   | L1+L2 | bottom bar |
   | R1 | friendly targeting |
   | R2 | hostile targeting |
   | R1+R2 | shortcuts |

   Cast a spell from two different bars.
3. **Glyphs:**
   - under the bars, L1 shows for the right bar and L2 + L1 for the bottom bar;
   - the on-screen hints show R1 as friendly and R2 as hostile;
   - the right targeting marker is split, green on top and red below;
   - nothing flashes for a frame.
4. With bags or talents open, L1/R1 switch tabs as normal.
5. **Open the settings, then start combat.** The window closes. During the fight L1 still opens the right bar and R2 still targets enemies. After combat, the addon offers to resume.

## B. Opening and navigation

Use only the controller for this part, except where a step names Options.

1. **Shortcut:** hold L2 + R2 and press Create (PlayStation) or View (Xbox). The settings open on **Bindings**. The same press closes them. Create or View alone, without the triggers, still does what the game does.
2. **Minimap button** and the minimap **AddOns** menu open the settings. Hide the minimap button from More, and show it again.
3. **Options → AddOns → Forever Controller Tweaks** (with the mouse: the pad can't reach this page's button):
   - **Open Controller Tweaks** opens the settings, and Options goes invisible underneath. Close the settings: Options is visible and usable again;
   - type in Options' search box: no "blocked" message or popup names this addon;
   - from the Game Menu, Log Out (then cancel) and Return to Game still work;
   - `/reload`, then check `Logs/taint.log`: no line names this addon.
4. **Navigation:** the D-pad moves the focus everywhere, and holding it repeats. The sticks don't move it. L1/R1 switch Bindings → Touch → Keyboard → Rings → Rotations → Tweaks → Settings and back. Every footer lists working buttons.
5. **Look:** every window, dialog, tooltip and footer matches the game's own windows. At UI scale 1.15 and at 1280×800, nothing is cut off.

## C. Bindings and the picker

1. **Rows:** the focused row draws a gold line to its button on the drawing. "Page 1 of 3" shows in the header, and L2/R2 switch pages.
2. **Picker:**
   - L1/R1 switch categories, L2/R2 page, Circle closes;
   - a greyed entry explains itself when selected;
   - assign a spell, an item, a mount, a toy, your own macro, and the game actions Bags, Map, Target nearest enemy and Extra action;
   - each one shows on the crossbar and works;
   - Square clears a cell, and Triangle undoes the clear.
3. **Any button, any bar:** put a spell on a D-pad cell of the left bar, Jump on a D-pad cell of the right bar and Interact on a face cell of the bottom bar. Then:
   - each fires from its bar;
   - the moved spell shows its cooldown, range, mana and proc glow, its tooltip, and works with a mouse click;
   - Interact works on an NPC, and holding it on a corpse loots;
   - Jump works, and holding it in water swims up;
   - after opening and closing your bags, all three still work.
4. **Interact notice:** moving Interact shows a one-time notice about the world prompts. The prompts keep the game's default button. Options → Accessibility → Interact Key Icons → None hides them.
5. **Spell ranks:** a spell with several ranks opens its ranks page. Assign **Highest Rank**, learn a new rank (or use a character who can), and the cell casts the new rank. Assign a fixed low rank: it stays.
6. **AddOns:** with another addon that registers key bindings (for example WellMet), assign one of them from the **AddOns** category, and it works from the controller.
7. **Hidden slots:** with a keyboard, show action bars 6–8. Moved actions sit in slots 145–180 and use only slots that were empty. Clearing a cell frees its slot.
8. **Macros:**
   - `FCT:` macros exist;
   - a macro you create named `FCT:test` survives everything below;
   - on a second character, assign Bags, then log back: both characters' actions still work.

## D. Touch bars

1. Touch bars are off on a new character. In the **Touch** tab, turn them on.
2. Set 6 buttons per bar, change the size, spacing, distance from the edge, up / down and opacity. The preview and the real bars follow each change.
3. Assign a spell and an item to touch buttons. Click them with the mouse (or tap them over Steam Link): they fire, and show cooldowns and range like native slots.
4. Show: **In combat** shows the bars only in combat. **Gamepad UI** hides them when the Gamepad UI is off. **Never** hides them.
5. The bars work in combat, and settings changes are refused in combat with a chat line.

## E. Lifecycle

1. `/reload` in combat. After login, a chat line says the controller config was cleaned up, and the holds work.
2. Turn the Gamepad UI off. Glyphs and bumpers go native. Turn it back on: the layout returns.
3. Unplug and replug the controller: the layout returns.
4. `/fct release`: the addon's slots on keyboard bars 6–8 are empty and the `FCT:` macros are gone. Your own macros and slots stay.
5. Disable the addon and restart. The controller is fully native, and `WTF/GamePadConfig_Addons.json` has no entry from the addon.

## F. Controller type and setup

1. `/fct family reset`, then log in again (or `/fct setup`): the four controller type cards show. On Steam Link, Xbox is marked Suggested.
2. Pick **Not now**, `/reload`: the guide doesn't ask again for this controller.
3. Pick **Xbox**: glyphs and drawing switch to Xbox. `/fct family reset` puts it back.
4. Run `/fct detect` and do every step. It asks before it starts, because it needs a keyboard or mouse.
5. Skip a step with Space. Press one button twice: the message names the step that already uses it. Use Backspace once. Save with Enter.
6. Finish with a glyph style, then choose a layout. Part A steps 2–3 still pass.
7. Reset detection: the pad behaves as before.

## G. Other controllers

Repeat part A, steps 1–3, and part C, step 3, on every controller you have: Xbox, a Steam Input pad over Steam Link, Switch Pro, a pad with paddles, Steam Deck. Note in your report which controllers you used, with the lines `/fct selftest` prints.

## H. Rings

1. Build a ring of 8 slots and put **Open ring** on a face cell and on a D-pad cell. A new ring aims with the **Right** stick.
2. The ring looks like the game's own radial menu: the wheel only, no title or band.
3. **Show: Toggle.**
   - Press the button: the ring opens. Flick the stick to a slot and let the stick go: it fires and the ring closes.
   - Open it, aim, press **Cross**: it fires.
   - Open it and let go of the button with the stick centred: the ring stays open. Circle, a stick press or the button again closes it, and nothing fires.
4. **Show: Hold.** The ring shows only while the button is held. Let go while aiming: it fires. Let go with nothing aimed: it closes and nothing fires.
5. Let go of the button and the stick at the same moment: the slot fires once.
6. Aim at every diagonal in turn. No direction sticks, and the next open starts clean.
7. **Stale pick:** push the stick to a slot first, then press the ring's button. That slot isn't lit and doesn't fire. Centre the stick or move it to another slot, and that one works.
8. Repeat 3 and 4 in combat. After a ring closes, the aiming stick doesn't walk you or turn the camera until it's centred.
9. **Style: Compact.** Set a ring to Compact in the tab: the preview and the ring in game look like the game's radial flyout (a paladin's aura picker): the round base, the icons in round slots and an empty socket where a slot is empty, no names. Aiming lights the slot, turns the indicator towards it and points the arrow at it.
   - Open it from a face cell and from a D-pad cell, each on two layers (no modifier and a modifier, say L2 + R1). It opens centred on that crossbar button, with the ring's icon in the middle and the layer's modifier glyphs under it (none on the base layer). Known gap: a ring on a face cell's base layer opens in the middle of the screen.
   - Change the UI scale and open it again: still on the button. Each slot points the same way as in Full.
   - Try it with Show Toggle and with Hold, out of combat and in combat.
   - Open it from a touch button and click a slot with the mouse: the slot under the pointer fires.
   - In combat, open a Compact ring, close it, then open a Full ring (and back): each ring's slots click where they're drawn.
10. `/fct ringlog` prints the last ring events.
11. **Mounts.** Put a mount from the Mounts category, a class mount from your spells (a paladin's warhorse) and **Random favorite mount** in a ring. Standing still, outdoors and out of combat, use each one: the cast bar fills and you mount. Use the same slot again: you get off. Try it with the stick let go, with the button let go and from a touch button. Then use a shapeshift or another spell without ranks and a lower rank of a ranked spell: each casts as before.
12. **Cooldown on the closed ring.** Set Middle to **Use last**. Use a spell with a cooldown from the ring, then a potion: with the ring closed, its crossbar button, D-pad or back button and touch button show the sweep of the slot whose icon they show, and the countdown numbers when the game's setting has them on. Using another slot moves it. Do it in combat too. With an icon picked for the ring and Middle on **Cancel**, no sweep.

## I. Keyboard and chat

1. **Keyboard tab:** On, Open, Layout, Scale and Word suggestions, one per row. **Reset keyboard to defaults** is in More. Compact shows each set's letters.
2. **Quick messages:** open it from the Keyboard tab.
   - The situations are on the left and their lines on the right; left / right switch columns.
   - Add a line with the on-screen keyboard: Send saves, Close cancels. The suggestion list offers fill-ins such as `{target}` with their current value.
   - Edit, move and delete your own line. Square on a built-in line hides it; **Restore** brings it back.
   - Your line comes first in that situation's suggestions.
3. **Sending chat**, with the on-screen keyboard. After each Send the keyboard closes, the chat box stays open and empty, and one more Circle closes it:
   - **say** (`/s`);
   - **party** (`/p`, in a group);
   - **guild** (`/g`);
   - a **whisper** (`/w Name`);
   - a **reply** (`/r`) to a whisper you got.
   Each line arrives once, on the right channel. Try both Chat Styles (Options → Social): Classic and IM both send.
4. **Shift and Symbols:** in a chat box, hold L2: upper case; R2: numbers; both: symbols. L1 changes nothing and R1 inserts a suggestion. Then set up a modifier layout that moves the shoulders and triggers (Bindings → More → a preset that puts a modifier on L1 or R1) and try again, with the window closed and in a fight: L2 and R2 still do Shift and Symbols. Let go of each one: it never stays on.
5. **In combat:** party, guild and a whisper send. A say line stays in the box with a note; send it after the fight.
6. After all of the above, `/reload`. `Logs/taint.log` with `/console taintLog 2` has no line naming ForeverControllerTweaks.

## J. Tweaks

Turn each tweak on in the **Tweaks** tab, try it, then turn it off again. Every one is off on a new install.

1. **The tab:** four columns. Up / down move within a column, left / right move between columns. Cross opens a dropdown's list or grabs a slider (then left / right change it). Triangle opens More. Tooltips stay beside their row.
2. **Bags & vendors:** the Sort button at the right end of the combined bags' title bar, where the close X would be (and on separate bags), not over the search box. It stays there after you pick up, move and use items in the bags many times, and after closing and opening them again. At a merchant: junk sells and one chat line lists the items; gear repairs, from guild funds first when allowed. **Buy a full stack** buys a stack; on a sold-out item it says so.
3. **Quests & NPCs:**
   - a flight master, vendor or banker with one option opens that service;
   - an NPC with a single chat-bubble option (a teleport, an event, a story skip) is left to you;
   - Learn all at a trainer; Open all at the mailbox.
4. **Group & social:** a guildmate's invite is accepted; the same invite while you're queued for a dungeon or battleground is left to you. A friend's summon is accepted outside an instance and left to you inside one. A duel is declined. A whisper shows its card.
5. **Loot & gear:** fast loot, an upgrade arrow on a better piece in the bags and the loot window, Pass on an item your class can't use, and the reward card after a quest: Triangle with the game's press-and-hold ring, then "Hold to wear". Holding Triangle fills the ring like the professions window's Create All; letting go early empties it, and a full second wears the item. 📸 the card at rest and mid-hold. Without a quest: `/fct wear` shows the card for the first gear in your bags (or your main hand); a full hold prints "Wear test: would wear [item]" and changes nothing you wear. In combat it says the card is only offered out of combat.
6. **Picker actions:** put each new action on a button and use it: Cancel, the potions and grenade (in combat too), Look behind (hold, then let go), Mark next (in combat too), Eat & drink, Quest item, Track nearest quest, Ready check, Pull countdown and Minimap zoom.

## K. Rumble, light bar and battery

1. **Rumble:** turn on **Rumble on events**. Cross on **Strength** plays a Double tap; change the strength and press again. Cross on each group's row plays its pattern. Off silences a group.
2. Trigger a few events: a whisper (twice in quick succession: one rumble), a ready check, a trade request, a level up. Each plays its group's pattern. With **Procs** set to a pattern and not in a group: critical hits on an enemy target rumble, at most once a second; normal hits, and crits while in a group, don't.
3. **Light bar** (a pad with a light bar, such as a DualSense, not over Steam): Class colour, Custom with each colour, Off (the light goes dark), and Combat flash (red in combat, also on Off). Game default gives the light back.
4. **Battery:** on a wireless pad that reports its charge, the battery button sits on the minimap's ring with the other buttons and shows the charge. Unplug or switch pads: it follows. The low-battery line shows once when the charge drops.

## L. Next to Controller Forever

1. Install Controller Forever next to this addon, both enabled, and log in.
2. No Lua error and no "blocked" message from this addon. `taint.log` has no line naming ForeverControllerTweaks.
3. Note which addon's layout is active, and that both keep working as far as they can (don't change both addons' layouts at once).

4. Disable this addon and restart: Controller Forever's own setup is back and works.
5. Report what you saw, with the `/fct selftest` lines.

## M. Healer mode

Best in a party of five, then in a raid group. Turn on `/console taintLog 2` first.

1. **Switch:** in **Bindings**, focus a cell holding a heal and press **Triangle**. **Healer mode: Off** is the first row in More, with the green cross. Pick it: More closes and the cell gets the green cross at its top right. Its tooltip says **Healer mode: On**. Triangle again shows **Healer mode: On**; picking it turns it off.
   - Do this on a face cell's base layer, a D-pad cell, a cell on a modifier layer (a native crossbar slot), a paddle without a role, and a touch button (**Touch** tab, Triangle on a cell).
   - On a mount, a macro, a game action and an empty cell the row is grey with **Spells and items**; its tooltip says what the button holds. Picking it changes nothing.
   - Turn it on for a native crossbar cell, then off: the slot's spell is still there and casts on your target again.
2. **In play:** the crossbar cell (and the touch button) shows the same green cross.
3. **The ring:** hold the button. A small round ring opens on that crossbar button, with the spell in the middle: You at the top, then Party 1 to 4, Target and Focus clockwise. Each place has the unit's round portrait, a health ring in its class colour and its role icon. An empty place is a dim empty socket.
   - It aims with the right stick on a D-pad button and a paddle, the left stick on a face button.
   - Aim at someone: the gold border, the indicator and the arrow point at them, and the game's own tooltip for that unit shows at the bottom right.
   - Let go: the spell lands on that unit, not on your target. Let go in the middle: nothing is cast.
   - Aim at an empty place, a hostile target or no focus: no border or arrow, nothing cast. A hostile target's place is grey and dim, its ring red, and the tooltip still names it.
   - A dead ally is grey with a skull, and can be picked: a resurrection lands on them.
   - On a touch button: a tap opens the ring, a tap on a place casts there, a tap on an empty place does nothing.
4. **In combat:** repeat 3. The health rings move as people take damage and get healed, and party changes in combat follow.
5. **Health ring extras** (all new and checked here first):
   - **Health:** the ring fills clockwise from the top. Note if it starts elsewhere or runs the other way.
   - **Incoming heals:** start a slow heal on someone: a teal stretch continues the health ring and never runs past the top.
   - **Shield:** shield someone (Power Word: Shield): a thin outer arc from the top.
   - **Heal absorb:** if a fight puts a heal absorb on someone, a darker stretch at the end of their health.
   - **Critical:** under 30% health a red glow behind the place pulses about once a second; above 30% it's gone.
   - **Dispel:** on a class that can dispel, a debuff you can remove gives the place a tinted glow and its type icon (Magic blue, Curse purple, Disease orange, Poison green) at its bottom right. On a class that can't, no tint.
6. Take screenshots of the ring with a full party, in combat, and with one of each extra.
7. After all of the above, `/reload`. `Logs/taint.log` has no line naming ForeverControllerTweaks; write down any that does (above all one near GameTooltip or the healer ring).

## N. 1.5.0

Turn on `/console taintLog 2` first.

### N1. Aim stick through a cast

1. Put a heal with a cast time of 2 seconds or more on a face button in Healer mode (it aims with the left stick).
2. Hold the button, aim at someone with the left stick, let go of the button and keep the stick pushed: the heal finishes. You don't walk while it casts.
3. Centre the stick mid-cast, then push it again: you walk and the cast breaks (the stick is free once it's back in the middle).
4. A channelled spell aimed the same way: held for the whole channel.
5. Out of a cast (an instant spell, or a slot that isn't a spell): the stick still walks you a second after the release at the latest.

### N2. A ring remembers the last pick

1. In the Rings tab, a ring with 4 or more slots: the new **Middle** row sits under Show and reads **Cancel**. Cross opens its list of both values, and its tooltip explains them. The preview is a little smaller and Rename / Icon / Delete keep their place.
2. Set Show to **Hold** and Middle to **Use last**. Use a slot from the ring once.
   - The crossbar button, the Bindings cell and a touch button with that ring now show that slot's icon.
   - Open the ring: in **Full** the middle shows that slot's icon and name while nothing is aimed; aiming hides them. In **Compact** the centre shows that icon.
3. Hold the ring's button and let go in the middle: that slot fires. Do it in combat too.
4. Open it, press **Cross** with nothing aimed: that slot fires. **Circle** still closes without firing.
5. Show **Toggle**: the button's release only opens the ring; pressing the button again closes it. Cross with nothing aimed fires the last slot.
6. `/reload`: the icon and the middle release still use the same slot. Log onto another character: its own last pick (none yet).
7. Change or clear that slot in the Rings tab: the buttons show the ring's own icon again and a middle release fires nothing.
8. Middle **Cancel**: a middle release fires nothing and the buttons show the ring's icon, as before.

### N3. Healer mode: last target

1. Bindings, a cell in Healer mode, **Triangle**: **Middle: Cancel** is the second row, under Healer mode: On, with no icon. Its tooltip explains Last target. Pick it: More closes. Triangle again: **Middle: Last target**. On a cell with Healer mode off the row isn't there.
2. With Last target: heal Party 2 through the ring. Hold the button again with the stick centred: Party 2's place has the gold aimed border and the game's tooltip for Party 2, with no indicator or arrow. The ring's centre keeps the spell, and so does the crossbar button.
3. Let go in the middle: the heal lands on Party 2. In combat too.
4. Aim at someone else: the light moves there; back in the middle it returns to the remembered place.
5. Party 2 leaves the group (or the remembered place is Target and it's now hostile): nothing lights, and a middle release casts nothing.
6. `/reload`: the same place is remembered. Turn Healer mode off and on again: Middle is back to Cancel.
7. Middle: Cancel: a middle release casts nothing, as before.

### N4. Ring marker

1. Put Open ring on a face cell, a D-pad cell, a cell on a modifier layer and a touch button. Each shows the small flyout arrow at its top edge: on the crossbar, in Bindings, in the Touch tab and on the touch button. Compare it with a native flyout button (a paladin's aura or a mage's portals) on your crossbar.
2. Healer mode buttons show only the green cross, no arrow. Other actions show neither.
3. **Middle from the button:** on a Bindings cell and a touch button holding Open ring, **Triangle**: under the greyed Healer mode row, **Middle: Cancel** with a tooltip saying every button that opens this ring shares it. Pick it: More closes; Triangle again reads **Middle: Use last**, and the Rings tab's Middle row for that ring says Use last too (and the reverse). A button holding anything else has no Middle row; a Healer mode button keeps its own "Middle: Last target" row.
4. Open the ring (held, toggled and touch): the arrows of that ring's buttons hide while it is open and come back when it closes. In combat too.
5. Rings tab, the foot of "Your rings": **Arrow on ring buttons** is ticked. Cross unticks it: every arrow goes at once, in combat too after a `/reload`. Tick it again: they're back.
6. Take a screenshot of the crossbar with a ring button collapsed and expanded.

### N5. L3 / R3 cells and the sort bags key

1. Bindings: an **L3** row at the bottom of the left column and an **R3** row at the bottom of the right one (on an Xbox pad L3 sits higher, as on the drawing), each with four square cells and "L3 · TOP bar". With nothing on them, every cell shows the game's own action with its gold icon: **Auto-run** on L3, **Ping** on R3 (the row's name too); its tooltip says it's the game's own action, the same on every bar. Put an action on one bar: that cell shows it and the other three go empty ("Not bound"); clear it: Auto-run / Ping are back on all four. Focus one: the line runs into the stick on the drawing, which lights. The tooltip says "Stick press · the same on every page", that empty bars do nothing while it has an action, and how to get Auto-run / Ping back. On Xbox and Switch the rows say LS / RS: note what the glyphs show.
2. Nothing on R3: R3 pings (the game's own). Put a spell on **R3**'s right bar (R1 + R3 in the default layout): R1 + R3 casts it; R3 alone now does nothing. Clear it: R3 pings again. Same for L3 and Auto-run.
3. Put Jump on L3's top bar and an item on L2 + L3: both work, in combat too. Change the crossbar page: still the same.
4. Put **Open ring** (Dynamic stick) on R3: it aims with the left stick; on L3 with the right one.
5. Open the on-screen keyboard or chat with something on L3 / R3: pressing them doesn't fire the stick cells.
6. **Sort bags key:** Tweaks → Bags & vendors, a "Sort bags key" row under Sort bags button, reading **L3**. The tab hint says "Most are off until you turn them on."
   - Open your bags, press L3: they sort. Close them: L3 auto-runs.
   - L2 + L3 (or a shoulder + L3) with bags open: no sort.
   - Set it to R3: R3 sorts with bags open, pings when closed. Off: neither sorts.
   - With bags open and a spell on L3's top bar: L3 sorts (the bags win); bags closed: the spell.
   - Open the bags, start a fight: L3 auto-runs in the fight (no sort); after it, with bags still open, L3 sorts again.
7. **Footer prompt:** with the bags open, the bags' gamepad footer (Select · Collapse · Manage Bag · Close) has an "L3 Sort" segment joined to its right end: the same dark box and border, one line dividing the two, the pad's own L3 glyph and "Sort" in the footer's gold. Take a screenshot and compare it with the approved mock-up.
   - Move the cursor between items and the bag buttons: the footer's prompts change and the segment stays on its right edge.
   - Focus the search box: the footer and the segment hide together; leave it: both come back.
   - Sort bags key R3: the R3 glyph. Off: no segment. In a fight: no segment; after it, back.
   - Separate bags (if your setup shows them): an "L3 Sort" segment alone under the backpack.
   - With an Xbox pad: the LS glyph.

### N6. What's new

Needs a packaged build (a real version in the toc): a dev build (`@project-version@`) never opens it on its own. Edit `WTF/Account/<account>/SavedVariables/ForeverControllerTweaks.lua` with the game closed to set `news`.

1. Fresh SavedVariables: nothing shows; `news.seen` is the running version.
2. `news = { seen = "1.2.1-beta.2" }`, log in: about 3 seconds after the world loads (after the setup guide, if it opens) the window shows the newest notes down to 1.3.0, the version line "Version … · updated from 1.2.1-beta.2". With `seen = "1.0.0-beta.1"`: the 5 newest, then "Older versions:" and the website.
3. It looks like the Character window: the metal frame with the addon icon in the portrait ring, the title "Controller Tweaks · What's new", the focus glow round the portrait. The body lets about a quarter of the world through; the frame, text and box are solid. Put the Character window next to it and take a screenshot of both.
4. Focus opens on the notes, the box unticked, the hint glyph D-pad Up. A does nothing. D-pad Up at the top: the box (row wash, cursor, its tooltip under it, the hint turns to A, Select in the footer). A ticks it. D-pad Down: back to the notes.
5. Scroll: the right stick (with either focus), D-pad Down / Up held, the mouse wheel, the bar's arrows and thumb. The bar and the Scroll prompt hide when the notes fit.
6. B closes; `/reload`: nothing. `news.seen` is the running version. Repeat with the box ticked: `news.never = true`, and with an older `seen` it stays shut.
7. Tick the box, pull a mob: the window closes. After the fight it opens again, unticked; nothing was stored. A second fight in the same session: it doesn't come back.
8. Open chat first, then `/reload` with an older `seen`: it waits until the chat box closes. Open the settings first: it waits until they close.
9. `/fct whatsnew`: "What's new is on again" (if it was off), the window with this version's notes only, "Version x.y.z", unticked. The X closes it like B. In combat: the combat line, nothing opens.
10. A downgrade (`seen = "9.0.0"`): nothing, and `seen` stays. A dev build: nothing on its own; the command shows "Development build · notes for …" and closing stores nothing.
11. Steam Deck size (1280 × 800): it fits, with the footer.
12. `taint.log` has no line naming ForeverControllerTweaks after opening, scrolling and closing it.

### N7. Lost settings: FCT: macros and hidden slots

1. With a few game actions (Backpack, Map) on face cells, the crossbar and touch buttons, log out and **move** `WTF/Account/<account>/SavedVariables/ForeverControllerTweaks.lua` aside (keep it, to put back after).
2. Log in. To reproduce the old bug first, an older build makes "FCT:Bags 2"… in the macro window here; with this build:
   - one chat line says it tidied up (only if there was something to tidy), and the macro window has one "FCT:Bags" (or one numbered copy) per action, not a pile;
   - the crossbar slots and touch buttons that held a copy still work and hold the kept one;
   - Touch tab: "Slots x / 36" counts only what your buttons use.
3. A macro of yours named like ours ("FCT:Bags 4") but with other text is still there, unchanged.
4. `/reload`: nothing changes, no chat line. Put your settings file back with the game closed.
4a. **`/fct cleanup`** (Gamepad UI on, out of combat): one chat line with the counts (macros registered again, duplicates deleted, slots pointed at the kept copy, hidden slots given back, freed). Run it again: all zeros. In combat it says why it can't. With `/fct debug on`, a login with the Gamepad UI off logs "leftovers: waiting (gamepad UI off)", and turning it on runs it.
4b. Make a copy by hand of the macro "FCT:Bags" text, name it "FCT:Bags 2", then put Backpack on a cell: the addon reuses its own "FCT:Bags" (no "FCT:Bags 3" appears).
4c. **Two computers** (or move the settings file aside, which looks the same to the addon): set up a face cell and a touch button with Backpack and a spell on computer A, then log the same character in on computer B with the same cells set up there. No "FCT:Bags 2" appears and "Slots x / 36" doesn't grow: B reuses A's hidden slots. Switch back to A: still no growth.
5. **Full slots:** fill bars 6-8 (36 actions of your own on keyboard bars 6-8, or many touch buttons), then put a spell on a touch button: it's accepted and casts when tapped; its tooltip in the Touch tab says it has no hidden slot (no live cooldown). Clear one of bars 6-8's slots and `/reload`: the button gets a slot and shows its cooldown.
6. **Free up slots:** with some of your own spells or items on keyboard bars 6-8 (put them there with a keyboard, or with the Gamepad UI off), the Touch tab shows a **Free up slots** button right of "Slots x / 36" (none when bars 6-8 hold only the addon's). Its tooltip counts them. Press it: our own confirm box lists each one with its icon and name (10, then "and N more") and says they're cleared from those bars for good. **Cancel** changes nothing. **Clear them**: those slots empty, one chat line, the button goes, the counter has room, and a touch button waiting for a slot gets one. In combat it refuses with the combat line. Your spells, items and macros themselves are still in the spellbook, bags and macro window.

### N8. Sync between computers, export and import

Two computers, A and B, the same account. `/console taintLog 2` on both. New files in this version: restart the game fully once.

1. **T1. Fresh login on B after A wrote.** On A, set up bindings, a ring and a touch button, wait 10 s, log out. On B (no settings for the addon, or after moving its SavedVariables aside), log in: within a couple of seconds chat says "Synced from Mac · …: bindings, …". The cells show in Bindings and on the crossbar, the ring and touch button are there, and the Macros window has no extra `FCT:` copies (one `FCT:Bags`, not `FCT:Bags 2`). With `/fct debug on`, a slow login logs "sync: waiting for the macro list" until the list arrives, and A's copy on the server is unchanged afterwards (log in on A again: nothing of B's defaults came back).
2. **T2.** Drag `FCT:Sync 1` from the Macros window onto a bar and press it: nothing happens, nothing is said. Remove it again.
3. **T3.** A first write of 6 or more macros at once (a big setup), then log in on B: everything arrives. Make 3 quick changes on A about 30 s apart, then log in on B: the last one arrived.
4. **T4.** Change a ring on A and log out within 5 s. Log in on B: say whether the change arrived (then a logout write works) or only after A's next login.
5. **T5. Both changed.** On B, `/fct sync off`, change a tweak (say the light bar) and log out. On A, change the same tweak to another value and log out. On B, log in and `/fct sync on`: A's newer change wins, one chat line says "Tweaks changed on both computers…", and Settings → **Undo last sync** brings B's value back.
6. **T6. Damaged.** Delete `FCT:Sync 2` in the Macros window, `/reload`: one chat line "written again", and the macro is back. Edit a sync macro's text by hand, `/reload`: the window's state line says the macros were changed, then they're written again and it's Up to date. On a computer that never synced (settings file moved aside) with a damaged set: it stays "changed or incomplete" and writes nothing until **Sync now**. Your own macro named `FCT:Sync 3` with other text is never touched.
7. **T7. Full.** Fill your account macros to 119, then add rings or bindings until sync needs one more macro: the state line asks you to free some, no sync macro was changed, chat says it once. Delete two macros and press **Sync now**: Up to date.
8. **T8. Off.** On B, Settings → untick **Sync between machines**. Change something on B: A doesn't get it. Tick it again: it merges without asking.
9. **T9. Import box and taint.** Settings → **Import…**, click the box and paste with Cmd+V. While the box has focus: `/dump GamepadSharedUtility.InputBindingManager:IsOnlyCoreBindingSetActive()` is true, and the on-screen keyboard doesn't open on it. Close the window: Back, Jump and Interact work, and `taint.log` has no ForeverControllerTweaks line.
10. **T10. Export.** **Export…**: only **Select all** and **Close** (no Print to chat). Cmd+C copies the selected text (paste it into a text editor); click elsewhere, **Select all**, Cmd+C again. **Import…** on the other computer and paste: the preview matches. The export has no character name in it. Paste a broken text (cut it in half, or edit a letter): "This isn't a Controller Tweaks export", no Lua error.
11. **T11. First sync with your own setup.** On a computer with its own bindings, log in after the other wrote: the dialog over the Settings tab ("found settings from another computer"). B and the X don't close it. **Use synced** takes the other copy; Undo brings yours back. On another try, **Keep mine** keeps yours, the other computer gets it at its next login, and **Undo last sync** here takes the other copy after all. A computer whose tweaks or keyboard settings differ from a new install also asks (not only one with bindings or rings).
12. **T12. Combat.** Change something, then start a fight within 5 s: nothing is written in the fight, the state line says "Changes waiting", and it goes out after the fight. `taint.log` clean. Also check: `/fct release` deletes the sync macros (and your own `FCT:Sync` macro stays).
13. **T13. Hidden slots freed across computers.** One character, sync on on both. On A, put a spell on a face cell's base layer (it takes a hidden slot) and note "Slots x / 36" in the Touch tab. Wait 10 s, then remove that binding on A and put another spell on a different cell. Log out. Log in on B (where that spell was never bound): within a few seconds the spell's old hidden slot is free again (`/fct selftest` and "Slots x / 36" don't count it, keyboard bar 6-8 shows it empty with the Gamepad UI off). A binding of that character on another controller, or a touch button with that spell, keeps its slot instead. With sync off on B (`/fct sync off`, then `/reload`), nothing is freed. A spell you put on bars 6-8 yourself is never cleared. Also: the same spell on two cells (or a cell and a touch button) uses one slot; clear one of them and the other still casts.
    - **Release note, known edge:** if you put by hand the exact action the addon once placed in that same slot, it may be cleared once no binding needs it.
14. **T14. The switch in Settings.** Settings tab → **Sync between machines**: untick it, chat says "Sync is off on this computer." and the state line says off. With the tab open, `/fct sync on` ticks it at once. On the other computer the setting hasn't changed (it never syncs). Tweaks → Controller has no Sync row, and Triangle → More has no Sync & backup.

## O. 1.5.1

### O1. Profiles with two controllers

Replaced by Q1 (1.5.4): profiles belong to the character, and the new-controller question, the Controllers list and the **This controller** row are gone.

### O2. Profiles across computers

Two computers, A and B, both on 1.5.1, sync on.

1. **Picks sync.** On A, answer the question for the GameSir with **Use** (the DualSense's profile). Log in on B with the GameSir: no question, it plays on that profile with the same bindings.
2. **Profiles sync.** On A, **Copy profile**, rename it, bind something. Log in on B: the profile is there with its name and bindings.
3. **Delete syncs.** On B, delete that profile. Log in on A: it's gone there too, and a controller that used it is on the first profile left.
4. **Mixed versions.** With A on 1.5.1 and B still on 1.5.0, log in on B after A wrote: chat says sync is paused because another computer has a newer Controller Tweaks, and A's copy on the server is unchanged (log in on A: nothing of B's came back). Update B: it merges without a question.
5. **Export and import.** Settings → **Export…**: the text names the profile, not the character. **Import…** it on the other computer: the preview lists "Profile layout" and "Bindings in this profile"; Import goes into that computer's current profile and keeps its name. An export made with 1.5.0 still imports.

## P. 1.5.2

### P1. A new character starts empty

Back up `WTF/Account/<ACCOUNT>/SavedVariables/ForeverControllerTweaks.lua` first. `/console taintLog 2`.

1. **Update.** Log in on the character whose bindings leaked to a new character. Within a few seconds (once its spellbook is loaded) its bindings, touch buttons and rings are the newest ones you had. After `/reload`, the SavedVariables file has its record under `["Player-…"]` with a `name`, and no `["<Name>-…"]` record of that first name any more.
2. **A new character with the same first name** (best: log in with it first after the update, a different class): Bindings shows no actions of yours, the touch bars have no buttons, the Rings tab has no rings, and the crossbar is the game's own. The old records are still in the file, untouched.
3. **Back on the first character:** everything is still there.
4. **Many logins.** Log in and out 5 times, with `/reload` in between: no new `Name-…` record ever appears in the file. Say whether an old record of a character that shares its spells with another one (a low-level twin of the same class) was claimed by the wrong one.

### P2. Rings per character

1. On the character whose old settings opened them, the Rings tab lists those rings (and any ring no button opened). On another older character: the rings its buttons open are there, the others aren't.
2. Make a ring on one character: the other doesn't have it. Delete a ring: only this character's buttons that opened it are cleared.
3. **Arrow on ring buttons** off on one character: it's off on the others too.

### P3. Touch buttons per profile

1. After the update every profile has the touch buttons you had.
2. Settings → **New profile**: the touch bars keep their size and place, with no buttons. Put a button there, switch back (Settings → **This character**, pick the first profile): its buttons are back.
3. **Copy profile:** the copy has the same buttons. Change one: the other profile keeps its own. **Delete profile:** its buttons are gone.
4. Hidden slots: a touch button's spell in one profile keeps its slot while you play on the other profile ("Slots x / 36" counts it once).

### P4. Camera zoom

1. Picker → **Misc** → **Zoom in** on a D-pad cell, **Zoom out** on another. A press: one step. Hold: the camera keeps moving until you let go. Hold it while a fight starts: it stops. In combat: they still work. On a touch button: a tap is one step.
2. `/console taintLog 2`, use both in and out of combat, `/reload`: `taint.log` has no ForeverControllerTweaks line, and no "blocked" line in chat. **Say whether** `CameraZoomIn` or `MoveViewInStart` was blocked in combat (both are expected to be free to call).
3. Tweaks → **Camera → Camera zoom**: it shows where the camera is now. Cross, then D-pad right: the camera moves 2 yards out at once; D-pad left: 2 yards in; holding repeats, and it stops at the game's own limits. Clicking or tapping minus and plus does the same, and the distance follows.
4. Zoom somewhere else, then `/reload`, and log out and in: the addon doesn't move the camera, also with a distance saved by an older version, and also after a sync.

### P5. Sync between 1.5.2 and 1.5.1

1. Two computers on 1.5.2: rings (per character) and touch buttons (per profile) sync, every character under its `Player-…` ID. Old name-keyed records are never synced.
2. One computer on 1.5.1, the other on 1.5.2: after the 1.5.2 one wrote, the 1.5.1 one says sync is paused because another computer has a newer Controller Tweaks, and writes nothing.
3. Export on 1.5.1, import on 1.5.2: the rings go to this character, the touch buttons to this character's profile.

## Q. 1.5.4

### Q1. Profiles per character, any controller

Back up `WTF/Account/<ACCOUNT>/SavedVariables/ForeverControllerTweaks.lua` first. `/console taintLog 2`. New files in this version: restart the game fully once.

1. **Update.** Log in on the Warlock: Shadow Bolt, Immolate, Back, Zoom in and Zoom out are where they were. Settings → Profile: **This character** shows "Warlock", and only this character's profiles are listed. After `/reload`, the SavedVariables file has `profiles` and `profile` inside `["Player-…"]`, and no top-level `profiles`, `deviceProfile` or `lastProfile`.
2. **Switch pads.** Play the Warlock with the DualSense, then over Steam Link (phone or tablet), then with the GameSir (or any other pad the game names differently). Each time: no question, the bars and touch buttons stay, `/fct status` names "Warlock".
3. **The Paladin.** Log in on the Paladin (House): within a few seconds its bindings and the 3 touch buttons are back, on the profile "DualSense Wireless Controller". The Warlock's profiles are not listed there.
4. **A new character.** Make or log in on a character that never played with the addon: it is on **Default** with the layout (modifiers, face buttons) of the character you played last on this computer, no bindings, no touch buttons.
5. **New, Copy, Rename, Delete.** On one character: **New profile** starts empty; **Copy profile** has the same bindings and touch buttons; rename it; **Delete profile** asks first and moves the character to the first profile left. Log in on another character: none of that shows there.
6. **Commands.** `/fct profile` lists this character's profiles, the current one marked; `/fct profile <name>` switches; another character's profile name is unknown.
7. Throughout: `taint.log` has no ForeverControllerTweaks line, and Back, Jump and Interact work after closing the Settings tab.

### Q2. Sync between 1.5.4 and older

1. Two computers on 1.5.4: a new profile, a rename, a switch or a delete on one character shows on the other computer for that character only.
2. One computer on 1.5.3, the other on 1.5.4: after the 1.5.4 one wrote, the 1.5.3 one says sync is paused because another computer has a newer Controller Tweaks, and writes nothing.
3. Export on 1.5.3, import on 1.5.4: the layout and bindings go into this character's current profile.

### Q3. Battery on the minimap

1. Tweaks → **Battery on the minimap** on, a wireless pad connected. The battery sits on the minimap's ring, low on the left, **fully on top of the ring art**: no part of it under the ring. 📸 it.
2. Click the minimap a few times (or ping) and wait a second: it is still on top.
3. With other addons' round minimap buttons on the left: it sits one step below the lowest, on their circle.

## R. 1.5.5

### R1. The other stick while a ring is open

`/console taintLog 2`, `/fct debug` on. Tweaks → Controller has no **Ring open** rows any more. Use the Paladin with a Hold ring on a D-pad cell (Stick: Right) and a ring with Stick: Left.

1. **Right-stick ring.** Run forward with the left stick, then hold the right-stick ring's button, and keep running and turning with the left stick. The run doesn't stop, and the camera follows the character as with no ring. The ring aims with the right stick and fires.
2. **Left-stick ring.** Hold the left-stick ring's button. The right stick moves the camera as usual, and the left stick doesn't walk.
3. **Let go pushed.** Let go of the button with the aiming stick still pushed. The character doesn't walk off and the camera doesn't swing, and both are back as soon as the stick is centred.
4. **In combat.** Steps 1 to 3 in a fight.
5. **Healer ring and touch ring.** A healer ring on a D-pad cell: as step 1. A touch ring: both sticks work as with no ring.
6. **`/reload` mid-ring.** `/reload` with a ring open, then use both sticks: both work.
7. Throughout: `taint.log` has no ForeverControllerTweaks line, and there is no "blocked" chat line.

### R2. The crossbar while a window is open

`/fct debug` on. A character with a spell on **Triangle** and another on **Circle** (top bar), a moved face action (Jump on Square), a game action on L2 + D-pad Up on page 1 and a different one there on page 2, and a cell with a cooldown.

1. **Open Bindings.** The crossbar still shows your bindings, not the game's face actions: the spells on Triangle and Circle (no grey orb, no red X), Jump on Square, with their cooldowns, charges, range and usable tint. 📸 it.
2. **Buttons drive the window.** Press Cross, Circle and the D-pad: the window moves and selects, nothing casts, and no crossbar button looks pressed.
3. **Live edits.** Set a spell on an empty face or D-pad cell: it shows on the crossbar within a moment. Clear it: the slot goes back to the game's. Switch profile: the crossbar follows.
4. **Pages.** Close the window, flip to page 2, open Bindings again: L2 + Up shows page 2's action.
5. **Vehicle.** Get on a vehicle (or a mind-control / possess bar) and open the window: no mirrors, the game's own bar shows.
6. **Close.** Close the window: everything is as before, and the buttons cast your bindings again.
7. Throughout: no Lua error and no "blocked" chat line.

### R3. The logo in the window's corner

The logo is a new texture file: **quit the game completely and start it** the first time. A `/reload` doesn't load a new file, and the corner shows a green square or nothing instead.

1. **Every tab.** Open Bindings, then step through Touch, Keyboard (and its Quick messages page), Rings, Tweaks and Settings with R1. Each shows the gold round ring in its top-left corner with the controller logo inside, centred, nothing of it cut off by the ring. 📸 each tab's top-left corner.
2. **Nothing covered.** On every tab the text at the top left (Bindings' controller name and the line under it, the Touch counter and its button, the Rings count, each tab's hint) starts right of the ring, and the title is centred right of it.
3. **Close and glow.** The X sits in the top-right corner as before and works. With the controller, the gold focus glow frames the whole window, the ring's corner included. 📸 the corner with the glow.
4. **Only the main window.** Controller setup (`/fct detect`), What's new, a confirm dialog (Reset) and the action picker have no portrait.
5. **Small screen.** At a high UI scale the ring stays inside the screen.
6. Throughout: no Lua error and no "blocked" chat line.

### R4. The mouse on a ring

`/console taintLog 2`, `/fct debug` on. A Paladin with an aura picker on the crossbar to compare, a Hold ring and a Toggle ring (one Full, one Compact) with a spell, an item and a game action, a healer ring, and a touch ring.

1. **Native first.** Open the paladin aura flyout and move the mouse over its slots: note the gold over-border and the tooltip. Click one.
2. **Toggle ring.** Open it, then move the mouse over each slot: it lights as the stick's aim does (Full: the segment; Compact: the over-border, indicator and arrow) and shows the spell's, the item's or the action's tooltip. Off the slots: the light and the tooltip go. Left-click a slot: it fires and the ring closes. Open it again and right-click a slot: the ring closes, nothing fires.
3. **Hold ring.** Hold the button, move the mouse onto a slot, let go with the stick centred: that slot fires. Again with the stick pushed at another slot: the stick's slot fires. Hold, hover, press **Cross**: the hovered slot fires. Hold and click a slot: it fires, and letting go of the button does nothing more.
4. **Resting cursor.** Leave the mouse still where a slot will appear (hidden or shown), open the Hold ring and let go centred: nothing fires and nothing is lit until the mouse moves.
5. **Healer ring.** Hover a party member's place: their unit tooltip. Click it: the heal lands on them. Click an empty place: nothing, the ring stays open. Hover a place and let go centred: the heal lands there.
6. **Touch ring.** Taps work as before; the mouse lights and shows the tooltip too.
7. **In combat.** Steps 2, 3 and 5 in a fight.
8. Throughout: `taint.log` has no ForeverControllerTweaks line (above all near GameTooltip), and there is no "blocked" chat line. `/fct ringlog` shows `mouse=<slot>` on a release.

### R5. Dropdowns and sliders in the settings window

Controller only, except where a step names the mouse. A wireless pad (for the rumble steps) and two profiles on this character. Open the game's own Options (Graphics → Shadow Quality, or any dropdown) next to ours for the look steps.

1. **Moving.** On every tab, walk every control with the D-pad in all four directions: nothing is a dead end, and walking never changes a value.
   - **Tweaks:** from **Rumble → Group** and **Strength**, left and right cross to the neighbouring columns. All four columns are reachable from any row.
   - **Rings:** from **Slots**, up reaches the ring preview's nearest slot (the bottom of the wheel), and left reaches the ring list column. From Stick, Show, Middle and Style, left reaches the ring list too.
   - **Bindings, Touch, Keyboard, Settings:** every cell, row and the page box can be reached and left in all four directions.
2. **Dropdowns have no arrows.** Every dropdown on every tab is one value box, as wide as the old box with its two arrows, so no row moved. Focused, it shows its hover art and the small arrow under it. The footer and tooltip say **Cross Change**; left / right on it move the focus and never change the value.
3. **The list.** Press Cross on a dropdown: a list opens right under the box, starting at its left edge and at least as wide. The current option is gold, the others white; the gold chevron and a highlight bar sit on the focused option, which starts on the current one. The footer shows **Cross Select** and **Circle Close**, and the row's tooltip hides. 📸 our list next to the game's Shadow Quality list: background, border, row height, text inset, colours, highlight bar and chevron should match.
4. **In the list.** D-pad up / down move, and holding repeats; at the first or last option it stops (no wrap). Left / right do nothing. Cross picks: the list closes, the box shows the new value and the focus stays on the row. Circle closes without a change, and so does Escape; the window stays open. L1 / R1 close the list first, without switching tabs.
5. **Long and low lists.** A dropdown low on the screen (Touch's Shape at a large UI scale, or the Rings tab's Style) opens its list above the box when there's no room below. No list today has more than 10 options; the scrolling is covered by the specs.
6. **Mouse.** Hover an option: it takes the focus and the chevron. Click it: it's picked. Click outside the list: it closes. Click a dropdown's box: its list opens.
7. **Sliders keep edit mode.** On a slider row, Cross grabs it: the wash gets stronger and the value turns white. The footer and tooltip show **◀▶ Change**, **Cross Done** and **Circle Done**. D-pad left / right change it, and holding repeats. Cross or Circle lets go; D-pad up / down let go and move; L1 / R1 let go and switch tabs; a click anywhere but the footer lets go.
8. **Rumble.** On **Rumble → Whisper**, the footer's Triangle says **Test**, and Triangle plays the pattern. Pick a pattern from its list: it plays once. On **Strength**, Triangle plays a Double tap, and each grabbed change plays it.
9. **Pages.** In Bindings, an L2 / R2 tap still flips pages at once. Cross or a click on the page box opens **Page 1**, **Page 2**, **Page 3**, with the current one gold; picking one shows that page.
10. **Profile.** Settings → **This character**: Cross lists this character's profiles. Pick another: the character switches to it and the bindings follow.
11. **Dialogs.** The More menu and the confirm boxes keep their own left / right.
12. Throughout: no Lua error, no "blocked" chat line, and `taint.log` has no ForeverControllerTweaks line.

### R6. Opening a ring with the mouse

Put a Toggle ring (Compact) on a D-pad cell's base layer, a Hold ring (Full) on a face button's left bar, and Healer mode on another D-pad cell. On a paged cell put one ring on page 1 and another on page 2.

1. **Click.** Left-click each crossbar button: its ring opens and stays open, as a tap opens a touch ring. Compact opens on the button you clicked, with that bar's modifier glyphs in the middle, as the pad's press of the same cell draws it; Full in the middle of the screen. Note where a Compact ring on a face button's base layer (Cross, Circle, Square, Triangle with no modifier) opens from the pad, and where from the mouse.
2. **Use and close.** Click a slot: it fires and the ring closes. Open it again and click the button again, then elsewhere on the screen: each closes it, nothing fires. Right-click the button with the ring closed: nothing happens.
3. **Healer mode.** Click its button: the healer ring opens; click a party member's place: the heal lands on them.
4. **Pages.** On the paged cell, page 1 then page 2 (L2 / R2): each click opens that page's ring.
5. **Hover.** Over each button: the tooltip says "Open ring: <name>"; on the Healer mode button, the spell's tooltip with a Healer mode line. Moving off hides it.
6. **In combat.** Steps 1 to 4 in a fight.
7. **Pad unchanged.** The pad's press of every one of these buttons opens and aims as before (Hold and Toggle, the stick, Cross, Circle); touch buttons with rings tap as before.
8. Throughout: no Lua error, no "blocked" chat line, and `taint.log` has no ForeverControllerTweaks line (above all near GameTooltip). With `/fct debug` on, a click logs `face catcher <cell> LeftButton up: ring <id>`.

### R7. The cast fill on our icons

`/console taintLog 2`, `/fct debug` on. A caster with a spell that has a cast time (Shadow Bolt, Fireball, a heal), a channelled spell (Drain Life, Mind Flay, Arcane Missiles) and, on an Evoker, an empowered spell. Keep each spell on a native crossbar slot too, to compare. Put each one on a routed crossbar cell, a ring slot (one Full ring, one Compact ring), a touch button, and Healer mode on a heal's cell. Also put a macro and an item on cells.

1. **Native first.** Cast from the native slot: a gold fill sweeps across the icon from the left over the cast time, with the inner glow, then a ring of light bursts out when the cast lands. 📸 mid-cast and at the burst.
2. **Crossbar cell.** Cast the same spell from its routed cell: our icon on that cell shows the same fill, glow and burst, at the slot's size and shape (circle and square, collapsed and expanded). The fill never spills outside the icon. 📸 next to the native slot, mid-cast.
3. **Touch button.** The same on the touch button, at its size.
4. **Rings.** Cast from a ring slot, then open the ring again before the cast ends: the slot joins at the cast's progress, not from the start. Full: the square icon; Compact: the round one. A healer ring opened mid-heal shows the fill on the place you just healed, and only there.
5. **Channel.** A channel fills from the right with the channel art and bursts when it ends. **Empower:** the cast art fills while you hold; letting go bursts.
6. **Interrupted.** Move or get interrupted mid-cast: the fill goes at once, the interrupt art flashes and a sweep drops through it, and there is no burst.
7. **Mid-cast.** Start a cast, then flip the crossbar page (L2 / R2 tap) away and back: the cell joins at the progress.
8. **Same spell twice.** The same spell on a cell and a touch button: both play.
9. **Nothing else.** A macro, an item, a mount, a game action and a ring button never show it. Another spell's icon stays still while you cast.
10. **In combat.** Steps 2 to 6 in a fight, against a target dummy and in a dungeon. If the fill doesn't show in combat while the native slot's does, say so: that is the client hiding the cast from addons, and the icon stays still on purpose.
11. Throughout: no Lua error, no "blocked" chat line, and `taint.log` has no ForeverControllerTweaks line. With `/fct debug` on, a problem logs `cast fill error: …` once and the fills stop until `/reload`.

### R8. Our icons look like the game's own slots

`/console taintLog 2`. Route spells to one D-pad cell (square) and one face cell (round) on the same bar as native slots with spells, so ours sit beside native ones. Set up a touch button of each shape. Take every 📸 at 100% UI scale, with ours and the native slots in the same shot.

1. **Slot report first.** Out of combat, with the routed cells showing, type `/fct slotprobe`. Paste the chat lines (or, after `/reload`, the `slotprobe` lines from `ForeverControllerTweaksDB.debugLog` in SavedVariables) into the report. `/fct debug off` afterwards.
2. **At rest.** Ours have the same dark bevelled frame as the native slot: rounded inner corners and the icon inset inside the frame. Round ones have the same bronze ring. Same size, same drop shadow, and no washed-out or blurry edge. 📸 the D-pad cluster and the face cluster.
3. **Expanded.** Hold the bar's modifier. Ours grow with the native slots and keep the same frame and focus glow underneath. 📸
4. **Pressed.** Press a routed cell with its button: it drops 2 and, on the collapsed bar, shrinks like a native press, with the pressed frame. Click it with the mouse: only the frame changes, nothing moves. Same on a touch button by tap.
5. **Hover.** Move the mouse over a routed cell and a touch button: the same light hover frame as on a native slot shows. It goes away when the mouse leaves.
6. **Cooldown and charges.** Use a spell with a cooldown, and one with charges, from the routed cell: the dark swipe and the numbers match the native slot of the same spell. The charge count sits bottom right, over everything, the proc glow included.
7. **Out of range, unusable, out of mana.** Step out of range: the grey dot turns red, as on the native slot. A spell you can't use dims the same grey; out of mana tints it blue.
8. **Proc.** A proc glow (for example Hot Streak, Shadow Trance) circles our icon the same size as the native one.
9. **Casting.** The cast fill (R7) stays inside the frame's opening. The frame draws over it, as on the native slot.
10. **Spellbook.** Open the spellbook and hover a spell that sits on a routed cell: that cell pulses with the same highlight as the native slots holding it. It stops when you leave the spellbook.
11. **Reserved slots.** With a face action moved (Interact on another button), its mirror shows the black disc and the bronze ring like the native Interact. A routed spell on a face slot shows no black disc.
12. **Our extras.** The green healer cross and the gold ring arrow sit on top of the frame, not under it.
13. Throughout: no Lua error, no "blocked" chat line, and `taint.log` has no ForeverControllerTweaks line.

### R9. The game's wheels and flyouts with a ring on a button

`/console taintLog 2`, `/fct debug on`. A druid or hunter (or another class with a two-button wheel, or a pet) with the forms or aspects wheel on the crossbar and a Hold ring on a D-pad cell.

1. **Press order.** Open the game's wheel with L2 then L1 quickly (L2 a moment first), 10 times, out of combat and then in a fight. It opens every time; no restart or /reload is ever needed.
2. **Stick aim.** With the wheel open, aim with the right stick slowly, then flick it fast, and pick. It stays open on the slow aim; note whether the flick closes it. `/fct debug show`: the `flyout block:` lines say `caught`, `no ... key this frame` or `leaked?`, each with the stick value. Send them with the report.
3. **Other buttons.** With the wheel open, walk with the left stick, then press Cross: Cross reaches the game (the wheel closes and the button's action runs).
4. **Our ring.** In a fight, open the Hold ring, flick at a slot and let go of the stick: it casts.
5. **Key state.** `/dump IsKeyDown("PADLTRIGGER")` with L2 up, then held: false, then true.
6. **Switch.** `/fct flyoutblock off`: a right-stick push now closes the wheel (the block was doing the work). `/fct flyoutblock on` puts it back.
7. **Held through the end.** Open the Hold ring while the last mob dies and keep it open: `/dump GetCVar("GamePadStickAxisButtons")` stays 1 until you let go.
8. Throughout: `taint.log` has no ForeverControllerTweaks line, and there is no "blocked" chat line.

### R10. The layout through a fight with a ring

`/fct debug` on. A warrior on the **Left = bars, Right = targeting** preset, with a ring on a cell.

1. **Before.** Out of combat, check L1 / L2 bring up the bars and R1 / R2 target, as the preset sets them.
2. **In the fight.** Pull a mob. Open the ring, cast from it, then keep fighting: L1 / L2 still bring up the bars and R1 / R2 still target, until the fight ends. `/fct status` in the fight says the layout is applied.
3. **Twice.** Open and use the ring a second and third time in the same fight: the layout stays.
4. **No ring on a cell.** Remove the ring from every cell and fight again: no `stick keys on for the fight` line, and the layout stays too.
5. Throughout: no Lua error and no "blocked" chat line.

### R11. Toggle rings on a Circle or Cross combo

`/fct debug` on. A Toggle ring on **L2 + Circle** and another, with Middle: **Use last**, on **L2 + Cross**.

1. **Circle closes.** Press L2 + Circle and let go of both: the ring stays open. Press Circle alone: it closes, nothing fires. Open it again and press L2 + Circle: it closes too.
2. **Cross uses.** Use a slot of the Cross ring once. Open it again with L2 + Cross and let go. Press Cross alone with the stick centred: the last slot fires and the ring closes. Open it again, aim at another slot, press Cross: that slot fires.
3. **Cross with nothing to use.** On the Cross ring with Middle: Cancel, Cross with the stick centred leaves it open; Circle closes it.
4. **Unchanged.** A Toggle ring on a D-pad cell still closes when its D-pad button is pressed again. A Hold ring on L2 + Circle still closes on the release with nothing aimed.
5. `/fct ringlog` shows `toggle open: PAD2 bound` (or `PAD1`) after each opening release.

### R12. Sync at login, no false "damaged" line

Sync on, on both computers, `/fct debug` on.

1. **Other computer.** Play on one computer and change something (a binding), then log out. Log in on the other: chat says "Synced from <computer> …" only, with no "The sync macros were missing or damaged" line.
2. **Same computer.** Log out and in again on that computer: neither line.
3. **Debug.** `/fct debug` lists one `sync: read …` line per read (found, none, corrupt or newer, and whether the macro list was loaded); a read before the list loaded says "reads again".

### R13. Forms and stances

`/fct debug` on. A Druid (Cat and Bear Form), a Rogue (Stealth) or a Warrior (stances), with a routed spell or ring on a face cell of the form's layer.

1. **In form.** Shift, then press the cell: the form's spell fires, and you stay in form. Right after shifting, and on page 2 and 3 too.
2. **Out of form.** Your normal bar's spell or ring fires.
3. `/fct status` shows a form line that matches the form you're in.
4. Throughout: no Lua error and no "blocked" chat line.

### R14. A fight pulled by a ring cast

`/fct debug` on. The **Left = bars, Right = targeting** preset, a Hold ring and a Toggle ring on cells, and a healer binding if you have one.

1. **Pull from the ring.** Cast from the Hold ring at a mob so the cast pulls it. For the whole fight, L1 / L2 bring up the bars and R1 / R2 target, and the crossbar glyphs match. `/fct status` in the fight says remap ours.
2. **Toggle ring open at the pull.** Leave the Toggle ring open and get pulled: it closes, and the layout holds as in step 1.
3. **Healer ring aiming at the pull.** The same: the ring closes, the layout holds.
4. **Moved modifier held at the end.** Hold L1 (your bar modifier) as the last mob dies. The bar stays up while you hold it, and goes away when you let go. `/dump GetCVar("GamePadStickAxisButtons")` says 0 a moment after.
5. **Two rings.** Hold one ring's button, press another ring's button, then let go of the first: nothing fires, and the second ring stays open until its own button's release.
6. **A window takes the pad.** Open a Hold ring, then open the bags or the map with its key: the ring closes, and Cross and Circle work in the window.
7. **Our window at the pull.** With the Controller Tweaks window open, get pulled: it closes with no "blocked" line, and no crossbar slot or macro changes.
8. **Reload in a fight.** `/reload` in combat, then `/fct status`: it says remap ours, and the glyphs are your layout's.
9. **Keyboard play.** Turn the Gamepad UI off (a ring still on a cell) and fight: `GamePadStickAxisButtons` never changes.
10. **Paddles** (DualSense Edge or Xbox Elite only). Give a paddle the left bar modifier, then play the same character on a pad without paddles: L2 is the left bar modifier.

### R15. Sync safety

Two computers, A and B, both on this version, sync on. `/fct debug` on.

1. **Newer change kept.** Change a binding on B, play a minute, log out. Log in on A, then on B again: B still has the change.
2. **Deleted profile.** On A, Settings → New profile, then sync to B (log in on B). Delete it on A. Log in on B: the profile is gone there too, and it doesn't come back on either computer after two more logins.
3. **Fresh character.** Sync off on B. Play an alt there that A has set up (its own profiles). Turn sync on: the alt gets A's profiles, not an empty Default.
4. **Later.** On a third setup, or after clearing sync on one computer, the first-sync question shows **Later**. Pick it: the question doesn't come back this session (not after a fight or a loading screen), and it asks again after the next login. Turn sync off while it waits: the question is gone.
5. **Readout.** Settings → Sync says "Uses n of 20 sync macros".
6. **With 1.5.4.** One computer on 1.5.4, the other on this version: the 1.5.4 one says sync is paused (a newer Controller Tweaks) and writes nothing. Update it: it syncs.

### R16. Keyboard chat

The on-screen keyboard in a chat box.

1. **Old whisper.** Type `/w <name> `, erase the line (Shift + erase), close. Open chat on party and type a line: it goes to party.
2. **Mid-line suggestion.** Type "see you later and more", move the cursor back after "later", take a line suggestion: the words after the cursor stay. Take a word suggestion before a space: one space, not two.
3. **Accents.** In a box with "über", a word suggestion on it replaces the whole word.
4. **First flick.** Close the keyboard with the right stick pushed, open it again, flick once: a letter types.

### R17. Small fixes

1. **Our macro on a keyboard bar.** Drag a Controller Tweaks game action (an `FCT:` macro) onto a keyboard action bar, `/reload` twice: it's still there.
2. **Undo.** Clear a cell on page 1, flip to page 2, More → Undo: the action comes back on page 1, and page 2 is unchanged. Clear a cell, switch profile: Undo isn't offered.
3. **Potions and food.** With no Best potion or Eat & drink bound, nothing changes. Bind one and press it: it uses your best one.

## S. 1.5.7

### S1. Built-in item actions

Put **Best healing potion**, **Best bandage**, **Eat & drink**, **Quest item** and **Mark next** on a crossbar slot, a remapped face button, a ring slot and a touch button. Press each: it uses the item (Mark next marks your target; its ninth press clears the mark, the tenth is skull again), in combat too, except Eat & drink. Best bandage with a friendly target bandages them, else you.

### S2. Auto-run

1. Put **Auto-run** on L3, R3 and a paddle without a role: each toggles auto-run on every bar, in combat too. Face and D-pad cells show it greyed with the reason.
2. Put another action on one bar of that button: every bar is free again.
3. Get on a vehicle: the button does nothing there.

### S3. Healer mode window

1. **Triangle → Healer mode…** opens the window; D-pad, Cross, Circle and the mouse work. Opening and closing changes nothing.
2. **Yourself:** let go in the middle: the heal lands on you, in and out of combat. **You** lights up while the stick is in the middle.
3. In a group, the name of who you aim at shows under the ring in class colour. Untick **Show the name of who you aim at**: it's gone on every Healer mode button.
4. Sync to a computer on 1.5.7-beta.2: the button there is in Healer mode with Cancel, and nothing errors.

### S4. Stay open

A Toggle ring set to **Stay open**: use a slot with the stick, with Cross and with a click: it fires and the ring stays, aimed at the middle. Circle, the button again and a click outside close it. A Hold ring is unchanged.

### S5. `/fct buttons`

`/fct buttons`, then press a face button, a paddle and a keyboard key: each prints a line; after 10 s it stops. In combat it refuses to start.

## T. 1.5.8

### T1. Healer mode: Stay open

1. In the Healer mode window, set **After a cast** to **Stay open**. Grey while Healer mode is off; not in the Touch tab.
2. In a group, press the button: the ring opens and stays. Cast on two party members in a row with the stick, then with Cross, then with a click: each casts and the ring stays, aimed at the middle.
3. Circle, the button again and a click outside each close it.
4. Set **Close**: holding and letting go casts as before.
5. On a crossbar slot, set Stay open in one spec and Close in the other; swap specs: each keeps its own.
6. Steps 2 and 3 in combat.

### T2. Rings: Cast on

1. In the Rings tab, a ring with **Show: Hold** and **Cast on: Stick release** (the default). Hold its button, aim at a slot, let the stick go: the slot fires and the ring closes. Again with the button on an L1 or R1 layer.
2. Same ring, hold the button, aim, let go of the button with the stick still out: the slot fires. Let go of the button centred: the ring's Middle (Cancel or Use last).
3. Set **Cast on: Button release**. Hold the button, aim, let the stick go: nothing fires, the slot stays lit. Aim at another slot and let go: that one is lit. Let go of the button: the lit slot fires.
4. Set **Show: Toggle**. Stick release: press and release the button, aim, let the stick go: it fires. Button release: same, the slot stays lit; Cross fires it.
5. Steps 1 to 4 solo and in a group, and in combat.
6. Stick keys: out of combat, with a ring on a button, `/dump GetCVar("GamePadStickAxisButtons")` says 1. Take the ring off every button (or leave the Gamepad UI): it says your old value. Put it back while holding L1: it changes only once you let go.
7. With the stick keys on out of combat, open the bags, the map and a vendor with the gamepad cursor: pushing either stick only moves the cursor or the camera as before.

### T3. Keyboard: L1 channel list

Open the on-screen keyboard in a chat box and type a word first.

1. **Solo:** press L1: the tab beside the keyboard (where the quick phrases are, on whichever side it is) shows "Channel" over Say, Yell and your numbered channels by number ("1. General" …), each in its chat colour, your current channel marked Now and focused. The footer shows Choose, Switch and Cancel. D-pad down to Yell, press L1: the line goes to yell, the word stays, the tab shows suggestions again, and Send yells it. Again with a numbered channel. D-pad past the bottom goes round to the top.
2. **In a party:** Party is listed (Raid in a raid, Instance in a dungeon finder group). Pick it and send.
3. **In a guild:** Guild is listed. Pick it and send.
4. **Whispers:** target another player of your faction: "Whisper <name>" is listed; an NPC, yourself or the other faction are not. Get a whisper from someone else: they're listed too, once if it's also your target. Set a focus on a third player: listed after them. Pick one and send.
5. **Cancel:** open the list, move, press Circle: nothing changes, the keyboard stays open and the line isn't sent.
6. **While open:** the sticks, the face buttons other than Circle, R1 and the triggers do nothing.
7. **In combat:** Say, Yell and numbered channels are grey and the D-pad skips them; Party, Guild and whispers can be picked, and send.
8. **Suggestions off** (Keyboard tab): the list still shows in the tab.
9. **Not a chat box:** in the bag search, L1 does nothing.
10. Shift, Symbols, R1 and the D-pad work as before when the list is closed. `taint.log` stays clean.

### T4. Keyboard: the leveling guide addon's current step (RestedXP)

With the guide window open, open the on-screen keyboard in an empty chat box, alone and then in a party (the lines go to party).

1. **Accept step:** "Picking up <quest>"; in a party also "Anyone need <quest>? Grabbing it now".
2. **Turn-in step:** "Turning in <quest>" and "Done with <quest>, turning in".
3. **Kill or collect step:** the quest lines name the step's quest and its objective count, even when you track another quest.
4. **Flight step:** "Flying to <place>, be there soon" and "Taking the flight path". Land: the lines follow the next step.
5. **Hearth step:** "Hearthing to <place>, back soon" and "Hearthing, brb".
6. **Go-to step:** "On my way to <subzone>"; in a party also "Heading out, follow me".
7. Close the guide window, or play without the guide installed: the old quest lines for the quest you track, nothing else changes. No Lua error in either case, and `taint.log` stays clean.

## U. Rotations

Take a character with a ready-made list (any class, damage or tank). Turn on `/console taintLog 2` first, and enemy nameplates for step 6.

1. **The tab:** open **Rotations** with L1 / R1 and with `/fct rotations`. No Lua error.
   - With no rotations yet, the focus starts on **New rotation**, and the text on the right says it has ready-made lists.
   - **New rotation** offers **My spells**, every list for your class, then **Empty**, each with an icon and a tip. A list whose main spell you don't know is grey, says "Learn ... first." and can't be picked. The note doesn't run into the name.
   - Pick **My spells**, on a low-level character too: it's selected, and the spells you know are on the right with their conditions. Do the same with a ready-made list.
   - A rotation that isn't on a button yet says so in its tooltip.
   - Cross on a spell: set **When**, move it up and down (the focus stays on it), remove it. **Add spell** shows spells only.
   - **And also** opens **Me**, **Target** and **Fight**. Tick a condition: the list stays open on it and the spell's row shows it. Tick its opposite: the first tick goes. Untick it again. A fourth tick is refused with a message. **Nothing else** clears them all. Every line has a tip.
   - Fill one with 20 spells: the list scrolls with the focus, and nothing runs into the conditions.
   - Rename it with the on-screen keyboard and with a real one.
   - It looks like the Rings tab. Take a screenshot of the tab, a spell's menu and the When list.
2. **On a button:** put the rotation on a face button from the picker's **Rotations** category. The button shows the icon of the spell the next press casts.
   - In Bindings its cell has a small circular arrow on the top right corner. So have a D-pad cell, a paddle cell and a Touch tab cell with a rotation, also with the Rotations module off.
   - Put a spell, a ring or a Healer mode spell there, or clear the cell: the arrow is gone. The green cross and the ring arrow are as before. The crossbar and the touch buttons never show the circular arrow.
3. **On a dummy or a mob:** tap the button. A damage-over-time spell is cast once and again near its end, the filler goes in between, and nothing is cast twice in a row by mistake.
   - **To start a fight**, on a caster: out of combat, keep tapping with a mob targeted. The long cast goes out once, and the next spell follows it while the bolt still flies. Start a second fight by letting a mob hit you: the long cast is skipped.
   - **When nearly instant**, on a shaman with Maelstrom Weapon (Lightning Bolt) or a mage with Heating Up (Pyroblast): the spell is cast once the buff has made it nearly instant, and not before.
4. A spell with a cooldown is used when it's ready and never holds up the rest.
5. **Change target:** the damage-over-time spells start again on the new one.
6. **Two or more enemies:** a spell set to **2+ enemies** switches on, and off again when one is left.
7. Stand out of range, turn away, run out of mana: once you're back, the rotation goes on by itself with the next taps.
8. **Target next enemy:** ticked, a press in a fight without a living target takes the nearest enemy. Unticked, it doesn't.
9. **After the fight:** the crossbar, rings, the game's own wheels, Back and Jump still work. No "action blocked" message.
10. Repeat 3 to 7 with the rotation on a touch button, and in a dungeon.
11. **Combat:** start a fight with the tab, a menu and the rename box open in turn: each closes. Nothing in a rotation can be changed during the fight.
12. **Module off:** untick Rotations in the AddOns list and `/reload`. The tab is gone, and the button that holds the rotation is grey in Bindings and does nothing.
13. **The next spell stays put:** watch the icon, and read `/fct rotlog` after each. It gives the reason for every change.
    - Walk out of a melee spell's range and back, then step back and forth at its edge. The icon changes once out and once in, and doesn't flicker.
    - Turn your back to the mob and tap for three seconds: the icon stays, and the log says "not facing, nothing benched". Do the same behind a wall.
    - Tap while running, with a spell with a cast time first on the list: the first instant spell is cast. Stop: the first spell is back at once.
    - With three enemies and a **3+ enemies** spell, turn the camera away and back within two seconds: the icon stays.
14. **The spell after next:** a small icon at the top middle of the rotation's button shows it.
    - It is round on a face button and square on a D-pad button. On a touch button it has the button's own shape. It looks like a small copy of the slot, and the slot's cooldown sweep and glow never cover it.
    - It is there for as long as the button shows a spell. While the same filler comes again and again, it shows the spell that comes after the filler. In a rotation of one spell, it shows that spell.
    - On a paladin, fight with Seal of the Crusader (Keep on target), Seal of Command, Judgement, Consecration (2+ enemies) and Holy Strike. The small icon never goes away. After Judgement of the Crusader, the button doesn't go back to the seal, unless the Judgement was resisted.
    - It is still in its place after a press, and after the bar expands and shrinks again.
    - No other button has one. Take the rotation off the button: the small icon goes with it.
15. **With nothing ready**, stand still by a mob and watch the button.
    - On a paladin with the Damage list: judge Seal of the Crusader, then use everything. While all of it cools down and the debuff is on the mob, the button shows the spell that is ready next, not Seal of the Crusader. The small icon shows the one after it.
    - On the same paladin with a new target and Judgement ready: the button shows Seal of the Crusader, the small icon Judgement.
    - On another class, with a list of spells that all have a cooldown: use them all. The button shows the one that is ready first and doesn't flicker while you wait.
16. **Cooldown on the button:** the rotation button shows the cooldown sweep of the spell it shows.
    - With everything on cooldown, the sweep runs on the button and ends when the spell is ready. When the icon changes, the sweep is the new spell's. It is round on a face button, square on the D-pad, and the same on a touch button.
    - Without enough mana, rage or energy, or out of what the spell needs, the icon is tinted like on a normal button.
    - Put a normal spell on the button instead: it has its own cooldown, nothing is left over. Turn the Rotations module off: a plain icon, no Lua error.
    - After a fight, `/reload`. `ForeverControllerTweaksDB.rotLog` in the saved file has the icon changes of that fight, each with its reason.
17. **The icon and the global cooldown:** watch the button in a fight, then read `/fct rotlog`.
    - Cast the filler just before a better spell is ready. The button shows the better spell at once, for the whole global cooldown. It doesn't show the filler first.
    - During a spell with a cast time, the button shows what comes after it. While you cast a filler that stays due, the icon stays.
    - When a cast goes out, the spell of the small icon moves to the button. After a filler that is cast more than once, it moves there when it is ready.
    - With everything on cooldown, or without mana for any spell, the icon is grey. It gets its colour back as soon as the spell can go out next.
    - Every icon line in the log ends with what caused it: `[cast]`, `[press]`, `[target]`, `[fight]`, `[rotation]`, `[ready]` or `[held]`. A `[held]` line is a change none of the others explains, so there are few of them.
18. **And also, in play:** a list of a filler and one spell above it, with these in turn. The icon and the press follow within half a second, without a flicker.
    - **In a fight**, then **Out of a fight**: the spell is cast in the fight only, then before it only.
    - **I have aggro** and **I don't have aggro**, in a group: the spell changes when a tank takes the mob and when you take it back.
    - **Target health under 20%** (then 35, 50 and 80) and **20% or more**: watch the mob's health bar while you fight. The spell comes in and goes at that mark. Do the same with your own health and mana, and with rage or energy.
    - **While moving**, **Stealthed**, **I have a pet out**, **In a group**, **Elite**, **Boss**, **Target is a player**, **Target is a caster** and one or two of the kinds, such as Humanoid: right with the condition and with its opposite.
    - Three at once: the spell is cast only while all three are true.
    - Aggro, health, mana and the kind again in a dungeon, in a fight. Write down any of them that no longer works there. It must be skipped then, in both forms, without a Lua error.
    - A character with rotations from an older version: its **And also** is still there, and **Boss or elite** still means both.
19. `/fct rotlog` prints the last presses and what each one tried. `taint.log` has no line naming ForeverControllerTweaks.

## Reporting results

In a pull request or issue, list the parts you ran and the controllers you used, and say whether `taint.log` was clean. Attach screenshots of anything that looks wrong, with character names and chat cropped out.
