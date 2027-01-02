-- Forever Controller Tweaks rotations: data only. The ready-made lists and what the game's API doesn't tell about a
-- spell (Rotations.lua). Spells are given by any rank's id; Rotations.lua goes by name, so every rank counts.
local ns = ForeverControllerTweaks
local Lists = {}
ns.RotationLists = Lists

-- How long the caster's own effect on the target lasts, in seconds by rank. Direct hits that leave a small burn
-- (Fireball, Pyroblast) are not here: nobody recasts them for it.
Lists.DOTS = {}
local function lasts(seconds, ...)
	for _, id in ipairs({ ... }) do Lists.DOTS[id] = seconds end
end
-- Warlock
lasts(12, 172, 1223963)
lasts(15, 6222)
lasts(18, 6223, 7648, 11671, 11672, 25311)
lasts(18, 427717, 1242971, 1242972)
lasts(24, 1213450, 980, 1014, 6217, 11711, 11712, 11713)
lasts(60, 603)
lasts(15, 348, 707, 1094, 2941, 11665, 11667, 11668, 25309, 426320)
lasts(8, 426325)
lasts(30, 18265, 18879, 18880, 18881)
-- Priest
lasts(18, 589, 594, 970, 992, 2767, 10892, 10893, 10894, 425204)
lasts(15, 402668)
lasts(24, 2944, 19276, 19277, 19278, 19279, 19280)
lasts(10, 14914, 15261, 15262, 15263, 15264, 15265, 15266, 15267)
-- Druid
lasts(9, 8921, 1822, 1823, 1824, 9904)
lasts(12, 8924, 8925, 8926, 8927, 8928, 8929, 9833, 9834, 9835, 414684, 414687, 414689)
lasts(12, 5570, 24974, 24975, 24976, 24977, 1079, 9492, 9493, 9752, 9894, 9896)
lasts(15, 414644, 1235826, 1235827, 1328616, 1328617)
-- Rogue
lasts(6, 1943, 8639, 8640, 11273, 11274, 11275)
lasts(18, 703, 8631, 8632, 8633, 11289, 11290)
-- Hunter
lasts(15, 1978, 13549, 13550, 13551, 13552, 13553, 13554, 13555, 25295)
lasts(30, 3674, 14296)
-- Mage, Shaman
lasts(12, 400613, 8050, 8052, 8053, 10447, 10448, 29228)
-- Warrior
lasts(9, 772)
lasts(12, 6546)
lasts(15, 6547)
lasts(18, 6548)
lasts(21, 11572, 11573, 11574)

-- Debuffs one player keeps up for the whole group: anyone's counts, at any rank. A list is one debuff.
Lists.SHARED = {
	{ 1130, 14323, 14324, 14325 },
	{ 7386, 7405, 8380, 11596, 11597 },
	{ 99, 1735, 9490, 9747, 9898 },
	{ 1160, 6190, 11554, 11555, 11556 },
	{ 6343, 8198, 8204, 8205, 11580, 11581 },
	{ 770, 778, 9749, 9907 },
}

-- Paladin seals whose Judgement leaves a debuff: any rank's ids of the seal, and of what it leaves, which every paladin
-- shares. Judgement has no global cooldown and leaves the seal on. SEALS: the others; only one is on at a time.
Lists.JUDGEMENT = 20271
Lists.JUDGED = {
	{ seals = { 20162, 20305, 20306, 20307, 20308, 21082 }, debuffs = { 21183, 20188, 20300, 20301, 20302, 20303 } },
	{ seals = { 20165, 20347, 20348, 20349 }, debuffs = { 20185, 20267, 20341, 20342, 20343, 20344, 20345, 20346 } },
	{ seals = { 20166, 20356, 20357 }, debuffs = { 20186, 20268, 20352, 20353, 20354, 20355 } },
	{ seals = { 20164 }, debuffs = { 20184 } },
}
Lists.SEALS = { 21084, 20375, 20163, 407798 }

-- One cast starts the cooldown of every spell in its list, as long as the cast one's own: spells of one class with the
-- same cooldown category in the client's data (1.60.1.71619).
Lists.ONE_COOLDOWN = {
	{ 6572, 7384 },
	{ 12294, 23881, 23922 },
	{ 678, 407632 },
	{ 2643, 19434, 1317257 },
	{ 2136, 400640 },
	{ 3044, 1293241 },
	{ 8042, 8050, 8056 },
}

