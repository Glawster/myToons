local oma = myToons

-- What a spell is for, in the order the filters show them.
oma.spellTypes = {
    { key = "builder", label = "Builder" },
    { key = "spender", label = "Spender" },
    { key = "cooldown", label = "Cooldown" },
    { key = "interrupt", label = "Interrupt" },
    { key = "defensive", label = "Defensive" },
    { key = "healing", label = "Healing" },
    { key = "control", label = "Control" },
    { key = "movement", label = "Movement" },
    { key = "utility", label = "Utility" },
}

-- English spell names by type, for retail and Forever. Names cover every rank of a spell, which ids would not.
-- Builder means everyday attacks, including fillers and damage over time; spender means the harder hits that use up a
-- resource or have a short cooldown. Anything missing is unsorted until its type is set on the Keybinds page.
local NAMES = {
    builder = [[
        Obliterate; Heart Strike; Marrowrend; Festering Strike; Scourge Strike; Outbreak; Blood Boil; Howling Blast;
        Death's Caress; Remorseless Winter; Death and Decay; Horn of Winter; Frostscythe; Putrefy;
        Demon's Bite; Shear; Fracture; Immolation Aura; Felblade; Sigil of Flame;
        Moonfire; Sunfire; Wrath; Starfire; Stellar Flare; Mangle; Rake; Shred; Thrash; Swipe; Claw; Insect Swarm; Maul;
        Living Flame; Azure Strike; Fire Breath;
        Steady Shot; Cobra Shot; Barbed Shot; Serpent Sting; Arcane Shot; Raptor Strike; Auto Shot; Hunter's Mark;
        Rapid Fire; Mongoose Bite; Kill Command; Flame Shock; Lightning Bolt; Chain Lightning; Stormstrike; Lava Lash;
        Frostbolt; Fireball; Fire Blast; Arcane Blast; Flurry; Scorch; Arcane Explosion; Blizzard; Cone of Cold;
        Tiger Palm; Keg Smash; Breath of Fire; Crackling Jade Lightning; Chi Burst; Expel Harm;
        Judgment; Judgement; Blade of Justice; Blessed Hammer; Hammer of the Righteous; Crusader Strike; Holy Strike;
        Consecration; Templar Strike; Avenger's Shield; Hammer of Wrath; Holy Shock; Exorcism;
        Seal of Righteousness; Seal of the Crusader; Seal of Fury; Seal of Command;
        Smite; Mind Blast; Mind Flay; Shadow Word: Pain; Vampiric Touch; Purge the Wicked; Holy Fire; Penance;
        Sinister Strike; Backstab; Mutilate; Garrote; Ambush; Shadowstrike; Fan of Knives; Hemorrhage;
        Shadow Bolt; Incinerate; Corruption; Agony; Bane of Agony; Curse of Agony; Immolate; Wither; Conflagrate; Haunt;
        Demonbolt; Soul Fire; Drain Life; Drain Soul; Searing Pain;
        Bloodthirst; Raging Blow; Shield Slam; Thunder Clap; Mortal Strike; Rend; Heroic Throw; Revenge; Sunder Armor;
        Overpower; Attack; Shoot; Throw
    ]],
    spender = [[
        Frost Strike; Death Coil; Epidemic; Glacial Advance; Bonestorm; Soul Reaper; Consumption; Corpse Exploder;
        Chaos Strike; Annihilation; Blade Dance; Eye Beam; Soul Cleave; Spirit Bomb;
        Starsurge; Starfall; Ferocious Bite; Rip; Primal Wrath; Ironfur;
        Disintegrate; Pyre; Eternity Surge; Eruption;
        Aimed Shot; Multi-Shot; Explosive Shot; Chimaera Shot; Volley; Immolation Trap; Explosive Trap;
        Earth Shock; Frost Shock; Lava Burst; Elemental Blast; Earthquake; Stormkeeper;
        Ice Lance; Glacial Spike; Frozen Orb; Comet Storm; Ray of Frost; Arcane Barrage; Arcane Missiles; Pyroblast;
        Flamestrike; Blackout Kick; Rising Sun Kick; Fists of Fury; Spinning Crane Kick; Exploding Keg; Touch of Death;
        Shield of the Righteous; Final Verdict; Templar's Verdict; Divine Storm; Execution Sentence; Wake of Ashes;
        Divine Toll;
        Shadow Word: Madness; Devouring Plague; Shadow Word: Death; Void Torrent; Halo; Holy Nova; Mindgames;
        Shadow Crash;
        Eviscerate; Envenom; Rupture; Kidney Shot; Slice and Dice; Dispatch;
        Chaos Bolt; Unstable Affliction; Hand of Gul'dan; Implosion; Shadowburn; Rain of Fire; Seed of Corruption;
        Rampage; Execute; Slam; Heroic Strike; Cleave; Whirlwind; Demolish; Hamstring; Champion's Spear
    ]],
    cooldown = [[
        Pillar of Frost; Breath of Sindragosa; Frostwyrm's Fury; Empower Rune Weapon; Army of the Dead; Raise Dead;
        Dark Transformation; Summon Gargoyle; Unholy Assault; Dancing Rune Weapon; Reaper's Mark; Frozen Dominion;
        Metamorphosis; The Hunt; Celestial Alignment; Incarnation; Force of Nature; Fury of Elune; Solar Eclipse;
        Berserk; Tiger's Fury; Convoke the Spirits; Innervate;
        Dragonrage; Tip the Scales; Fury of the Aspects;
        Bestial Wrath; Trueshot; Coordinated Assault; Call of the Wild;
        Ascendance; Bloodlust; Heroism; Feral Spirit; Nature's Swiftness; Fire Elemental; Storm Elemental;
        Icy Veins; Combustion; Arcane Power; Arcane Surge; Mirror Image; Time Warp; Presence of Mind; Evocation;
        Invoke Niuzao, the Black Ox; Invoke Xuen, the White Tiger; Storm, Earth, and Fire; Celestial Infusion;
        Avenging Wrath; Crusade; Ashen Hallow; Holy Avenger;
        Power Infusion; Voidform; Shadowfiend; Mindbender; Ultimate Penitence; Dark Ascension; Shadowform; Inner Focus;
        Adrenaline Rush; Blade Flurry; Shadow Blades; Shadow Dance; Vendetta; Deathmark; Cold Blood;
        Summon Darkglare; Dark Harvest; Summon Demonic Tyrant; Summon Infernal; Infernal; Summon Doomguard;
        Malevolence; Soulburn; Fel Domination; Grimoire: Fel Ravager;
        Recklessness; Avatar; Bladestorm; Ravager; Odyn's Fury; Colossus Smash; Death Wish; Berserker Rage;
        Blood Fury; Berserking; Arcane Torrent
    ]],
    interrupt = [[
        Mind Freeze; Disrupt; Skull Bash; Solar Beam; Quell; Counter Shot; Muzzle; Wind Shear; Counterspell;
        Spear Hand Strike; Rebuke; Silence; Kick; Spell Lock; Pummel; Shield Bash; Command Demon; Kick Focus Demon;
        Disrupting Shout
    ]],
    defensive = [[
        Anti-Magic Shell; Anti-Magic Zone; Icebound Fortitude; Lichborne; Vampiric Blood; Tombstone; Rune Tap;
        Blur; Darkness; Demon Spikes; Fiery Brand; Barkskin; Survival Instincts; Obsidian Scales;
        Aspect of the Turtle; Feign Death; Deterrence; Aspect of the Monkey; Disengage; Astral Shift; Stoneskin Totem;
        Ice Barrier; Ice Block; Greater Invisibility; Invisibility; Mana Shield; Frost Ward; Fire Ward; Blazing Barrier;
        Fortifying Brew; Diffuse Magic; Dampen Harm; Purifying Brew; Touch of Karma;
        Ardent Defender; Guardian of Ancient Kings; Divine Shield; Divine Protection; Blessing of Protection;
        Blessing of Sacrifice; Blessing of Spellwarding; Shield;
        Power Word: Shield; Power Word: Barrier; Barrier; Pain Suppression; Dispersion; Desperate Prayer; Fade;
        Evasion; Cloak of Shadows; Feint; Crimson Vial; Vanish;
        Unending Resolve; Dark Pact; Shadow Bulwark; Sacrifice;
        Shield Block; Shield Wall; Ignore Pain; Spell Reflection; Rallying Cry; Die by the Sword; Last Stand;
        Enraged Regeneration; Demoralizing Shout; Stoneform
    ]],
    healing = [[
        Death Strike; Exhilaration; Mend Pet; Recuperate; Impending Victory; Victory Rush; Healthstone;
        Regrowth; Rejuvenation; Healing Touch; Wild Growth; Swiftmend; Lifebloom; Frenzied Regeneration; Tranquility;
        Emerald Blossom; Verdant Embrace; Healing Surge; Chain Heal; Healing Wave; Lesser Healing Wave; Riptide;
        Healing Stream Totem; Earth Shield; Vivify; Enveloping Mist; Renewing Mist;
        Word of Glory; Flash of Light; Holy Light; Lay on Hands;
        Flash Heal; Heal; Lesser Heal; Greater Heal; Renew; Power Word: Radiance; Prayer of Healing; Prayer of Mending;
        Rapid Regeneration
    ]],
    control = [[
        Asphyxiate; Blinding Sleet; Chains of Ice; Death Grip; Gorefiend's Grasp; Control Undead;
        Chaos Nova; Imprison; Entangling Roots; Cyclone; Bash; Mighty Bash; Hibernate; Typhoon;
        Landslide; Sleep Walk; Freezing Trap; Frost Trap; Wing Clip; Concussive Shot; Scatter Shot; Scare Beast;
        Intimidation; Binding Shot; Tar Trap; Capacitor Totem; Cap Totem; Earthgrab Totem; Earthbind Totem;
        Thunderstorm; Hex; Static Field Totem;
        Polymorph; Frost Nova; Slow; Ring of Frost; Dragon's Breath; Leg Sweep; Paralysis; Ring of Peace;
        Hammer of Justice; Blinding Light; Repentance; Turn Undead; Turn Evil;
        Psychic Scream; Dominate Mind; Mind Control; Shackle Undead; Shackle Horror; Mind Soothe;
        Sap; Blind; Gouge; Cheap Shot; Fear; Howl of Terror; Mortal Coil; Shadowfury; Seduction; Banish;
        Subjugate Demon; Enslave Demon; Curse of Exhaustion; Curse of Tongues; Curse of Weakness;
        Blight of Tongues; Blight of Weakness;
        Shockwave; Storm Bolt; Piercing Howl; Intimidating Shout; Concussion Blow; War Stomp
    ]],
    movement = [[
        Death's Advance; Wraith Walk; Fel Rush; Vengeful Retreat; Infernal Strike; Glide; Dash; Stampeding Roar;
        Wild Charge; Travel Form; Cat Form; Hover; Time Spiral; Rescue; Aspect of the Cheetah; Aspect of the Pack;
        Ghost Wolf; Spiritwalker's Grace; Gust of Wind; Spirit Walk; Blink; Shimmer; Roll; Chi Torpedo; Flying Serpent
        Kick; Tiger's Lust; Transcendence; Transcendence: Transfer; Divine Steed; Blessing of Freedom; Intercession;
        Angelic Feather; Leap of Faith; Body and Soul; Sprint; Shadowstep; Grappling Hook; Burning Rush;
        Demonic Circle; Demonic Circle: Teleport; Demonic Gateway; Charge; Intercept; Heroic Leap; Intervene;
        Darkflight; Running Wild
    ]],
    utility = [[
        Dark Command; Death Gate; Path of Frost; Runeforging; Raise Ally; Mark of the Wild; Bear Form; Moonkin Form;
        Growl; Soothe; Revive; Rebirth; Dreamwalk; Remove Corruption; Thorns; Prowl; Track Humanoids;
        Blessing of the Bronze; Cauterizing Flame; Expunge; Source of Magic; Return; Visage; Battle Visage;
        Chosen Identity; Two Forms; Calm the Wolf;
        Aspect; Aspect of the Hawk; Aspect of the Wild; Call Pet; Revive Pet; Dismiss Pet; Distracting Shot;
        Track Beasts; Track Undead; Tranquilizing Shot; Misdirection; Flare; Eagle Eye;
        Ancestral Spirit; Astral Recall; Cleanse Spirit; Far Sight; Flametongue Weapon; Windfury Weapon;
        Rockbiter Weapon; Lightning Shield; Skyfury; Thunderstrike Ward; Tremor Totem; Water Walking; Purge;
        Arcane Intellect; Frost Armor; Mage Armor; Conjure Refreshment; Conjure Food; Conjure Water; Portal: Dornogal;
        Slow Fall; Spellsteal; Remove Curse; Summon Water Elemental;
        Provoke; Summon Black Ox Statue; Zen Flight; Zen Pilgrimage; Detox;
        Blessing of Might; Blessing of Wisdom; Blessing of Kings; Righteous Fury; Hand of Reckoning; Redemption;
        Sense Undead; Cleanse; Cleanse Toxins; Devotion Aura; Retribution Aura;
        Power Word: Fortitude; Dispel Magic; Mass Dispel; Purify; Resurrection; Mass Resurrection; Levitate;
        Mind Vision; Spatial Rift; Inner Fire; Focus Atonement; Atonement;
        Stealth; Pick Lock; Pick Pocket; Tricks of the Trade; Distract; Shroud of Concealment;
        Create Healthstone; Create Soulstone; Soulstone; Eye of Kilrogg; Ritual of Doom; Ritual of Summoning;
        Unending Breath; Demon Skin; Demon Armor; Life Tap; Summon Imp; Summon Voidwalker; Summon Succubus;
        Summon Sayaad; Summon Felhunter; Summon Felguard; Curse of the Satyr; Shatter Curse;
        Battle Shout; Commanding Shout; Taunt; Wrecking Throw; Battle Stance; Defensive Stance; Berserker Stance;
        Perception; Will to Survive; Shadowmeld; Escape Artist; Will of the Forsaken; Cannibalize;
        Alchemy; Blacksmithing; Cooking; Disenchant; Enchanting; Engineering; First Aid; Fishing; Herbalism;
        Inscription; Jewelcrafting; Leatherworking; Mining; Skinning; Tailoring; Comprehend Scroll; Covenant Ability;
        Switch Flight Style; Warband Bank Distance Inhibitor; Warband Map to Everywhere All At Once;
        Overload Empowered Deposit; Overload Infused Deposit; Overload Empowered Herb; Unraveling Sands;
        assistFocus; setFocus; Destroy; ShareAll
    ]],
}

-- "Hunter's Mark", "mHuntersMark" and "@Hunters Mark" only differ in case, spaces and marks.
local function simplify(name)
    return (name:lower():gsub("[^%w\128-\255]", ""))
end

local typeByName = {}
oma.spellTypeClashes = {}
for spellType, names in pairs(NAMES) do
    for name in names:gmatch("[^;]+") do
        local simple = simplify(name)
        if typeByName[simple] then
            table.insert(oma.spellTypeClashes, simple)
        end
        typeByName[simple] = spellType
    end
end

-- The type of an action by its own name, or by the spell a macro casts. Nil when it is not known.
function oma:getSpellType(name, castName)
    local chosen = self.db.keybinds.spellTypes and self.db.keybinds.spellTypes[name]
    if chosen then
        return chosen
    end
    local simple = simplify(name)
    -- Macros are often named after their spell with an m in front.
    return castName and typeByName[simplify(castName)] or typeByName[simple] or typeByName[simple:gsub("^m", "")]
end

-- Sets what an action is for on every character. Nil goes back to the built-in type.
function oma:setSpellType(name, spellType)
    self.db.keybinds.spellTypes = self.db.keybinds.spellTypes or {}
    self.db.keybinds.spellTypes[name] = spellType
end
