# Forever Controller Tweaks user guide

This guide uses PlayStation names: Cross, Circle, Square, Triangle, L1/R1 and L2/R2. On Xbox those are A, B, X, Y, LB/RB and LT/RT. On Switch they're B, A, Y, X, L/R and ZL/ZR. The addon goes by position, so the bottom face button is always "Cross" here.

## How the crossbar works

WoW Forever's crossbar has a top bar plus three bars you open by holding modifiers. You can also hold a button for targeting:

| You hold | Game default | Left = bars, Right = targeting |
|---|---|---|
| nothing | TOP bar | TOP bar |
| L2 | LEFT bar | LEFT bar |
| R2 | RIGHT bar | HOSTILE targeting |
| L2 + R2 | BOTTOM bar | — |
| L1 | FRIENDLY targeting | RIGHT bar |
| R1 | HOSTILE targeting | FRIENDLY targeting |
| L1 + R1 | SHORTCUTS | — |
| L1 + L2 | — | BOTTOM bar |
| R1 + R2 | — | SHORTCUTS |

The addon moves these four roles (**left bar, right bar, friendly targeting, hostile targeting**) between L1, R1, L2, R2 and the back paddles. Holding both bar buttons always gives the bottom bar, and holding both targeting buttons gives shortcuts.

Each bar has eight buttons: the four face buttons and the four D-pad directions. The crossbar has three pages of bars.

## First start

1. Turn on **Options → Gamepad → Enable Gamepad UI (Beta)**.
2. Log in with your controller connected. A short guide opens.
   - If the game doesn't recognise the controller, the guide first asks which kind it is. See [Controller type](#controller-type).
   - **Not now** keeps the game's layout. The guide won't ask again for that controller. `/fct setup` runs it any time.
3. **Choose your layout:**
   - **Game default:** nothing changes.
   - **Left = bars, Right = targeting:** the left side opens bars, and the right side targets.
   - **Set it up myself:** press the button you want for each role, one at a time.
4. **Try it:** hold each button and watch what it opens light up.
5. **Face actions** (optional): put Jump, Interact, Back or Inspect, or any other action, on a first-page face button, or skip this.
6. **All set.**

## Opening the settings

- **On the controller:** hold **L2 + R2** and press **Create** (PlayStation), **View** (Xbox) or **Minus** (Switch). L2 and R2 here are the physical triggers, whatever your layout gives them.
- The addon's **minimap button**. Drag it to move it, or hide it from **More** (Triangle).
- The minimap **AddOns** menu.
- **Key Bindings → AddOns → Forever Controller Tweaks**, to put it on a key of your choice.
- `/fct` or `/controllertweaks`.

The settings open on the **Bindings** tab, and only out of combat. If combat starts while they're open, they close and offer to resume when combat ends.

In every window:

- **D-pad:** move the focus. Hold a direction to repeat. The sticks don't move the focus.
- **Cross:** select.
- **Circle:** back or close.
- **L1 / R1:** switch tabs: Bindings, Touch, Keyboard, Rings, Rotations, Tweaks and Settings (Touch, Keyboard, Rings and Rotations show only while that module is on).
- **Triangle:** **More**, the same menu on every screen: presets, undo, controller type and setup, Learn, keyboard settings (with the Keyboard module), minimap icon and reset.

The footer always lists the buttons you can use, and tooltips explain the focused item.

While a window is open, its buttons only drive the window, but your crossbar still shows your own bindings, on the page shown. A change you make shows there right away.

**Settings controls.** The settings rows use the game's own controls, one value per row. The **D-pad** always moves the focus, in all four directions, across rows and columns. On a **checkbox**, **Cross** turns it on or off. A **dropdown** works like the game's own settings: **Cross** opens its list under the value, **D-pad up / down** move through the options (hold to repeat), **Cross** picks one and **Circle** closes the list without a change. On a **slider**, **Cross** grabs it and **D-pad left / right** change the value (hold to repeat). **Cross** or **Circle** lets go and keeps the value; **D-pad up / down** let go and move on. While a slider is grabbed, Circle doesn't close the window. The footer and the tooltip say what Cross does: **Cross Change** on a dropdown or slider, **Cross Select** and **Circle Close** while a list is open, **◀▶ Change** and **Cross Done** while a slider is grabbed. With a mouse, click a dropdown to open its list, then click an option, or click anywhere else to close it. The Bindings page box is a dropdown too: it lists the pages, and L2 / R2 still flip them directly.

## Modules

Forever Controller Tweaks comes as the main addon plus four modules, all in the one download. In the game's **AddOns** list the modules sit under **Forever Controller Tweaks**:

| Module | What it adds |
|---|---|
| **Forever Controller Tweaks: Touch** | The touch bars and the **Touch** tab. |
| **Forever Controller Tweaks: Keyboard** | The on-screen keyboard, its suggestions, the **Keyboard** tab and the keyboard entries in More and Options. |
| **Forever Controller Tweaks: Rings** | Action rings, the **Rings** tab, `/fct rings` and **Open ring** in the action picker. |
| **Forever Controller Tweaks: Rotations** | Rotations, the **Rotations** tab, `/fct rotations`, `/fct rotlog` and the **Rotations** category in the action picker. |