-- Finishers that leave a buff on the caster: with a combo point condition they wait until it is gone, as Rupture and
-- Rip (in DOTS) wait for the bleed.
Lists.SELF_FINISHERS = { 5171, 6774 }

-- Cast on the next weapon swing, one at a time; channeled; put down with the targeting circle.
Lists.SWING = { 78, 845, 6807, 2973 }
Lists.CHANNEL = { 10, 5740, 1510, 16914, 5143, 15407, 689, 1120, 5138, 1316697, 402174 }
Lists.GROUND = { 10, 2120, 5740, 1510, 16914 }
-- No cooldown of its own, but not worth casting again before its fire is out, in seconds.
Lists.AGAIN = { [2120] = 8 }

-- What tells of 30 rage in a fight, when the amount is secret: whether the first one known lacks any. 30 rage from
-- Mortal Strike to Sweeping Strikes, less from there on.
Lists.RAGE = { WARRIOR = { 12294, 23881, 12292, 1680, 845, 78 }, DRUID = { 407995, 779, 6807 } }

-- Spells for some kinds of creature only, by UnitCreatureType's id (3 Demon, 6 Undead): Exorcism, Holy Wrath. By every
-- rank's id and not by name: a rune's Exorcism has the same name and ids of its own, and hits any target.
Lists.KINDS = {}
local HOLY = { [3] = true, [6] = true }
for _, id in ipairs({ 879, 5614, 5615, 10312, 10313, 10314, 2812, 10318 }) do Lists.KINDS[id] = HOLY end

-- Druid forms, and the spells that need one. A spell in neither list leaves the form when cast.
Lists.CAT_FORM, Lists.BEAR_FORM = { 768 }, { 5487, 9634 }
-- The form that casts them without leaving it.
Lists.CASTER_FORM = { 24858 }
Lists.CAT = { 1082, 1822, 5221, 1079, 22568, 6785, 9005, 5217, 8998 }
Lists.BEAR = { 6807, 779, 414644, 407995, 5211, 99, 6795, 5229, 5209, 1238122, 16979, 22842 }
Lists.ANY_FORM = { 22812, 417141, 408024, 410176, 1322605, 17116, 770, 768, 5487, 9634 }

-- Whose range counts enemies for a spell without a range of its own: round the caster, or round the circle.
Lists.NEAR = {
	WARRIOR = { 772, 1715, 78 }, PALADIN = { 20271 }, HUNTER = { 2974, 2973 }, ROGUE = { 1752 }, SHAMAN = { 17364, 8056 },
	DRUID = { 1082, 6807, 5211 }, MAGE = { 2136 }, PRIEST = { 589 }, WARLOCK = { 5782 },
}
Lists.FAR = { HUNTER = { 3044, 75 }, DRUID = { 5176 }, MAGE = { 133, 116 }, WARLOCK = { 686 } }

-- Short buffs that change what to cast, per class: { buff, spells it is for }, or true for every spell.
Lists.PROCS = {
	PALADIN = { { 20216, { 635, 19750, 20473 } }, { 437063, { 635, 458856 } } },
	HUNTER = { { 415407, { 2643, 3044, 5116, 14274, 19434, 19503, 19801, 409433, 409493, 1293241, 1310687 } }, { 1310726, { 1495 } } },
	ROGUE = {
		{ 14177, { 53, 1752, 2098, 8676, 399956 } }, { 14143, { 53, 1752, 8676, 14278, 399956 } },
		{ 1329285, { 408, 1943, 2098, 5171, 8647, 1316709 } }, { 1310723, { 53, 16511 } },
	},
	PRIEST = { { 14751, { 596, 2060, 2061, 2944, 8092, 15237, 402174 } }, { 413247, { 596, 2050, 2054, 2060 } }, { 1284536, { 15237 } }, { 27828, true } },
	SHAMAN = { { 16188, { 331, 403, 421, 1064, 8004 } }, { 16166, { 403, 421 } }, { 16246, { 403, 421, 8042, 8050, 8056, 408341 } }, { 408505, { 403 } } },
	MAGE = {
		{ 12043, { 116, 118, 133, 2120, 2948, 11366, 400574, 401502 } }, { 12536, true }, { 400589, { 5143 } }, { 400625, { 11366 } },
		{ 400669, { 116, 400640, 401502, 412532 } },
	},
	WARLOCK = { { 17941, { 686 } }, { 440873, { 6353 } }, { 18288, { 702, 18223 } }, { 450013, { 348 } } },
	DRUID = { { 17116, { 339, 5176, 5185, 8936, 20484, 417157 } }, { 16870, true }, { 408255, { 2912 } }, { 16886, { 2912, 5176, 5185, 5570, 8921, 8936 } } },
}

-- My spells: one list per class for any level, of which a character gets the spells it knows. A step can carry needs and
-- without: spells that must all be known, or none of them. inForm: its other spells never take a druid out of a form.
Lists.MINE = {
	WARRIOR = {
		{ 6673, "self" }, { 5308, "ready" }, { 7384, "ready" }, { 23881, "ready" }, { 12294, "ready" }, { 1464, "ready" }, { 23922, "ready" }, { 6572, "ready" },
		{ 1680, "many:2" }, { 772, "keep" }, { 78, "rage" },
	},
	PALADIN = { { 24275, "ready" }, { 21084, "self" }, { 26573, "many:3" }, { 20473, "ready" }, { 678, "ready" }, { 20271, "ready" }, { 879, "ready" } },
	HUNTER = {
		{ 19434, "pull" }, { 1130, "keep" }, { 1978, "keep" }, { 1495, "ready" }, { 2643, "many:2" }, { 409433, "ready" }, { 19434, "ready" }, { 3044, "ready" }, { 2973, "ready" },
	},
	ROGUE = { { 5171, "cp:1" }, { 2098, "cp:5" }, { 14251, "ready" }, { 1329549, "ready" }, { 399956, "ready" }, { 1752, "ready" } },
	PRIEST = {
		{ 8092, "pull" }, { 402668, "keep" }, { 589, "keep" }, { 2944, "keep" }, { 425204, "keep" }, { 8092, "ready" }, { 1309633, "ready" }, { 15407, "ready" },
		{ 585, "ready", without = { 15407 } },
	},
	SHAMAN = {
		{ 403, "pull" }, { 421, "many:3" }, { 408341, "many:2" }, { 8050, "keep" }, { 17364, "ready" }, { 408507, "ready" }, { 8042, "ready", needs = { 17364 } },
		{ 403, "ready", without = { 17364 } },
	},
	DRUID = {
		inForm = true,
		{ 5176, "pull" }, { 22568, "cp:5" }, { 1822, "keep" }, { 1082, "ready" }, { 407995, "ready" }, { 6807, "ready" }, { 8921, "keep" }, { 5570, "keep" },
		{ 2912, "proc:408255" }, { 5176, "ready" },
	},
	WARLOCK = {
		{ 686, "pull" }, { 686, "proc:17941" }, { 6353, "proc:440873" }, { 980, "keep" }, { 172, "keep" }, { 348, "keep" }, { 412758, "ready" },
		{ 686, "ready", without = { 412758 } },
	},
	MAGE = {
		{ 11366, "pull" }, { 133, "pull", without = { 11366 } }, { 2120, "many:3" }, { 10, "many:3" }, { 11366, "quick" }, { 5143, "proc:400589" }, { 400613, "keep" },
		{ 2136, "ready" }, { 133, "ready" },
	},
}