The main addon (bindings, modifiers, glyphs, controller setup and the **Tweaks** tab) works on its own. To turn a module off, untick it in the AddOns list (or on the character screen's **AddOns** button) and `/reload`. Its tab, menu entries and commands go away; its settings stay saved and come back when you turn it on again. A module needs the main addon, so turning the main addon off turns them all off.

With **Rings** off, a button that holds **Open ring** does nothing. Its cell is greyed in Bindings and Touch, and its tooltip says the Rings module is off. The same goes for **Rotations** and a button that holds a rotation.

## Bindings

The controller is drawn in the middle, with one row per button at the window's edges, placed where that button sits on the pad. Each face and D-pad row shows the button's glyph and four cells, one per bar: top, left, right and bottom. At the top of each side are the bumper and trigger rows (and paddle rows, if your pad has paddles), where their roles are set. The focused row draws a gold line to its button on the drawing.

- **Pages:** the header shows **Page 1 of 3**. **L2 / R2** switch pages. You can also focus the page box, press **Cross** and pick a page from its list. If a stance or pet bar replaces a bar on that page, a note says so.
- **Each page has its own cells.** A ring, a game action or Jump on a crossbar cell belongs to the page you set it on, so the same button can open a different ring on each page. A page where that cell is empty keeps its own slot. The four first-page face slots (where Jump, Interact, Back and Inspect sit), back paddles and stick presses have no page: their cells are the same on every page.
- **Cross on a face or D-pad cell** opens the action picker.
- **Square** clears a cell. **More → Undo** puts back the last clear.
- **Cross on a bumper or trigger row** opens its role list. See [Modifiers](#modifiers).
- A back paddle with no role gets four cells too. See [Back paddles](#back-paddles).
- On a cell that holds the game's own action, **Restore default action** puts it back after a change.

### Any action on any button

Every face and D-pad cell, on every bar, can hold:

- spells and pet spells, items, toys, mounts and equipment sets;
- your macros;
- game actions: Bags, Map, **Toggle FPS**, Target nearest enemy, Extra action and more;
- **Jump, Interact, Back and Inspect**. Interact keeps hold-to-loot, and Jump keeps swim up and stop;
- key bindings from other addons, from the **AddOns** category (for example WellMet);
- **Open ring** for any of your [action rings](#rings).

To clear your target with one press, put **Clear target** (Targeting category) on any face or D-pad button, back paddle, touch button or ring slot. Start keeps opening the menu wheel, as it always does.

A moved action looks and works like a native slot. It shows cooldowns, range, mana, charges, proc glow and its tooltip, and you can click it with the mouse.

In a vehicle, or while a pet or possess bar is up, the face buttons keep the game's own actions.

### Back paddles

On a pad with back paddles (Xbox Elite, DualSense Edge), each paddle is either a modifier or an action button.

- **Modifier:** give it a role (Left bar, Right bar, Friendly or Hostile targeting) like a bumper or trigger. It then shows as a role row.
- **Action button:** set its role to **None** (the role list says "use it for actions"). The row turns into four cells, one per bar, like a D-pad row. Each cell takes anything from the action picker, for example Jump on the paddle alone and a heal on **RT + paddle**.
- On a paddle's cell, **Triangle → More** has the paddle's role list first. Giving a role to a paddle that holds actions asks first. The actions stay saved and come back when you set the role to None again.
- A paddle's cells are the same on every crossbar page, since a paddle has no crossbar slot. A bar with an empty cell does nothing on that paddle. A shown targeting bar or stance bar doesn't change what a paddle does.
- In a vehicle, an override or possess bar, or a pet battle, the paddles do nothing, like the moved face actions.
- Paddle rows show only when the addon knows your pad has paddles: an Xbox Elite or DualSense Edge, or any pad whose paddles you taught it with **Detect controller buttons**.

### L3 and R3

Pressing a stick can hold actions too. **L3** has a row at the bottom of the left column and **R3** at the bottom of the right one (on Xbox and Switch they're named LS and RS), each with a cell per bar, like a back paddle without a role.

- The cells are the same on every crossbar page.
- A stick press is taken over only while one of its bars holds an action. While one does, its empty bars do nothing. Clear every bar and it's the game's again: **L3** auto-runs and **R3** pings.
- While nothing of yours is on a stick press, its cells show the game's own action (**Auto-run**, **Ping**) on every bar.
- A ring set to **Dynamic** opened from a stick press aims with the other stick.
- The touchpad click can't hold actions: it stays the game's (Select), since the game doesn't let addons bind it.

### Auto-run on another button

**Auto-run** (Movement in the action picker) can go on a back paddle without a role, **L3** or **R3**.

- It takes the whole button: the same on every bar, since the game runs Auto-run only from a button of its own. Pick another action on any of its bars, or clear it, and every bar is free again.
- Face and D-pad cells show it greyed, with the reason. Touch buttons and ring slots don't offer it.
- Works in combat. In a vehicle, an override or possess bar, or a pet battle, it does nothing, like the other moved buttons.

### Action picker

- **L1 / R1** switch categories: Spells, Items, Mounts, Macros, Movement, Targeting, Combat, Windows, Misc, AddOns, Rings and Rotations.
- **L2 / R2** page through long lists. Hold the D-pad to scroll faster.
- **Cross** assigns the action, **Triangle** shows its details, **Square** clears the cell, and **Circle** closes the picker.
- An entry that can't go on this cell is greyed out. Select it to read why.

**Spell ranks.** A spell with several ranks shows as one row. Cross opens its ranks page:

- **Highest Rank** always casts your best rank, and moves up by itself when you learn a new one;
- or pick one specific rank, for example a cheap low rank for healing.

Circle goes back to the list.

### Where actions are stored

- Actions on the game's own crossbar slots go straight into those slots, as if you had dragged them there.
- Actions moved onto other face or D-pad cells, and touch bar buttons, are stored in **empty** slots of keyboard action bars 6–8 (slots 145–180). The Gamepad UI never shows those bars. Only empty slots are used, and they're freed when you clear the cell. If you play with a keyboard and use those bars, you'll see them there.
- Game actions are small macros named `FCT:Bags`, `FCT:Map` and so on. The addon creates them in your account macros (or character macros when those are full) and deletes one only when no character uses it any more. Your own macros are never changed, even one you name `FCT:…`.
- Bindings are saved per character and per profile (see [Profiles](#profiles)), whichever controller you play with. Touch buttons are too; rings are saved per character.

## Modifiers

Roles are set on the Bindings screen, in the bumper, trigger and paddle rows at the top of each side. Press D-pad up from the top face or D-pad row to reach them.

- **Cross on a row** opens the role list: Left bar, Right bar, Friendly targeting, Hostile targeting or None. If another button already has that role, the two swap, and a note under the drawing says so.
- **Presets** are first in **More**: **Game default** and **Left = bars, Right = targeting**. The header names the active one, or **Custom** for your own roles.
- **More** also has:
  - **Setup guide:** runs the first-start guide again. Its "set it up yourself" step runs on the Bindings screen.
  - **Controller type:** PlayStation, Xbox, Switch or Custom. See below.
  - **Detect controller buttons** and **Reset detection:** see [Controller setup](#controller-setup).
  - **Learn controller:** use it if a bumper or trigger does the wrong thing. Press each button when asked, and the addon learns which raw input it sends.
  - **Reset:** the game's default roles and face actions in this character's profile. Your crossbar actions stay.
  - **Show / Hide minimap icon.**

## Touch

Two bars of tap buttons on the left and right edges of the screen, for playing through Steam Link on a phone or tablet: a tap there is a click. They're **off** until you turn them on.

- **On / Off** and **Show** are the first rows under the preview. Show can be **Always**, **Gamepad UI** (while it's on), **In combat** or **Never**.
- The middle shows your screen with both bars at their real size and place.
- The edge columns list each bar's buttons, with four cells per button: one per bar (top, left, right, bottom), like the Bindings rows. A tap uses the action for the bar your modifiers have open. An empty cell hides its button on that bar. **Cross** opens the action picker, **Square** clears a cell.
- **Slots x / 36** counts the hidden action slots (keyboard bars 6-8) your touch buttons and moved actions use. If none is free, a new action still works, but without a live cooldown until one frees up. If your own actions sit on those bars, **Free up slots** next to the counter lists them and, after you confirm, clears them from there (the actions themselves stay in your spellbook, bags and macros).
- Under them, switch between **Left bar** and **Right bar**, then change that side's settings (sliders: **Cross**, then D-pad left / right; dropdowns: **Cross**, then pick from the list): buttons per bar (1–12), button size, spacing, distance from the edge, up / down, opacity, **Shape** (Circle or Square) and **Empty buttons** (Hide or Show).

Touch buttons look and behave like native crossbar slots, and they work in combat. What each button does is saved per character and per profile, like bindings: a new profile starts with empty buttons, and **Copy profile** copies them. The bars' size, place, shape and On / Show are one setting per character, the same in every profile.

## Keyboard

An on-screen keyboard for chat and text boxes, while the Gamepad UI is on. It opens when a text box gets the focus: with **Open → With the controller** only when you're using the controller, or **Always**.

- **Typing:** the letters sit in clusters of four around the disc. Point a stick at a cluster and press the face button for the letter. Hold **L2** for Shift, **R2** for Symbols, both for more symbols. They stay on L2 and R2 whatever modifier layout you set up. The hub has Space, Send, Erase and Close, each on a face button.
- **Suggestions** show in the tab beside the disc. **D-pad up / down** choose, **R1** inserts. A word goes in with a space, so pressing R1 again takes the next word.
  - An empty chat box shows quick phrases for where you are and what's happening: 147 built-in lines for 31 situations plus **Always**, such as a ready check, a resurrect, a dungeon, a city or your guild.
  - Lines aimed at you in chat get replies (76 of them), on the right channel. 31 rules recognise 165 phrases and words, such as "inv?", "LF healer" and "ready?".

  - The quest you follow adds its progress, at most two lines: "Need 5 more Wolf Pelts", "Done with the quest, turning in".
  - With the leveling guide addon's current step (RestedXP) open, quick phrases follow it: picking up or turning in a quest, flying, hearthing or heading somewhere, said in group chat when you're grouped. On a kill or collect step, the step's quest is the one the lines talk about.
  - While you type: word completion, a correction for a typo, the next word (it learns how you write), and shorthands such as lf, brb and omw.
  - Other boxes get their own list: item names in bag search, names in mail "To" and /who, nothing in number boxes.
- **Your own quick messages:** **Quick messages** button at the top right of the Keyboard tab. The situations are on the left (**Always** shows everywhere, the number is how many lines of your own it has); **D-pad up / down** pick one, **right** goes to its lines: yours first (marked **Yours**), then the built-in ones, then **Add a line**, which you type with the keyboard; **Send** saves, **Close** cancels. On your line, **Cross** edits, **Square** deletes, **Triangle** picks it up to move. **Square** on a built-in line hides it; **Restore hidden built-in lines** brings them back. Up to 20 of your own per situation. The suggestion list beside the keyboard shows the fill-ins (such as `{target}`, your target's name) with what each gives right now; type `{` or a fill-in's first letters to narrow them, **R1** puts one in. Your lines come first in that situation's suggestions, and hidden built-in lines are left out. Reset keyboard to defaults keeps them.
- **L1:** opens the list of channels you can speak in beside the keyboard, where the quick phrases are: Say, Party, Raid or Instance, Guild, a whisper to your target, the last person who whispered you and your focus, Yell, then your numbered channels, up to 8, each in its chat colour. **D-pad up / down** picks, **L1** again switches, **Circle** cancels. In combat, only party, raid, instance, guild and whispers can be picked.
- **Sending chat:** **Send** puts your line out through the addon's own secure button, so the game's chat box itself is never written to. The keyboard closes, and the chat box stays open and empty; one more **Circle** closes it. Any Chat Style (Classic or IM) works. A slash command other than a channel switch stays in the box with a note.
- **In combat** only party, raid, instance, guild and whispers can be sent. A say, yell or channel line stays in the box with a note, and you send it after the fight.
- Nothing is ever sent for you, and nothing leaves your PC. Words are learned only from chat you send.
- **Keyboard tab:** **On**, **Open** (With the controller or Always), **Layout** (Ring or Compact), **Scale** and **Word suggestions**, with a preview of the keyboard. **Reset keyboard to defaults** is in **More** (Triangle). The keyboard places itself between the text box and the screen centre, clear of the chat and your bars, and its buttons are fixed.
- A few boxes the game blocks addons from typing into (the Options search, the Group Finder's boxes, spellbook search) are left to a real keyboard; the keyboard says so instead of opening. Slash commands other than channel switches (`/s`, `/p`, `/g`, `/w` …) need a real keyboard.

## Rings

Radial menus of actions you build yourself. Open the **Rings** tab, or `/fct rings`. Each character has its own rings (characters are told apart by their unique game ID, not their first name); a new character starts with none. **Arrow on ring buttons** is one setting for all of them.

- **New ring** adds one, up to 12. **Triangle** opens **Rename**, **Icon** (a grid of every macro icon) and **Delete** for the selected ring; **Square** on a ring renames it too.
- **Slots:** 4 to 8. **Cross on a slot** opens the action picker: spells (with Highest Rank), items, toys, mounts, macros, game actions and other addons' bindings.
- **Stick:** which stick aims, per ring. **Right** (the default for a new ring), **Left**, or **Dynamic**: a ring opened from a D-pad button aims with the right stick, one opened from a face button with the left.
- **Show:** how the ring stays up, per ring.
  - **Toggle** (the default): a press opens the ring, and it stays open until you use a slot, press its button again or press **Circle**.
  - **Hold:** the ring shows only while you hold its button.
- **After a pick** (Toggle rings only): **Close** (the default) closes the ring when you use a slot. **Stay open** keeps it up, aimed back at the middle, so you can use another slot; **Circle**, its button again or a click outside closes it.
- **Cast on:** **Stick release** (the default): aim at a slot and let the stick go to use it. **Button release**: the stick only aims; letting go of the button (Cross on a Toggle ring) uses the slot you aimed at last. Healer mode rings always use Stick release; touch rings are tapped.
- **Style:** how the ring looks, per ring. **Full** (the default) is the game's radial wheel, with each slot's name. **Compact** is the small round picker the game uses for flyouts (the aura and stance picker). It opens on the crossbar button you pressed, with the ring's icon and that bar's modifier buttons in the middle; the slot you aim at gets the highlight and an arrow points at it. From a touch button it opens in the middle of the screen. Both aim the same way.
- **Middle:** what letting go in the middle does, per ring. **Cancel** (the default): nothing. **Use last**: the slot you used last on this character fires (a Hold ring let go in the middle, or **Cross** with nothing aimed), and the buttons that open the ring show its icon. The ring's middle shows it too while nothing is aimed. Changing or emptying that slot forgets it. A Toggle ring still only opens on its button. You can also switch it from a button that opens the ring: **Triangle** on the cell in Bindings or Touch has a **Middle** row; it changes the ring itself, for every button that opens it.
- **Using a ring:** put **Open ring** on any face, D-pad or touch cell in Bindings or Touch. In **Full** the ring looks like the game's own radial menu. With **Cast on: Stick release**, flick the stick to a slot and let the stick go to use it. Letting go of the button and the stick at the same moment uses it too.
  - **Toggle:** **Cross** uses the lit slot. Letting go of the button while aiming uses the slot; with nothing aimed the ring stays open, so you can still aim. **Circle**, a stick press or the ring's button again closes it without using anything.
  - **Hold:** let go of the button to use the slot you aim at. With nothing aimed, the ring just closes.
  - If the stick was already pushed when the ring opened, that slot isn't used until you centre the stick or move it off that slot.
- While a ring or Healer mode sits on one of your buttons, the addon keeps the game's stick-as-buttons setting (`GamePadStickAxisButtons`) on, in a fight and out of it, so a ring fires on the stick's let-go on any bar, L1 and R1 ones too. Your own value goes back when no button holds a ring or Healer mode any more, or when you leave the Gamepad UI. It never changes mid-fight, nor while you hold a button your layout moves (say L1 as a bar modifier): it waits for you to let go. The game's own flyouts keep working meanwhile. The other stick works as usual meanwhile: the left stick walks and runs, the right stick moves the camera. The aiming stick is held back after release until it's centred, while you cast or channel what it fired, or for a second at most. Works in combat.
- **Arrow on ring buttons:** every button that opens a ring wears the game's small flyout arrow at its top edge (on the crossbar, in Bindings and on touch buttons); it hides while that ring is open. On by default; untick **Arrow on ring buttons** at the foot of the ring list to turn it off for all your characters.
- **On a touch button:** a tap opens the ring, a tap on a slot uses it, a tap outside closes it.
- **With the mouse,** as with the game's own flyouts: move the pointer over a slot of any open ring and it lights up with its tooltip; click it to use it, right-click to close the ring. On a **Hold** ring, letting go of the button with the stick centred uses the slot under the pointer; a pushed stick wins. The pointer counts once you move the mouse, so a cursor resting where the ring opens doesn't aim. Works in combat.
  - **Opening it with the mouse:** click a crossbar button that opens a ring (or one in Healer mode) to open it, as a tap on a touch button does: it stays open until you click a slot, the button again or anywhere outside it. **Compact** opens on that button, **Full** in the middle of the screen. Hover the button for a tooltip with the ring's name (in Healer mode, the spell's). On every crossbar page, in combat too.
- Slots show cooldowns, charges, range and whether they're usable. Rings are shared by all your characters and use no hidden action slots.
- `/fct ringlog` prints the last ring events. Add those lines to a ring bug report.
- `/fct debug on` keeps a debug log; `/fct debug show` prints its newest lines in chat (`/fct debug show 30` for more, up to 50).

## Rotations

A rotation is a list of spells on one button. Each press casts the first spell on the list that is due. Open the **Rotations** tab, or `/fct rotations`. Each character has its own rotations, up to 20, with up to 20 spells in each.

- **New rotation** offers **My spells**, every ready-made list for your class, then **Empty**.
  - **My spells** is made from the spells you know now, at any level. It doesn't add the ones you learn later: add those yourself, or make a new one.
  - A ready-made list is grey until you know its main spell, and says which one to learn. It leaves out the other spells you don't have yet.
  - Lists by class: Warrior **Arms**, **Fury**, **Tank**; Paladin **Damage**, **Tank**; Hunter **Ranged**, **Melee**; Rogue **Assassination**, **Combat**, **Subtlety**; Priest **Shadow**, **Holy damage**; Shaman **Enhancement**, **Elemental**; Druid **Cat**, **Bear**, **Balance**; Warlock **Affliction**, **Demonology**, **Destruction**, **Many enemies**; Mage **Arcane**, **Fire**, **Frost**, **Many enemies**.
  - A rotation doesn't change when you learn a new main spell: make a new one.
- **Triangle** opens **Rename** and **Delete** for the selected rotation; **Square** on a rotation renames it too. Deleting it clears every button that holds it.
- **The spells** are on the right, in the order a press tries them. **Add spell** opens the action picker with your spells. **Cross** on a spell opens its menu: **When**, **And also**, **Move up**, **Move down** and **Remove**. **Square** removes it at once.
- A spell always casts the highest rank you know. One this character doesn't know is grey and skipped.
- **Using it:** put the rotation on any face, D-pad, paddle or touch cell in Bindings or Touch (the picker's **Rotations** category). Tap the button for every cast. Its icon is the spell to cast next. During a cast or the global cooldown, it is the spell for the moment that ends. With nothing ready, it is the spell that is ready next, in grey. A small icon at the top middle of the button shows the next different spell. If no other spell comes within 30 seconds, it shows the one a press casts after this one, even if that is the same spell again. In Bindings and the Touch tab, a cell that holds a rotation has a small circular arrow on its top right corner.
- **Target next enemy**, under the spells, is a setting of the selected rotation: in a fight with no living target, a press targets the nearest enemy first. Off by default.

**When** says what must be true for a spell to be cast. Every spell must also be off cooldown, in range and something you can pay for. The list shows only what fits your class and the spell:

| When | Casts |
|---|---|
| When ready | whenever it can be cast |
| Keep on target | when its effect is missing from the target or about to run out |
| Keep on me | when its buff is missing from you |
| With (a buff) | while you have that buff, such as Shadow Trance |
| 1+ to 5+ combo points | with that many or more (rogue, druid). A finisher that leaves an effect, such as Slice and Dice or Rupture, also waits until that effect is gone |
| 2+ to 5+ enemies | with that many enemies or more in range |
| 1 enemy | with no more than one enemy in range |
| 30+ rage | with 30 rage or more (warrior, druid) |
| Once per fight | once in every fight |
| To start a fight | once, only before the fight has started. Good for a long cast. Only under **When**, not under **And also** |
| When nearly instant | when a buff has cut its cast time to under a third, such as a Lightning Bolt with five Maelstrom Weapon. Only under **When**, for spells with a cast time |
| Target is casting | while the target is casting a spell |
| Boss or elite | when the target is a boss or an elite |

**Keep on target** on a paladin's Seal of the Crusader, Light, Wisdom or Justice casts the seal to be judged: when what its Judgement leaves is missing from the target and Judgement is ready. After Judgement, your other seal comes back.

**And also** adds up to three further conditions. The spell is cast only when all of them are true. Tick them in the lists **Me**, **Target** and **Fight**. **Nothing else** takes them all off again. Most come with their opposite, and ticking one unticks the other:

| And also | Opposite |
|---|---|
| I have aggro (the target attacks you) | I don't have aggro |
| My health under 30, 50 or 80% | My health 30, 50 or 80% or more |
| My mana under 20, 50 or 80% (rage or energy when you use that) | My mana 20, 50 or 80% or more |
| 30+ rage, 1+ to 5+ combo points | Under 30 rage, fewer combo points |
| While moving | Standing still |
| Stealthed | Not stealthed |
| I have a pet out | No pet out |
| In a group | Not in a group |
| Target health under 20, 35, 50 or 80% | Target health 20, 35, 50 or 80% or more |
| Target is casting | Target isn't casting |
| Boss or elite | Normal enemy |
| Elite (not a boss) | Not an elite |
| Boss (a skull instead of a level, or a world boss) | Not a boss |
| Target is a caster (it uses mana) | Target isn't a caster |
| Target is a player | Target isn't a player |
| Target is a Beast, Dragonkin, a Demon, an Elemental, a Giant, Undead, a Humanoid or Mechanical | Target isn't one |
| In a fight | Out of a fight |
| 2+ to 5+ enemies | Fewer enemies, or 1 enemy |

In dungeons the game can hide aggro, health, mana and the target's kind from addons. A spell with such a condition is skipped then, whichever of the two you ticked.

Why the next spell changes, apart from a cast, a cooldown or a buff:

- **Range:** a spell is skipped once its target has been out of its range for a moment, while another spell of the rotation still reaches.
- **Moving:** spells with a cast time and channeled spells are skipped while you move. They come back when you stop.
- **Enemies nearby:** the count goes up at once. It goes down two seconds after enemies die, leave or go out of view.
- **A spell the game refused:** it is skipped for 2 to 8 seconds. Facing away, no line of sight, moving, or being stunned or silenced doesn't count: the same spell stays next.

`/fct rotlog` shows the reason for each change.

Limits:

- It never casts by itself: no press, no cast.
- It is new, and a game patch may stop it from working. You can turn the Rotations module off on its own.
- The enemy counts need enemy nameplates on.
- Spells only: no items, macros or pet spells. A rotation can't go in a ring.
- Rotations are changed out of combat only.
- They stay on this computer: sync, **Export** and **Import** leave them out.
- `/fct rotlog` prints the last presses and what each one tried. Add those lines to a rotation bug report.

## Healer mode

Any button that holds a heal can open a ring of your group instead: aim at someone and let go to cast on them.

- **Turning it on:** in **Bindings** focus the cell and press **Triangle**: **Healer mode: Off…** is the first row in More. Pick it to open the **Healer mode** window for that button, then tick **Healer mode**. In the **Touch** tab it works the same on a touch button. A green cross marks the button in Bindings, in Touch and on your crossbar.
- **What can use it:** spells, spell groups (Highest Rank) and items. Anything else shows the row in grey, with what the button holds.
- **A crossbar slot:** turning it on keeps the spell where it is, and the ring always casts whatever spell is on that slot. Healer mode belongs to the button, its page and your current spec: the other pages and your other spec keep their own. A damage spell on the slot casts normally; Healer mode comes back when a heal is there again. Turn it off and the slot casts on your target again.
- **Using it:** hold the button (with **Stay open**: press it). A small round ring opens on it, with the spell in the middle and 7 places: **You** at the top, then **Party 1** to **Party 4**, **Target** and **Focus**, clockwise. In a raid the party places are your own subgroup. Aim with the right stick on a D-pad button or a paddle, the left stick on a face button. The person you aim at gets the gold border and the game's own tooltip. Let go to cast on them; let go in the middle and nothing is cast.
- **Who can be picked:** anyone there who can be helped, dead allies too (for a resurrection). An empty place, a hostile target or a missing focus can't be picked, and nothing is cast there.
- **Each place shows** the portrait, a health ring in the class colour, the role icon, and:
  - incoming heals as a teal stretch after the health;
  - a shield as a thin outer arc;
  - a heal absorb as a darker stretch at the end of the health;
  - a red pulse under 30% health;
  - a tinted glow and the type icon when they have a debuff you can dispel.
- **The Healer mode window** shows the button's spell, and:
  - **This button:** **Healer mode** on or off, and **Middle**, what letting go in the middle does (in Bindings):
    - **Cancel** (the default): nothing is cast.
    - **Last target:** casts on the place you last healed with that button (it remembers the place, like Party 2, not the person). If that unit can't be helped now, nothing is cast.
    - **Yourself:** casts on you.

    While you hold the ring with the stick in the middle, that place lights up with its tooltip. **Cross** with nothing aimed does the same. Per button and per character.

    **After a cast** (in Bindings):
    - **Close** (the default): the ring shows while you hold the button.
    - **Stay open:** a press opens the ring and it stays after each cast, aimed back at the middle. **Circle**, the button again or a click outside closes it.
  - **All Healer mode buttons:** **Show the name of who you aim at**. Under the ring, the name of the person you aim at (or who letting go in the middle casts on) shows in their class colour; near the bottom of the screen it shows above the ring. On by default; for every Healer mode button of this character.

  The D-pad, **Cross** and **Circle** work as in the settings tabs; **Circle** closes it. The mouse works too.
- **Touch:** a tap opens the ring, a tap on a place casts there.
- **Mouse:** point at a place to see that person's tooltip, click it to cast on them. Letting go of the button with the stick centred casts on the place under the pointer.
- Apart from the window's settings it always shows while held and always aims with the stick for that button. It works in combat; switching it on or off is out of combat. It needs the Rings module.

## Tweaks

Small conveniences, on the **Tweaks** tab (the one before Settings). **Each one is off until you turn it on** (except the sort bags key), they're saved for all your characters, and they work only while the Gamepad UI is on. The tab has four columns; hover or focus a row for its tooltip.

### Bags & vendors

- **Sort bags button:** a Sort button on your bags. With the controller, use **Clean Up** in the bag menu, or the picker's **Sort bags** action.
- **Sort bags key:** while your bags are open, a stick press sorts them: **L3** (the default, on from the start), **R3** or **Off**. With the bags closed the stick works as usual. Not with a shoulder or trigger held. While it works, the bags' controller footer shows an **L3 Sort** (or **R3 Sort**) prompt at its end.
- **Sell junk:** sells your grey items when you talk to a merchant. One chat line lists what sold and for how much.
- **Repair:** repairs your gear at a merchant who repairs. **Use guild funds first** pays from the guild bank when the guild allows it, else from your own money.
- **Buy a full stack:** a **Stack** button on stackable merchant items (for touch and mouse). With the controller, put the picker's **Buy a full stack** action on a button and press it while the cursor is on the item. A stack that costs 150 gold or more is left to the game's own Multi-buy, which asks first. It says when the item is sold out, and buys only what your money covers.

### Quests & NPCs

- **Skip one-option talk:** when an NPC offers only one thing, it's picked for you: a single quest, or a vendor, trainer, flight map or bank. It never picks a teleport, an event start, a story skip, an option that costs money, or an ignored quest. Once per conversation.
- **Trainer: Learn all:** a **Learn all** button on the trainer for every skill you can afford.
- **Mail: Open all:** an **Open all** button on the mailbox. It skips cash-on-delivery mail and stops when your bags are full.

### Rumble

- **Rumble on events** turns it on. **Strength** sets how strong every rumble is (10% to 100%); **Triangle** on it plays a Double tap.
- Each group has its own pattern: Tap, Double tap, Triple tap, Long buzz, Heartbeat, Ramp up, Fade out, or **Off**. **Cross** opens its list; picking one plays the new pattern once. **Triangle** plays it. On the rumble rows Triangle is the test, so More is a row away.

| Group | Rumbles for | Starts as |
|---|---|---|
| Group | a ready check, a group invite, a summon, a resurrection offer | Double tap |
| Whisper | someone whispers you | Tap |
| Trade & duel | a trade or duel request | Tap |
| Danger | you die, get stunned or feared, gain aggro, or your cast is interrupted | Long buzz |
| Enemies | an enemy player's name plate shows (needs enemy name plates on) | Double tap |
| Rare nearby | a rare on the minimap or by its name plate | Heartbeat |
| Level ups | a level up or an achievement | Ramp up |
| Procs | a spell on your bars lights up, your target dies, or you land a critical strike (solo) | Off |

- Only events you still have to answer rumble: an invite or duel a tweak already answered doesn't.
- Busy events wait before they rumble again: whispers, invites and trades 3 seconds, enemy players 10.
- The game's own vibration setting isn't read, so turn Rumble on events off if you don't want it.

### Controller

- **Low battery warning:** one chat line when the controller's battery runs low.
- **Battery on the minimap:** a round button on the minimap's ring, next to the others, with the controller's charge. Hidden for pads that don't report one.
- **Rare nearby alert:** a line on screen and a rumble when a rare is near. Once per rare, never in a fight, on a flight or while dead.
- **Light bar:** **Game default**, **Class colour**, **Custom** or **Off** (the light goes dark, which saves battery), with **Colour** picking one of 10 colours. **Combat flash** turns the light red while you're in combat. For pads with a light bar, such as the DualSense; Steam may take the light over.

### Camera

- **Camera zoom:** minus moves the camera closer and plus farther, 2 yards a press, with the distance now between them. Click or tap them, or press Cross, then D-pad left / right (hold to repeat). It moves the camera at that moment only: nothing is saved, and the addon never moves your camera when you log in.

### Loot & gear

- **Fast loot:** takes all loot at once. Bind-on-pickup items still ask; with full bags only coins are taken.
- **Pass on unusable rolls:** passes on armour or weapons your class can never use. When it's unsure, you roll.
- **Upgrade arrows:** a green arrow on gear with a higher item level than what you wear there, in your bags, the loot window and loot rolls.
- **Wear quest rewards:** after a quest, an upgrade reward gets a card for 10 seconds. Hold the top face button (Triangle) for a second to wear it, also while the quest window is still open: its ring fills as you hold, like the game's own hold prompts.

### Group & social

- **Accept friend & guild invites:** joins a group when a friend, Battle.net friend or guild member invites you. Never a role check, a quest session invite, or an invite that would drop your dungeon or PvP queue.
- **Decline duels:** turns down every duel request.
- **Accept resurrect and summon:** out of combat only. A resurrection is accepted unless it brings resurrection sickness. A summon is accepted only from a friend or guild member, and never while you're inside an instance.
- **Whisper alert:** a card with who whispered you and how the message starts.

### Picker actions

These are in the action picker for any face, D-pad or paddle cell, touch button or ring slot:

| Category | Action | What it does |
|---|---|---|
| Combat | **Cancel** | Stops a cast, a ground target, and clears your target |
| Combat | **Best healing potion**, **Best mana potion**, **Best grenade** | Uses the best one in your bags you can use; works in combat |
| Combat | **Best bandage** | Your best bandage, on your friendly target, else on yourself; works in combat |
| Movement | **Look behind (hold)** | The camera turns round while you hold the button |
| Movement | **Auto-run** | The game's auto-run; only on a paddle, L3 or R3, and it takes the whole button |
| Targeting | **Mark next** | The next raid mark on your target, in kill order (skull, cross, square…), then a press that clears it, in combat too; back to skull after combat |
| Misc | **Sort bags** | Sorts your bags |
| Misc | **Buy a full stack** | Buys a stack of the merchant item under the cursor |
| Misc | **Eat & drink** | Your best food, and your best drink if you use mana; out of combat |
| Misc | **Quest item** | The item of the quest you follow, else of the nearest quest that has one |
| Misc | **Track nearest quest** | Tracks the nearest quest; press again for the next nearest |
| Misc | **Ready check**, **Pull countdown (5 s)** | The game's ready check and a 5-second countdown |
| Misc | **Minimap zoom** | Zooms the minimap in step by step, then back out |
| Misc | **Zoom in**, **Zoom out** | The camera one step closer or farther; hold to keep zooming. In combat too |

The two "(hold)" actions work while you hold the button. On a touch button or ring slot a tap turns them on and off, and a tap on Zoom in or Zoom out is one step. The potion, grenade and food actions find items by their English names, so they need an English game client.

## Glyphs

The addon redraws the button hints so they match your layout: the glyphs under each bar, the class prompts, the targeting markers and the on-screen legend. When both targeting roles are on one side, that side's marker splits in two, friendly on top and hostile below. A moved action shows its icon on its new button.

The glyph style follows your controller: Xbox letters, PlayStation shapes or Nintendo.

**Interact prompts in the world** (over NPCs, herbs, ore and chests) always show the game's default Interact button, even after you move Interact. The game draws them from its own locked binding, which addons can't change. The addon tells you once when you move Interact. To hide those prompts, set **Options → Accessibility → Interact Key Icons** to **None**.

## Controller type

If the game doesn't recognise your pad, the addon asks which kind it is, with four cards:

- **PlayStation:** Cross, Circle, Square, Triangle; L1 and R1, L2 and R2.
- **Xbox:** A, B, X, Y; LB and RB, LT and RT. Suggested for controllers on Steam Link.
- **Switch:** B, A, Y, X; L and R, ZL and ZR.
- **Custom:** press each button once. This starts controller setup.

Change it later in **More → Controller type**, or with `/fct family xbox` (`playstation`, `switch`, or `reset` to forget it).

## Controller setup

Use this for a controller the cards don't cover, or one whose buttons come out wrong. Open it with `/fct detect`, **More → Detect controller buttons**, or the **Custom** card.

1. **Let go of the controller** while it calibrates (about a second).
2. **Press each button** when asked: face buttons, D-pad, bumpers, triggers, stick clicks, Start, Select, and the optional Home, Share and back paddles. For the sticks, push them all the way, then let go.
3. **Choose the button labels:** Xbox letters, PlayStation shapes or Nintendo.
4. **Done.** Then choose your layout.

Because every controller press is being recorded, you control the setup itself with the keyboard or mouse. The addon asks before it starts.

| Key | Does |
|---|---|
| Space | Skip a button |
| Backspace | Go back one step |
| Enter | Save at the end |
| Esc | Cancel |

Pressing a button that's already used shows which step uses it. Press a different one. **Reset detection** forgets the setup, and the game's default mapping comes back.

## What's new

After an update, a window opens once with what changed since the version you last saw, newest first (at most 5 versions, then a link to the rest). It waits until you're out of combat and no other window of the addon is open; a new install doesn't show it.

- Scroll with the right stick, the D-pad, the mouse wheel or the scroll bar. **Circle** or the X closes it.
- **Never show again** at the top right (D-pad Up from the top of the notes, then **Cross**) turns it off for good. It's never ticked for you, and only counts when you close the window with it ticked.
- `/fct whatsnew` shows this version's notes and turns the window back on. There is no setting for it in the windows.
- It's the same for all your characters: the first one you log in with after an update sees it.

## Profiles

A profile is a layout (which buttons are modifiers, where Jump, Interact, Back and Inspect sit) plus the bindings and touch buttons made on it. Profiles belong to the character: each character has its own, sees only its own, and plays on one of them. Which controller you use never changes it: a DualSense, a GameSir, Steam Link on a phone or the same pad seen under another name by the game all play on this character's profile, with the same bindings. What a controller keeps for itself: its glyphs (PlayStation, Xbox or Switch symbols), its controller type and its button setup (Learn, detection).

- **After updating from 1.5.3:** each character keeps the profile its bindings were on (the one you used last, else the one with the most bindings), named as before. A profile no character had bindings in is gone; its layout seeds new characters.
- **A new character** starts on a profile named **Default** with the layout of the character you played last on this computer, and no bindings.
- **Want a different setup?** Make a new profile (**New profile**, or **Copy profile** to start from this one) and switch to it.
- `/fct profile` lists this character's profiles and marks the current one; `/fct profile <name>` switches this character to one.
- **Back paddles:** a profile that puts a modifier on a back paddle needs a controller with paddles. When you play with one that has none, switch to a copy of the profile without them (**Copy profile**).

## Settings

The **Settings** tab, the last side tab, in the Tweaks tab's look. Hover or focus a row for its tooltip.

| Section | Row | What it does |
|---|---|---|
| Profile | This character | The profile this character plays on, with any controller. Cross opens the list of this character's profiles; pick one to switch (out of combat); the bindings and layout change at once. Only this character's profiles are listed. |
| | Name | This profile's name. **Cross** starts typing (the on-screen keyboard works); Enter keeps it, Escape puts the old one back. Names are unique: a second "Default" becomes "Default 2". |
| | New profile | An empty profile for this character: the game's layout, no bindings. |
| | Copy profile | A copy of this profile with its bindings and touch buttons, to change on its own. |
| | Delete profile | Asks first. Deletes this profile with its bindings and touch buttons, on every computer that syncs, and moves this character to the first profile left. The last profile can't be deleted. |
| Sync between machines | Sync between machines | On: this computer reads and writes the sync macros. Off: it stops, here only; the macros stay for your other computers. Set per computer; it never syncs itself. |
| | Last synced, On the server, What syncs | When and from which computer, how many sync macros there are and how many of your 120 account macros are free, and what they carry. The line under them says Up to date, Changes waiting (in a fight, with a chat box or a ring open), or what's wrong. |
| | Sync now | Writes this computer's settings now. Also retries after the macro list was full. |
| | Undo last sync | Shown after a sync or an import replaced something: puts it back. One step only. |
| Backup | Export… / Import… | See [Export and import](#export-and-import). |

## Playing on more than one computer

World of Warcraft saves the addon's settings on each computer, but keeps your macros and action bars for your account. So the addon also keeps a copy of its settings in a few account macros, **FCT:Sync 1**, **FCT:Sync 2**… (usually 6 to 8), and every computer you log in on uses the newest copy. It's on by default.

- **What syncs:** each character's profiles (their names, layouts, bindings and touch buttons) and which one it plays on, each character's touch bar layout and rings, controller setup (detection, controller type), tweaks, keyboard settings and quick messages, the other options, and whether you've done the setup guide.
- **What stays on each computer:** the keyboard's learned words, which slot each ring used last, Healer mode's last target, the What's new state, the debug log, and the addon's own records of its macros and hidden slots (it finds those again by itself).
- **When:** it reads at login, once the game has loaded your macro list, before the crossbar is set up. It never writes before it has read (and taken in) what the other computer saved. It writes a few seconds after you change something, out of combat and at most every 30 seconds. A change made just before quitting goes out at your next login on that computer.
- **Parts:** each part (one character's bindings in one profile, a character's profiles, the rings, the tweaks…) syncs on its own. If the same part changed on two computers, the newer change wins, chat says so, and **Undo last sync** brings the other back.
- **First time on a computer with its own setup:** it asks once, **Use synced** or **Keep mine**. Either way the other copy is kept for Undo. A new install just takes the synced settings.
- **Another controller:** a handheld with a different pad plays on the same profile, with the same bindings (see [Profiles](#profiles)). Deleting a profile on one computer deletes it on the others.
- **Update every computer:** 1.5.4 writes sync in a new format. A computer on an older version pauses sync and asks you to update; it never writes over the newer copy.

The switch, the status, **Sync now** and **Undo last sync** are in the [Settings](#settings) tab.

If the account macros are full, nothing is written (never half a copy) and the window says how many to free (Esc → Macros). If someone deleted the sync macros, this computer's copy is written again. If one was edited and is now damaged, a computer that synced before writes its copy again; a computer that never synced waits until you press **Sync now**. If another computer runs a newer version of the addon, sync pauses here until you update (or until that newer copy is gone: **Sync now** checks again).

`/fct sync` prints the status; `/fct sync now`, `/fct sync on`, `/fct sync off` and `/fct sync undo` do the same as the Settings tab.

### Export and import

- **Export…** (`/fct export`) shows your settings as one long text, already selected: press Ctrl+C (Cmd+C on a Mac). The game doesn't let addons copy for you, and chat text can't be selected, so this box is the way to copy it. In **Settings → Backup**. An export holds this character's current profile (its name, layout and bindings), this character's touch bars (with this profile's buttons) and rings, tweaks, keyboard settings and options. It has no character or realm names; the profile's name is the only name in it.
- **Import…** (`/fct import`): click the box and paste (Ctrl+V or Cmd+V). It goes into this character's current profile (which keeps its name), its rings to this character; exports from older versions import too. The parts that would change are listed with what changes; untick any you want to keep as they are. **Import** asks once, then replaces the ticked parts; **Undo last sync** puts yours back. Pasting needs a keyboard: a controller alone can't paste.

## Turning it off

- **Game default layout:** More → Game default, or `/fct preset native`.
- **Uninstalling:** type `/fct release` first. It empties the addon's hidden slots on keyboard bars 6–8 and deletes its `FCT:` macros, the `FCT:Sync` ones included (do it on your last computer; sync stops on that one). Then disable or delete the addon (and its three module folders) and restart. The controller config is cleaned up on logout, so the game is fully native.

## Troubleshooting

| Problem | Try |
|---|---|
| The addon says the Gamepad UI is off | Options → Gamepad → Enable Gamepad UI (Beta) |
| The controller isn't recognised | Pick its type from the cards, or `/fct detect` |
| A bumper or trigger does the wrong thing | More → Learn controller |
| An extra button (ROG Ally M1 / M2, Legion Go, Steam Deck back grips) does nothing | `/fct buttons`, then press it within 10 s: see [Controllers](controllers.md#handhelds) |
| The shortcut doesn't open the settings | Use `/fct` or the minimap button, then check the controller type |
| A game action does nothing | Check your macro list (Esc → Macros) for free slots |
| A moved action does nothing | Check keyboard bars 6–8 have free slots (slots 145–180) |
| Many "FCT:… 2", "FCT:… 3" macros, or "Slots" full in the Touch tab | `/fct cleanup` keeps one of each, deletes the copies and frees the hidden slots |
| Something was blocked | `/fct selftest`, then report it with `Logs/taint.log` (see CONTRIBUTING) |
| Everything is wrong | `/fct reset`, or disable the addon and restart |

For bug reports, run `/fct selftest` and include the lines it prints. For a problem you can repeat, also type `/fct debug on`, make it happen, then add what `/fct debug show` prints.