-- The ready-made lists per class, in the order the player picks from: spell is the one a character must know to use
-- it; a step is { spell, when, also }, with needs and without as above.
Lists.READY = {
	WARRIOR = {
		{ key = "arms", name = "Arms", spell = 12294, tip = "Rend stays up, then Overpower, Mortal Strike and Slam. Heroic Strike takes the spare rage.", steps = {
			{ 6673, "self" }, { 772, "keep" }, { 12292, "many:2" }, { 7384, "ready" }, { 5308, "ready" }, { 12294, "ready" }, { 1680, "many:2" }, { 1464, "ready" },
			{ 845, "rage", "many:2" }, { 78, "rage" },
		} },
		{ key = "fury", name = "Fury", spell = 23881, tip = "Execute first, then Bloodthirst and Whirlwind. Heroic Strike takes the spare rage.", steps = {
			{ 6673, "self" }, { 5308, "ready" }, { 23881, "ready" }, { 1680, "ready" }, { 7384, "ready" }, { 845, "rage", "many:2" }, { 78, "rage" },
		} },
		{ key = "warriortank", name = "Tank", spell = 71, tip = "Shield Block makes Revenge light up, then Shield Slam. Sunder Armor fills the gaps.", steps = {
			{ 6673, "self" }, { 2565, "ready" }, { 6343, "keep", "many:2" }, { 6572, "ready" }, { 23922, "ready" }, { 1160, "keep", "many:2" }, { 7386, "ready" },
			{ 845, "rage", "many:2" }, { 78, "rage" },
		} },
	},
	PALADIN = {
		{ key = "retribution", name = "Damage", spell = 20271, tip = "Opens with Seal of the Crusader and judges it, then keeps Seal of Command up and judges that.", steps = {
			{ 20162, "keep" }, { 20271, "ready" }, { 20375, "self" }, { 21084, "self", without = { 20375 } }, { 24275, "ready" }, { 678, "ready" }, { 26573, "many:2" },
			{ 20473, "ready" }, { 879, "ready" },
		} },
		{ key = "paladintank", name = "Tank", spell = 26573, tip = "Righteous Fury, your seal and Holy Shield come first, Consecration sooner on two or more.", steps = {
			{ 25780, "self" }, { 20163, "self" }, { 21084, "self", without = { 20163 } }, { 20925, "ready" }, { 26573, "many:2" }, { 20473, "ready" }, { 20271, "ready" },
			{ 678, "ready" }, { 407632, "ready" }, { 26573, "ready" },
		} },
	},
	HUNTER = {
		{ key = "ranged", name = "Ranged", spell = 3044, tip = "Hunter's Mark, a long shot to open, then every shot as it comes off cooldown.", steps = {
			{ 1130, "keep" }, { 1310687, "pull" }, { 19434, "pull", without = { 1310687 } }, { 2643, "many:2" }, { 1978, "keep" }, { 1293241, "ready" }, { 3044, "ready" },
			{ 409433, "ready" }, { 19434, "ready" }, { 2643, "ready", without = { 19434 } }, { 1310687, "ready" },
		} },
		{ key = "melee", name = "Melee", spell = 2973, tip = "Aimed Shot to open, Mongoose Bite whenever it lights up, Raptor Strike on your swings.", steps = {
			{ 1130, "keep" }, { 19434, "pull" }, { 1495, "ready" }, { 19306, "ready" }, { 1317257, "ready" }, { 1293241, "ready" }, { 2973, "ready" },
		} },
	},
	ROGUE = {
		{ key = "assassination", name = "Assassination", spell = 399956, tip = "Slice and Dice from one combo point, Mutilate builds, Eviscerate at five. Garrote from stealth.", steps = {
			{ 703, "keep" }, { 5171, "cp:1" }, { 2098, "cp:5" }, { 1329549, "ready" }, { 399956, "ready" }, { 1752, "ready" },
		} },
		{ key = "slice", name = "Combat", spell = 1752, tip = "Slice and Dice from one combo point, Sinister Strike builds, Eviscerate at five.", steps = {
			{ 703, "keep" }, { 5171, "cp:1" }, { 2098, "cp:5" }, { 14251, "ready" }, { 1329549, "ready" }, { 1752, "ready" },
		} },
		{ key = "rupture", name = "Subtlety", spell = 16511, tip = "Slice and Dice, Rupture at three combo points, Death Mark at five. Hemorrhage builds.", steps = {
			{ 703, "keep" }, { 5171, "cp:1" }, { 1316709, "cp:5" }, { 1943, "cp:3" }, { 2098, "cp:5" }, { 14278, "ready" }, { 1329549, "ready" }, { 16511, "ready" },
		} },
	},
	PRIEST = {
		{ key = "shadow", name = "Shadow", spell = 15407, tip = "Mind Blast to open, your effects stay up, Mind Flay fills the gaps.", steps = {
			{ 8092, "pull" }, { 402668, "keep" }, { 589, "keep" }, { 2944, "keep" }, { 425204, "keep" }, { 8092, "ready" }, { 1309633, "ready" }, { 15407, "ready" },
		} },
		{ key = "smite", name = "Holy damage", spell = 585, tip = "Holy Fire to open and to keep up, Penance when ready, Smite in between.", steps = {
			{ 14914, "pull" }, { 589, "keep" }, { 14914, "keep" }, { 402174, "ready" }, { 8092, "ready" }, { 585, "ready" },
		} },
	},
	SHAMAN = {
		{ key = "enhancement", name = "Enhancement", spell = 17364, tip = "Stormstrike first, Lightning Bolt once your weapons have made it nearly instant.", steps = {
			{ 408341, "many:2" }, { 8050, "keep" }, { 17364, "ready" }, { 403, "quick" }, { 408507, "ready" }, { 8042, "ready" }, { 408341, "ready" },
		} },
		{ key = "elemental", name = "Elemental", spell = 403, tip = "Flame Shock stays up for Lava Burst, Chain Lightning on groups, Lightning Bolt in between.", steps = {
			{ 403, "pull" }, { 8050, "keep" }, { 408341, "many:3" }, { 421, "many:2" }, { 408490, "ready" }, { 403, "ready" },
		} },
	},
	DRUID = {
		{ key = "cat", name = "Cat", spell = 768, tip = "Rip at five combo points, Ferocious Bite while it runs, Rake stays up. Cat Form only.", steps = {
			{ 770, "keep" }, { 1079, "cp:5" }, { 22568, "cp:5" }, { 1822, "keep" }, { 1082, "ready" },
		} },
		{ key = "bear", name = "Bear", spell = 5487, tip = "Primal Bite when ready, Lacerate in between, Swipe on groups. Bear Form only.", steps = {
			{ 770, "keep" }, { 407995, "ready" }, { 99, "keep" }, { 779, "many:3" }, { 414644, "ready" }, { 6807, "rage", needs = { 414644 } },
			{ 6807, "ready", without = { 414644 } },
		} },
		{ key = "balance", name = "Balance", spell = 5176, tip = "Wrath to open, Moonfire and Insect Swarm stay up, Starfire with Eclipse.", steps = {
			{ 5176, "pull" }, { 8921, "keep" }, { 5570, "keep" }, { 16914, "many:4" }, { 2912, "proc:408255" }, { 5176, "ready" },
		} },
	},
	WARLOCK = {
		{ key = "affliction", name = "Affliction", spell = 172, tip = "Every effect stays up, an instant Shadow Bolt goes first, Wrack or Shadow Bolt in between.", steps = {
			{ 686, "pull" }, { 686, "proc:17941" }, { 980, "keep" }, { 172, "keep" }, { 18265, "keep" }, { 427717, "keep" }, { 348, "keep" }, { 1316697, "ready" },
			{ 686, "ready", without = { 1316697 } },
		} },
		{ key = "demonology", name = "Demonology", spell = 19028, tip = "Soul Fire to open and with Decimation, your effects stay up, Shadow Bolt in between.", steps = {
			{ 6353, "pull" }, { 686, "pull", without = { 6353 } }, { 980, "keep" }, { 172, "keep" }, { 348, "keep" }, { 6353, "proc:440873" }, { 686, "ready" },
		} },
		{ key = "destruction", name = "Destruction", spell = 348, tip = "Immolate stays up for Conflagrate and Incinerate, and comes back once Conflagrate used it.", steps = {
			{ 412758, "pull" }, { 686, "pull", without = { 412758 } }, { 980, "keep" }, { 348, "keep" }, { 172, "keep" }, { 17962, "ready" }, { 686, "proc:17941" },
			{ 412758, "ready" }, { 686, "ready", without = { 412758 } },
		} },
		{ key = "enemies", name = "Many enemies", spell = 5740, tip = "Rain of Fire on three or more. Corruption and Shadow Bolt on fewer.", steps = {
			{ 5740, "many:3" }, { 172, "keep" }, { 686, "ready" },
		} },
	},
	MAGE = {
		{ key = "arcane", name = "Arcane", spell = 400574, tip = "Pyroblast to open and when nearly instant, Arcane Missiles with Missile Barrage, Arcane Blast in between.", steps = {
			{ 11366, "pull" }, { 11366, "quick" }, { 2136, "ready" }, { 5143, "proc:400589" }, { 1326079, "ready" }, { 400574, "ready" },
		} },
		{ key = "fire", name = "Fire", spell = 133, tip = "Pyroblast to open and when nearly instant, Living Bomb stays up, Fire Blast when ready.", steps = {
			{ 11366, "pull" }, { 11366, "quick" }, { 400613, "keep" }, { 2136, "ready" }, { 5143, "proc:400589" }, { 401502, "ready" }, { 133, "ready", without = { 401502 } },
		} },
		{ key = "frost", name = "Frost", spell = 116, tip = "Ice Barrier stays up, Ice Lance with Fingers of Frost, Frostbolt in between.", steps = {
			{ 116, "pull" }, { 11426, "self" }, { 10, "many:3" }, { 400640, "proc:400669" }, { 5143, "proc:400589" }, { 116, "ready" },
		} },
		{ key = "enemies", name = "Many enemies", spell = 2120, tip = "Flamestrike, then Blizzard on three or more. Fireball on fewer.", steps = {
			{ 2120, "many:3" }, { 10, "many:3" }, { 133, "ready" },
		} },
	},
}
