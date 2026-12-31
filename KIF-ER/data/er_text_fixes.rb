# encoding: utf-8
# Corrected ability and move texts, applied over the generated er_data.rb and
# er_moves.rb so a data re-sync keeps them. :desc is a move, the others an ability.
module KIFER
  TEXT_FIXES = {
    :ABSORBANT => {
      :full => "Absorbant boosts HP recovery from drain moves by 50%. Drain moves also apply Leech Seed to non-Grass targets, draining 1/8th of their max HP at the end of each turn."
    },
    :ACIDREFLUX => {
      :short => "Uses 20BP Acid when damaged by an attack.",
      :full => "Uses 20BP Acid when damaged by an attack."
    },
    :ADAPTABILITY => {
      :full => "Raises the STAB boost on moves from 1.5x to 2.0x."
    },
    :AFTERMATH => {
      :full => "Uses a 100BP Explosion (if Attack is higher) or Outburst (if Special Attack is higher) when knocked out by an attack. Using explosion moves will always flinch the target."
    },
    :AIRCUTTER => {
      :desc => "Strikes with sharp wind. High crit ratio. Air-based. Sharpness boost."
    },
    :ANGELICWINGS => {
      :full => "Prism Scales: Reduces damage from all Special attacks by 30%. Stacks multiplicatively with other damage reduction sources.\n\nImposing Wings: Boosts the power of all wing, wind, and air-based moves by 30%. The user is immune to Ground-type moves and other ground effects such as Spikes or terrains, and boosts the power of Flying-type moves by 25%."
    },
    :ANTARCTICBIRD => {
      :full => "Antarctic Bird grants a 1.3x power boost to both Ice-type and Flying-type moves. Multiplicative with other damage boosts."
    },
    :AQUATIC => {
      :short => "Has the Water type, in and out of battle.",
      :full => "Adds the Water type to the user's types, in and out of battle, even if it loses the ability."
    },
    :ARCANEFORCE => {
      :short => "All moves gain STAB. Ups super effective damage by 10%."
    },
    :ARENATRAP => {
      :full => "Prevents grounded foes that are not Ghost-type from switching out. Pokemon holding Shed Shell or using a pivot move such as Flip Turn can escape. Activates during the next turn if the user switches in mid battle."
    },
    :AURORABEAM => {
      :desc => "A rainbow-colored beam. Lowers the target's Attack. Mega Launcher boost."
    },
    :ARMTHRUST => {
      :desc => "Straight-arm punches that hit two to five times. High crit ratio."
    },
    :ARTILLERY => {
      :full => "Mega Launcher moves (pulse, beam, cannon, aura, and other blast moves) always hit and strike both opposing Pokemon."
    },
    :ATOMICBURST => {
      :full => "When hit by an attack, the user becomes charged up, doubling the power of the next Electric-type move used. Converts all Normal-type moves into Electric-type moves and grants STAB for Electric-type moves. If the user is Electric-type, its Electric moves have a 10% paralysis chance."
    },
    :ATTACKORDER => {
      :desc => "Underlings pummel the foe. High crit ratio. Uses highest attack."
    },
    :AURORABOREALIS => {
      :full => "Aurora Borealis grants STAB to all Ice-type moves regardless of the Pokemon's typing. Weather Ball becomes Ice-type with doubled power, Aurora Veil works without hail, and Blizzard never misses."
    },
    :AURORAVEIL => {
      :desc => "For 5 turns, damage from attacks is weakened. This fails without Hail."
    },
    :BACKSTREETBOY => {
      :short => "Striker + Kicking moves are Dance moves and vice versa.",
      :full => "Striker + Kicking moves are Dance moves and vice versa."
    },
    :BADDREAMS => {
      :short => "Sleeping foes lose 1/4 of max HP at the end of each turn."
    },
    :BEACHBALL => {
      :short => "Take 0.5x dmg and +1 Speed when hit by Normal-type moves.",
      :full => "Takes half damage from Normal-type moves, and being hit by one raises Speed by one stage."
    },
    :BELCH => {
      :desc => "A damaging belch. Usable only after the user has eaten a held Berry."
    },
    :BIGAPPLE => {
      :full => "Multi-Headed: attacks 2-3 times per move based on number of heads. Two-headed Pokemon strike twice (2nd hit does 25%), three-headed ones three times (2nd hit does 20%, 3rd does 15%).\n\nSelf Sufficient: recovers 1/16 of max HP at the end of each turn."
    },
    :BLASTBURN => {
      :desc => "A huge explosion. Usable every other turn. Uses highest attack."
    },
    :BLUR => {
      :short => "Uses Speed as defensive stat when hit by contact.",
      :full => "When hit by contact moves, the Pokemon uses its Speed stat instead of Defense or Special Defense for damage calculations. Choice Scarf does not affect this ability."
    },
    :BOLTSTRIKE => {
      :desc => "The user strikes its foe with electricity. 20% paralyze chance."
    },
    :BREAKWATER => {
      :full => "Boosts Speed by 50% during rain. Takes 30% less damage from attacks that hit before it has moved that turn, including the turn it switches in."
    },
    :BULLDOZE => {
      :desc => "A mighty stomp which hits everyone around the user and lowers Speed."
    },
    :CHANDELIER => {
      :full => "Illuminate: Boosts the user's accuracy by 1.2x. Ignores the negative effects of fog.\n\nPyromancy: Multiplies the burn chance of all moves by 5x. Does not interact with Flame Body."
    },
    :CHARGE => {
      :desc => "Boosts the next Electric move the user uses. Also raises its Sp. Def."
    },
    :CHEATINGDEATH => {
      :full => "Negates the damage of the first two attacks that hit it. Moves still connect and secondary effects apply, but damage becomes 0."
    },
    :CHESTNUTSHIELD => {
      :full => "Impenetrable: Grants immunity to all non-attack damage sources including entry hazards, weather damage, status conditions, and recoil.\n\nBulletproof: Provides immunity to ball, bomb, and projectile moves. Includes Acid Spray, Rock Wrecker, Pollen Puff, and Barrage."
    },
    :CHLOROPLAST => {
      :full => "Weather Ball doubles power and becomes Fire-type. Solar moves charge instantly. Growth boosts Attack and Special Attack by 2 stages. Moonlight, Morning Sun, and Synthesis recover 2/3 of your max HP. Grass and Water Pledge create a sea of fire or a rainbow respectively."
    },
    :CIRCLETHROW => {
      :desc => "The foe is thrown, dragging out another Pokemon. Weaker wild Pokemon flee."
    },
    :COMPETITIVE => {
      :full => "When the user has their stats lowered by a foe, they raise their Special Attack by 2 stages."
    },
    :CONTEMPT => {
      :full => "Ignores all the foes' stat stage changes during damage calculations. When the user has their stats lowered by a foe, they raise their Attack by 2 stages."
    },
    :CONVERSION => {
      :desc => "Boosts SpAtk and Speed and changes its type to its first move's type."
    },
    :COSMICDUST => {
      :full => "Magic Guard: Grants immunity to all non-attack damage sources including entry hazards, weather damage, status conditions, and recoil.\n\nCosmic Daze: Attacks against confused and enraged targets deal double damage. Additionally, confused and enraged enemies take twice as much damage when they hurt themselves from those statuses."
    },
    :COTTONDOWN => {
      :short => "Lowers the Speed of all other Pokemon by one stage when hit.",
      :full => "Cotton Down triggers when the Pokemon is hit by any attack, lowering the Speed of all other Pokemon, allies included, by one stage. Activates multiple times against multihit moves."
    },
    :CRABHAMMER => {
      :desc => "A large pincer hammers the foe. High crit ratio. 10% bleed chance."
    },
    :CRYOMANCY => {
      :full => "Cryomancy multiplies the frostbite chance of moves like Ice Beam, Ice Punch and Blizzard by 5x. Ice Fang and Tri Attack are not boosted. Does not interact with Freezing Point."
    },
    :CRYOSTASIS => {
      :short => "Cryomancy. Moves can cause flinching while frostbitten.",
      :full => "Cryomancy. While this Pokemon is frostbitten, its moves have a 10% flinch chance."
    },
    :CURLIPEDE => {
      :full => "Let's Roll: Raises Defense by one stage and applies the Defense Curl status upon entering battle, doubling the power of Rollout and other rolling moves.\n\nCoil Up: On entry, gives +1 priority to the first biting move used. Priority boost is consumed after landing any biting move."
    },
    :CURRENTCRASH => {
      :full => "Reckless: Increases the damage of moves that cause recoil by 20%. While the user is enraged, all of its moves get this bonus.\n\nThundercall: After using any Electric-type move, automatically triggers a follow-up Smite at 24 base power. This physical Electric attack never misses, can paralyze targets (20% chance), and applies the Smack Down effect, grounding Flying-types."
    },
    :CURSEDBODY => {
      :short => "30% chance to disable a move that hits this Pokemon.",
      :full => "The user has a 30% chance to disable the attacker's move for 4 turns when hit by an attack. The disabled move cannot be selected until the effect wears off."
    },
    :CURSEDDOLL => {
      :full => "Bad Omen: opponents always deal their minimum damage roll, and critical hits against this Pokemon deal only 25% of their normal damage.\n\nFearless: immune to fear and enemy stat drops. Takes half damage from Ghost-type moves."
    },
    :CUTECHARM => {
      :full => "On contact (attacking or being hit), has a 50% chance to infatuate the other Pokemon, ignoring gender. Its Attack and Special Attack are halved against this Pokemon."
    },
    :DAMP => {
      :full => "If the user makes contact with another Pokemon, offensively or defensively, the other Pokemon's type is changed to pure Water. This happens immediately for multihit or priority moves and can remove STAB in the middle of an enemy's multihit move. Explosion moves also fail while this Pokemon is in battle."
    },
    :DARKESTLARIAT => {
      :desc => "The user swings both arms to hit the foe, ignoring any stat changes."
    },
    :DAVINCI => {
      :full => "Adds the Flying type to the user's types. Takes no damage from wind moves, which raise its highest attacking stat by one stage instead; Tailwind does the same."
    },
    :DEADPOWER => {
      :full => "Boosts the user's Attack stat by 50% and has a 20% chance to inflict curse on contact moves. Curse inflicts 25% max HP damage per turn until the cursed Pokemon switches out or faints. The Attack boost is multiplicative with other damage boosts."
    },
    :DEEPCUTS => {
      :full => "Slashing moves have a 50% chance to inflict bleeding on hit. Bleeding causes 1/16 max HP damage per turn, prevents healing, and negates the effects of stat stages. Rock and Ghost types are immune to bleeding. Multihits roll the activation chance on each hit."
    },
    :DEFENDORDER => {
      :desc => "Underlings form a living shield which ups the user's Sp. Def and Defense."
    },
    :DEFIANT => {
      :full => "When the user has their stats lowered by a foe, they raise their Attack by 2 stages."
    },
    :DELTASTREAM => {
      :short => "Strong Winds until switched out. Weather moves fail.",
      :full => "Creates Strong Winds lasting until user switches. Reduces super-effective damage to all active Flying-types to neutral. Weather moves such as Rain Dance fail. Cannot be overridden except by other primal weather."
    },
    :DESERTSPIRIT => {
      :full => "Summons sandstorm on entry, lasting 8 turns (12 with Smooth Rock). During sandstorm, the user's Ground-type moves bypass immunity and hit airborne Pokemon with normal effectiveness. The user is immune to sandstorm damage."
    },
    :DISGUISE => {
      :short => "Protects once against an attack.",
      :full => "Disguise blocks the first damaging move that hits the Pokemon and changes its form after."
    },
    :DOOMBRINGER => {
      :full => "Uses Doom Desire on entry. Doom Desire is a Steel-type attack with 140 power that strikes two turns later and goes through Protect. It will not target a spot that already has an attack coming."
    },
    :DRACONIZE => {
      :full => "Changes the user's Normal-type moves to Dragon-type. If the user is Dragon-type its Dragon-type moves deal neutral damage vs Fairy, otherwise it gains Dragon STAB."
    },
    :DRAGONCLAW => {
      :desc => "Huge sharp claws slash the foe. High crit. 10% bleed. Sharpness boost."
    },
    :DRAGONFLY => {
      :short => "Has the Dragon type. Avoids Ground attacks.",
      :full => "Adds the Dragon type to the user's types, in and out of battle, even if it loses the ability. Also gives the user immunity to Ground-type attacks and field effects that require you to be grounded."
    },
    :DRAGONTAIL => {
      :desc => "The foe is thrown, dragging out another Pokemon. Weaker wild Pokemon flee."
    },
    :DRAKELPHEAD => {
      :short => "First hit taken does 35% less, then drops the attacker's Atk by 1.",
      :full => "First hit taken deals 35% less damage, then lowers the attacker's Atk by 1."
    },
    :DREAMCATCHER => {
      :short => "Doubles damage if anyone is asleep. Pursues sleeping foes.",
      :full => "Dreamcatcher doubles the power of the user's moves when any Pokemon on the field is asleep, including the user and its allies. Comatose does not count for this boost. When a sleeping or Comatose foe switches out, the user's chosen attack hits it first at 1x power."
    },
    :DRILLPECK => {
      :desc => "A corkscrewing attack. High crit. 10% bleed chance. Mighty Horn boost."
    },
    :DRILLRUN => {
      :desc => "Rotates its body like a drill. High crit. 10% bleed. Mighty Horn boost."
    },
    :DROIDEKA => {
      :full => "Heatproof: Halves damage from Fire-type moves. Immune to burn damage and Attack drops from burn status.\n\nShell Armor: Incoming damage is reduced by 20% (x0.8), multiplicative with other damage reduction. Additionally, critical hits are blocked, functioning as regular hits and not activating on-crit effects like To The Bone's bleed."
    },
    :EARLYBIRD => {
      :full => "Allows the user to wake up from sleep about twice as fast. Its sleep counter is halved (rounded down) when it falls asleep."
    },
    :ECHOLOCATION => {
      :full => "In fog, deals 20% more damage and never misses. Ignores the negative effects of fog."
    },
    :ECTOPLASM => {
      :full => "Boosts the highest attacking stat by 50% in fog. Ignores the negative effects of fog."
    },
    :ELECTRICCURRENT => {
      :full => "Static: 30% chance to paralyze on contact, 10% without contact, when attacking or when hit.\n\nGrip Pincer: contact moves have a 50% chance to trap the target for 4-5 turns (7 with Grip Claw). Trapped targets take 1/8 max HP damage each turn, and the user's moves against them always hit and ignore defensive stat changes."
    },
    :ELECTRIFY => {
      :desc => "Makes the foe's move this turn Electric-type. Fails if it already moved."
    },
    :ELECTROMORPHOSIS => {
      :short => "Charges up when hit by an attack.",
      :full => "When hit by an attack, the user becomes charged up, doubling the power of its next Electric-type attack. The charge is consumed by that attack."
    },
    :ELECTROSURGE => {
      :full => "Creates Electric Terrain for 8 turns (12 with Terrain Extender) upon entry. Grounded Pokemon cannot fall asleep and their Electric moves gain a 50% power boost. Overrides other terrains when activated."
    },
    :ELUDE => {
      :short => "Uses Speed as defensive stat when hit by non-contact.",
      :full => "When hit by non-contact moves, the Pokemon uses its Speed stat instead of Defense or Special Defense for damage calculations. Choice Scarf does not affect this ability."
    },
    :EMERGENCYEXIT => {
      :full => "Each time damage drops the Pokemon below 50% HP, it switches out to safety (in a wild battle it flees). Activates on the last hit of multihit moves."
    },
    :ENCORE => {
      :desc => "Makes the foe use the move it last used repeatedly for three turns."
    },
    :ENERGYTAP => {
      :short => "Heals the user for 1/8 of the damage they deal."
    },
    :ENLIGHTENED => {
      :full => "Converts all Normal-type moves to Psychic-type. If the user is Psychic-type its Psychic-type moves have a 10% confusion chance, otherwise it gains Psychic STAB. Focus Blast never misses. Unaffected by flinch, Intimidate, or Scare."
    },
    :ETHEREALRUSH => {
      :full => "Boosts Speed by 50% in fog. Ignores the negative effects of fog."
    },
    :EVAPORATE => {
      :full => "Evaporate negates all damage from Water-type moves and sets Mist for 5 turns on the user's side when hit by Water moves. Mist protects the entire team from stat reductions caused by others, not self drops."
    },
    :FAEDOMAIN => {
      :full => "Misty Surge: creates Misty Terrain on entry, lasting 8 turns (12 with Terrain Extender).\n\nAroma Veil: protects the user and its allies from infatuation, Heal Block, Disable, Taunt, Encore and Torment."
    },
    :FEARLESS => {
      :full => "Immune to fear and to stat drops from foes. Takes half damage from Ghost-type moves."
    },
    :FIELDEXPLORER => {
      :full => "Boosts the power of field moves by 50%: Cut, Fly, Surf, Strength, Waterfall, Dive, Rock Climb, Whirlpool, Flash, Dig, (Zen) Headbutt, Hidden/Secret Power, Steel Roller, Ice Spinner, and Triple Dive."
    },
    :FLAMEBURST => {
      :desc => "Foe's ally also loses 1/4 of its HP. +1 priority. Mega Launcher boost."
    },
    :FLAMECOAT => {
      :short => "Non-Fire foes lose 1/8 max HP at the end of every turn.",
      :full => "While on the field, non-Fire foes lose 1/8 of their max HP at the end of every turn."
    },
    :FLAREBOOST => {
      :full => "Raises Special Attack by 50% when burned. Negates burn damage. Burns itself in fog. Ignores the negative effects of fog."
    },
    :FLEURCANNON => {
      :desc => "A strong beam. Harshly lowers the user's SpAtk. Mega Launcher boost."
    },
    :FLUFFIEST => {
      :full => "Reduces damage from contact moves by 75%. Fire-type moves deal x4 damage to the user. Multiplicative with other forms of damage reduction."
    },
    :FLUFFY => {
      :full => "Fluffy reduces damage from contact moves by 50%. Fire-type moves deal double damage to the user. Multiplicative with other forms of damage reduction."
    },
    :FLY => {
      :desc => "A 2-turn move. Use it to fly to any known town. Field-based."
    },
    :FOCUSBLAST => {
      :desc => "Mental power is unleashed. 10% chance to lower foe's SpDef. Mega Launcher boost."
    },
    :FOGGYEYE => {
      :full => "In fog, boosts Ghost-type moves by 50% and halves the damage of Ghost-type moves taken. Ignores the negative effects of fog."
    },
    :GHOULISHGORE => {
      :desc => "A horn encased in ghostly energy strikes with all its might. Ignores abilities. Horn based."
    },
    :HEALER => {
      :full => "50% chance at the end of each turn to cure the user's status, and a separate 50% for its ally in a double battle."
    },
    :HYDROPUMP => {
      :desc => "Blasts with a massive amount of water. 10% drench chance. Mega Launcher boost."
    },
    :ILLUMINATE => {
      :full => "Boosts the user's accuracy by 1.2x. Ignores the negative effects of fog."
    },
    :KEENEYE => {
      :full => "Prevents accuracy drops. All moves gain a 1.2x accuracy boost and ignore the target's Defense and Sp. Def raises."
    },
    :LOWVISIBILITY => {
      :full => "Summons Eerie Fog on entry, lasting 8 turns (12 with Smoke Ball). Ignores the negative effects of fog."
    },
    :MAJESTICMOTH => {
      :full => "On entry, raises the higher of Defense and Sp. Def by one stage."
    },
    :MAKEITRAIN => {
      :desc => "Throws a mass of coins at both foes. Harshly lowers the user's SpAtk. Money is earned."
    },
    :MONSTERMASH => {
      :full => "Casts Trick-or-Treat on entry, adding the Ghost type to the target until it switches out. Ignores the negative effects of fog."
    },
    :PARASITICSPORES => {
      :full => "Gains parasitic spores on entry. Each turn, affected Pokemon lose 1/8 max HP (Grass types are immune). Contact moves spread the spores to the target. They last until the holder switches out."
    },
    :POWERWHIP => {
      :desc => "Violently lashes the foe with vines or tentacles. 30% bleed chance. Hammer based."
    },
    :RESTINPEACE => {
      :full => "Restores 1/8 of max HP at the end of each turn in fog. Ignores the negative effects of fog."
    },
    :SHALLOWGRAVE => {
      :full => "Once per battle, after fainting while fog is active, the user revives at 25% max HP when you send out your next party member. This still activates when the user faints on the last turn of fog being active. Ignores the negative effects of fog."
    },
    :SHATTERNOTE => {
      :desc => "A chilly sound that bursts through anything. 30% frostbite chance."
    },
    :FORECAST => {
      :short => "Castform changes form with the weather.",
      :full => "Castform changes form and type to match the active weather (sun, rain or hail). Transforms on entry and when the weather changes."
    },
    :FOREWARN => {
      :full => "Casts an 80 BP Future Sight on the opposing Pokemon when switching in. Strikes 2 turns later and goes through Protect. The attack cannot miss. It skips a foe that already has an attack coming."
    },
    :FOSSILIZED => {
      :full => "Fossilized reduces Rock-type damage by 50% and boosts the user's Rock moves by 20%. Both are multiplicative with other sources."
    },
    :FRENZYPLANT => {
      :desc => "An enormous branch strikes. Usable every other turn. Uses highest attack."
    },
    :FURYSWIPES => {
      :desc => "Hits 2-5x with sharp claws or scythes. High crit rate. Sharpness boost."
    },
    :GLACIALRAGE => {
      :full => "After using an Ice-type move, the user follows up with a 50 BP Blizzard (Ice, never misses, hits both opponents, 20% frostbite chance)."
    },
    :GRASSYSURGE => {
      :full => "Creates Grassy Terrain for 8 turns (12 with Terrain Extender) on entry. Grounded Pokemon heal 1/16 HP per turn and their Grass moves gain 50% power. Overrides other terrains."
    },
    :GRAVITY => {
      :desc => "Gravity is upped for five turns, making flight unusable and negating Levitate."
    },
    :GRIPPINCER => {
      :full => "Contact moves have a 50% chance to trap the target (like Wrap), preventing escape or switching. Against trapped targets, the user's moves ignore defensive stat changes and always hit. Trapped targets take 1/16 max HP damage each turn (1/8 with Binding Band). Trap lasts 4-5 turns (7 with Grip Claw)."
    },
    :GROUNDED => {
      :short => "Has the Ground type, in and out of battle.",
      :full => "Adds the Ground type to the user's types, in and out of battle, even if it loses the ability."
    },
    :GUST => {
      :desc => "A gust of wind whipped up by wings. +1 priority. Air-based."
    },
    :HALFDRAKE => {
      :short => "Has the Dragon type, in and out of battle.",
      :full => "Adds the Dragon type to the user's types, in and out of battle, even if it loses the ability."
    },
    :HEATSINK => {
      :full => "Draws in Fire-type moves and gains immunity to them. Additionally, Fire-type moves boost the highest attacking stat of the user by one stage."
    },
    :HEMOLYSIS => {
      :short => "Poisoned foes can't heal and their stat raises don't count.",
      :full => "While this Pokemon is on the field, poisoned foes can't restore HP in any way, and their raised Attack, Defense, Sp. Atk, Sp. Def and Speed don't count (lowered stats still do)."
    },
    :HORNATTACK => {
      :desc => "Jabs with a sharp horn. High crit. 10% bleed chance. Mighty Horn boost."
    },
    :HURRICANE => {
      :desc => "30% chance to confuse the foe. Weather- and Air-based."
    },
    :HYDRA => {
      :full => "Boosts the user's Special Attack by one stage whenever it knocks out an opponent with a direct hit. Attacks 2-3 times per move based on number of heads. 1.25x total for 2 heads, 1.35x total for 3 heads."
    },
    :HYDROCANNON => {
      :desc => "A watery cannon blast. Usable every other turn. Uses highest attack."
    },
    :HYPERCUTTER => {
      :full => "Hyper Cutter prevents enemies from lowering the user's Attack and Special Attack stats through moves or abilities. All contact moves used by this Pokemon have their critical hit rate increased by one stage."
    },
    :HYPERSPACEFURY => {
      :desc => "Only Hoopa Unbound can use it. +1 priority. Skips Protect. Lowers user's Def."
    },
    :HYPNOTIST => {
      :full => "Boosts Hypnosis' accuracy to 90%. Does not lock accuracy to 90%, the move still gets affected by accuracy/evasiveness changes."
    },
    :INCINERATE => {
      :desc => "A fiery attack that burns up any Berry the foe may be holding."
    },
    :INNERFOCUS => {
      :short => "Blocks flinch, Intimidate, Scare, Taunt. Focus Blast never misses.",
      :full => "Focus Blast never misses. Unaffected by flinch, Intimidate, Scare, or Taunt."
    },
    :INSOMNIA => {
      :full => "Prevents falling asleep by any means, including sleep moves, Yawn, and other effects that cause sleep status. Rest will fail completely when used. If gained while asleep (via Worry Seed/Skill Swap), immediately wakes up. Can be bypassed by Mold Breaker and similar abilities."
    },
    :JUGGERNAUT => {
      :short => "Physical contact moves add 20% Def to attack. Paralysis-immune.",
      :full => "Juggernaut boosts physical contact moves by adding 20% of the user's Defense stat to attack calculations. Prevents paralysis and immediately cures the status if inflicted on the user."
    },
    :JUSTIFIED => {
      :full => "Immune to Dark-type moves, and boosts Attack or Special Attack by 1 stage when the user is hit by them, based on whichever stat is higher."
    },
    :LEAFAGE => {
      :desc => "The user attacks by pelting the target with leaves. +1 priority."
    },
    :LEAFBLADE => {
      :desc => "Slashes with a sharp leaf. High crit. 10% bleed. Sharpness boost."
    },
    :LIMBER => {
      :full => "All recoil damage to the user is halved; this includes moves with scaling recoil damage like Brave Bird, moves with crash damage like Jump Kick, or moves with fixed recoil like Steel Beam. The user's own moves cannot lower its stats. Paralysis also cannot affect the user, and if they gain Limber, existing paralysis is cured."
    },
    :LUCHALIBRE => {
      :full => "Dazzling: Blocks all priority moves from opponents targeting the user or allies.\n\nDefiant: When the user has their stats lowered by a foe, they raise their Attack by 2 stages."
    },
    :LULLABY => {
      :full => "Boosts Sing's accuracy to 90%. Does not lock accuracy to 90%, the move still gets affected by accuracy/evasiveness changes."
    },
    :MAGMAEATER => {
      :full => "When the user knocks out an opponent with a direct hit, it immediately recovers 25% of its maximum HP. Fire-type moves are super effective against Rock-types instead of resisted."
    },
    :MEGALAUNCHER => {
      :short => "Boosts Beam/Pump/Cannon/Shot/Gun/Pulse, etc. moves by 1.3x.",
      :full => "Boosts pulse, aura, beam, pump, cannon and shot moves by 30%. Ball moves are not boosted."
    },
    :MEMENTO => {
      :desc => "The user faints, but sharply lowers the foe's Attack and SpAtk."
    },
    :METALLIC => {
      :short => "Has the Steel type, in and out of battle.",
      :full => "Adds the Steel type to the user's types, in and out of battle, even if it loses the ability."
    },
    :METALLICJAWS => {
      :full => "Adds the Steel type to the user's types, in and out of battle, even if it loses the ability. Causes all biting moves to hit twice. First hit deals 100% damage, second hit deals 40%. Each hit rolls secondary effects independently (except flinch)."
    },
    :MIGHTYHORN => {
      :short => "Boosts the power of horn and drill-based moves by 1.3x."
    },
    :MIMIC => {
      :desc => "The user copies the move last used by the foe until it switches out."
    },
    :MISTYSURGE => {
      :full => "Creates Misty Terrain on entry, lasting 8 turns (12 with Terrain Extender). Misty Terrain prevents status conditions for grounded Pokemon, halves Dragon-type damage against them and, with Moves On, boosts their Fairy-type moves by 30%. Overrides existing terrain."
    },
    :MISTYTERRAIN => {
      :desc => "8 turns. Grounded Pokemon: stronger Fairy moves, no status, half Dragon damage."
    },
    :MOLDBREAKER => {
      :full => "Allows moves to ignore the target's abilities and innates that interfere with effects or reduce damage, including defense boosts such as Grass Pelt. Prism Armor and Shadow Shield still work."
    },
    :MOMENTUM => {
      :short => "Contact moves use the Speed stat for damage calculation.",
      :full => "Contact moves use the Speed stat for damage instead of Attack/Special Attack. Choice Scarf does not affect this ability."
    },
    :MOTORDRIVE => {
      :full => "Immune to Electric-type moves, and boosts Speed by 1 stage when the user is hit by them. A multihit move boosts only once."
    },
    :MULTIATTACK => {
      :desc => "A high-energy slam. The memory held sets its type. Uses highest Attack."
    },
    :MULTIHEADED => {
      :short => "Hits as many times as it has heads."
    },
    :MULTITYPE => {
      :full => "The user changes form based on the type of Plate they are currently holding. Plates cannot be removed, and Multitype cannot be overridden, suppressed, swapped, or copied in any way."
    },
    :MYSTICBLADES => {
      :short => "Slashing moves become special and deal 30% more damage."
    },
    :NASTYPLOT => {
      :desc => "The user stimulates its brain with bad thoughts, sharply raising its SpAtk."
    },
    :NIGHTSLASH => {
      :desc => "Slashes the foe. High crit. 20% bleed chance. Sharpness boost."
    },
    :NOBLEROAR => {
      :desc => "A noble roar that intimidates foes and lowers their Attack and SpAtk."
    },
    :NORMALIZE => {
      :full => "Converts all of the user's moves to Normal-type and grants damaging moves a 10% power boost. Normal-type moves bypass resistances, but not immunities."
    },
    :NORTHWIND => {
      :full => "Sets up Aurora Veil upon entering battle, cutting physical and special damage received by half for your entire team. Aurora Veil lasts 3 turns, or 5 turns with Light Clay. The user is also immune to Hail damage. Cannot trigger again if Aurora Veil is already active."
    },
    :NOSFERATU => {
      :full => "Moves that make contact deal an additional 20% damage and heal the user for 1/2 of the damage dealt. This healing applies after all hits of multi-hit moves and after recoil is applied."
    },
    :NOTURNINGBACK => {
      :full => "When HP drops to half or below for the first time, all stats increase by one stage and the user becomes unable to switch out or flee. Normal ways to bypass this effect such as Eject Button or Shed Shell still allow switching out."
    },
    :OBLIVIONWING => {
      :desc => "The user absorbs 75% of the damage inflicted. Air-based."
    },
    :OMINOUSSHROUD => {
      :full => "Phantom: Adds the Ghost type to the user's types, in and out of battle, even if it loses the ability.

Shadow Shield: Halves damage from all attacks when at full HP. Multiplicative with other damage reduction sources."
    },
    :OVERCAST => {
      :full => "Low Visibility: Summons Eerie Fog upon entry, lasting 8 turns (12 with Smoke Ball). Fog reduces stat buffs from non-Ghost/Psychic-types by 1 each turn, halves weather-based recovery, grants Ghost/Psychic-types +20% damage reduction from moves, and turns all Curses into the Ghost-type Curse. This Pokemon ignores the negative effects of fog.\n\nFrosty Presence: Uses Mist on entry."
    },
    :OWNTEMPO => {
      :short => "Immune to confusion, Intimidate, Scare and Taunt.",
      :full => "Grants immunity to confusion, Intimidate, Scare, and Taunt. Immediately cures confusion when receiving this ability."
    },
    :PARENTALBOND => {
      :full => "Makes all attacks hit twice in succession. The first hit deals 100%, while the second hit deals 25%. Each hit rolls secondary effects independently. Bypasses Fort Knox/Wonder Skin."
    },
    :PARTINGSHOT => {
      :desc => "Lowers the foe's Attack and Sp. Atk with a parting threat, then switches out."
    },
    :PHANTOM => {
      :short => "Has the Ghost type, in and out of battle.",
      :full => "Adds the Ghost type to the user's types, in and out of battle, even if it loses the ability."
    },
    :PHOTONGEYSER => {
      :desc => "Hits all nearby, even allies. Uses best Atk. Ignores Abilities. Mega Launcher boost."
    },
    :PICKPOCKET => {
      :short => "Steals the attacker's held item when hit by contact.",
      :full => "When hit by a contact move, the user steals the attacker's held item if the user is holding no item. Does not work with Mega Stones and other similar items. Wild Pokemon cannot steal."
    },
    :POISONJAB => {
      :desc => "A stabbing attack with 30% poison chance. Mighty Horn boost."
    },
    :POLARITY => {
      :short => "User and allies get +30% to their own highest stat.",
      :full => "While on the field, the user and its allies each get a 30% boost to their own highest stat."
    },
    :POSEIDONSDOMINION => {
      :full => "Uses Whirlpool upon switching into battle, a 50 BP Water-type Special move that traps the opponent for 4-5 turns. The target takes 1/16 max HP damage each turn and cannot switch out until the trap ends."
    },
    :POWDERBURST => {
      :full => "Uses Powder on entry, coating a foe with explosive powder for the rest of the turn. If the target uses a Fire-type move while coated, the move fails and it loses 25% of its max HP (no HP loss in rain)."
    },
    :PRESSURE => {
      :full => "Doubles PP usage of opposing moves. On entry, clears the foes' stat boosts and the user's own stat drops."
    },
    :PRIMANDPROPER => {
      :full => "On contact, whether attacking or being attacked, has a 50% chance to infatuate the other Pokemon (its attacks against this Pokemon do half damage). Only works on Pokemon of the opposite gender. Immune to all damage boosting ability effects from opponents, other than Parental Bond, Familia Bond and Multi-Headed."
    },
    :PRISMATICLASER => {
      :desc => "Laser beams. Uses highest Attack. Can't be used twice in a row. Mega Launcher boost."
    },
    :PROTEAN => {
      :short => "Changes type to move's type before use.",
      :full => "Before each attack, the user changes its type to match the move's type. Does not activate if the user's type is already exactly the move's type."
    },
    :PSYCHICSURGE => {
      :full => "Creates Psychic Terrain for 8 turns (12 with Terrain Extender) on entry. Grounded Pokemon are immune to priority moves from opponents. Psychic moves of grounded Pokemon gain a 50% power boost. Expanding Force hits all foes with increased power. Nature Power becomes Psychic. Overrides other existing terrains."
    },
    :PSYCHOCUT => {
      :desc => "Psychic blades strike. High crit. 20% bleed chance. Sharpness, Mighty Horn boost."
    },
    :QUASH => {
      :desc => "The foe's move is postponed so that it acts last this turn."
    },
    :QUICKDRAW => {
      :full => "Quick Draw gives a 30% chance for the user to act first in its priority bracket when using an attacking move. Stacks multiplicatively with Quick Claw for a 44% chance to activate."
    },
    :REAPERSEMBARCE => {
      :name => "Reaper's Embrace",
      :full => "Tough Claws: Contact moves are boosted by 30%.\n\nFoul Energy: Boosts Dark-type moves by 1.2x, or 1.5x when under 1/3 HP."
    },
    :RECKLESS => {
      :full => "Increases the damage of moves that cause recoil by 20%. While the user is enraged, all of its moves get this bonus."
    },
    :REJECTION => {
      :full => "On entry, uses Quash on every foe that has not moved yet this turn, so they move last. Has no effect if no foe is waiting to move."
    },
    :ROCKCLIMB => {
      :desc => "Climbs out of reach, then strikes on turn 2. 30% confusion chance. Field-based."
    },
    :ROCKTOMB => {
      :desc => "Attacks with boulders that lower Speed on hit. Throw-based."
    },
    :ROCKWRECKER => {
      :desc => "Hurls a huge rock. Uses highest Attack. Recharges after hit. Throw-based."
    },
    :ROTOTILLER => {
      :desc => "Raises Atk and SpAtk of grounded Grass-types by 1 stage, 2 on Grassy Terrain."
    },
    :SALTCIRCLE => {
      :full => "Prevents opposing Pokemon from fleeing or switching while the user is on the field. Ghost-types and Shed Shell holders can still leave. Forced switches and pivot moves like Flip Turn still work."
    },
    :SAPSIPPER => {
      :full => "Immune to Grass-type moves, and boosts highest attacking stat by 1 stage when the user is hit by them."
    },
    :SCRAPPY => {
      :full => "The user can land Normal and Fighting-type moves on Ghost-types for neutral damage. Grants immunity to Intimidate, Scare and Taunt."
    },
    :SEPIALENS => {
      :full => "Combines Tinted Lens and Sand Guard. Doubles damage when attacking with not very effective moves. During sandstorm, blocks priority moves from opponents and halves damage from special attacks. Also grants immunity to sandstorm damage."
    },
    :SHADOWCLAW => {
      :desc => "Shadow claws strike the foe. High crit. 10% bleed chance. Sharpness boost."
    },
    :SHADOWSHIELD => {
      :short => "At full HP, halves damage taken from attacks."
    },
    :SHATTEREDARMOR => {
      :full => "Battle Armor: Incoming damage is reduced by 20% (x0.8), multiplicative with other damage reduction. Additionally, critical hits are blocked, functioning as regular hits and not activating on-crit effects like To The Bone's bleed.\n\nScrapyard: Sets a layer of Spikes on the opponent's side when the user is successfully hit by a contact move. Each layer damages switching grounded Pokemon by 12.5%, 16.7%, or 25% of max HP for 1-3 layers respectively. Each hit of a multihitting attack sets a layer."
    },
    :SHIELDSDOWN => {
      :full => "Transforms Minior from Meteor Form to Core Form when HP drops to 50% or below, and back to Meteor Form when HP goes above 50% again. In Meteor Form, grants immunity to all status conditions."
    },
    :SIGHTINGSYSTEM => {
      :short => "Moves always hit. Moves under 80% accuracy get -3 priority."
    },
    :SHARPNESS => {
      :short => "Boosts the power of slashing moves by 1.5x.",
      :full => "Sharpness boosts all slashing attacks by 50%."
    },
    :SIGNALBEAM => {
      :desc => "Hits with a flashing beam. 20% confusion chance. Mega Launcher boost."
    },
    :SKILLLINK => {
      :full => "Multihit moves always hit 5 times. For moves that only hit 3 times or Population Bomb, there will be one accuracy check for all hits instead of individual checks for each hit."
    },
    :SKYDROP => {
      :desc => "Immobilizes and then slams the foe. Deals damage and triggers hazards. Throw-based."
    },
    :SMOKEYMANEUVERS => {
      :short => "Moves aimed at it are 25% less accurate in fog. Ignore fog negatives.",
      :full => "In fog, moves aimed at the user are 25% less accurate. Ignores the negative effects of fog."
    },
    :SNAILSHELL => {
      :full => "Gooey: attackers that make contact lose one stage of Speed, once per hit.\n\nShell Armor: takes 20% less damage and can't be hit by critical hits."
    },
    :SNOWCLOAK => {
      :full => "Evasion is boosted by 1.25x under hail. Immune to hail damage."
    },
    :SNOWWARNING => {
      :full => "Summons hailstorm for 8 turns (12 with Icy Rock) on entry. Damages non-Ice types by 1/16 HP per turn. With KIF's Modern Hail option on, Ice types get 1.5x Defense against physical moves in hail. Halves the effectiveness of sun related moves."
    },
    :SNUGGIE => {
      :full => "Cute Charm: contact, by either side, has a 50% chance to infatuate the other Pokemon.\n\nFur Coat: halves the damage taken from physical moves."
    },
    :SPEEDFORCE => {
      :short => "Physical contact moves use 20% of its Speed stat additionally.",
      :full => "Adds 20% of the user's Speed stat to damage when using physical contact moves. Choice Scarf does not affect this ability."
    },
    :SPIRITSHACKLE => {
      :desc => "Pins the foe's shadow so it can't escape. High crit ratio."
    },
    :SPITE => {
      :desc => "A move that cuts 4 PP from the move last used by the foe."
    },
    :STANCECHANGE => {
      :full => "Switches between Shield Mode and Sword Mode based on the move used. Damaging moves switch to Sword Mode, which swaps Attack with Defense and Sp. Atk with Sp. Def. King's Shield switches back to Shield Mode. Unsuppressable. The switch happens before attacks execute."
    },
    :STEADFAST => {
      :short => "Speed +1 if this Pokemon flinches.",
      :full => "Getting flinched raises Speed by one stage."
    },
    :STONEEDGE => {
      :desc => "Sharp stones stab from below. High crit. 20% bleed chance. Sharpness boost."
    },
    :SUMOGUARD => {
      :full => "Juggernaut: Boosts physical contact moves by adding 20% of the user's Defense stat to attack calculations. Prevents paralysis and immediately cures the status if inflicted on the user.\n\nThick Fat: Reduces damage received from Fire and Ice-type moves by 50%. Multiplicative with other sources of damage reduction."
    },
    :SUNSBOUNTY => {
      :full => "During sun, cures all status conditions at the end of the turn; and 50% chance to restore berry on turn end, 100% in sun. Includes berries that were used for Fling, Natural Gift, or eaten."
    },
    :SUPERHOTGOO => {
      :full => "When hit by a contact move, has a 30% chance to burn the attacker and lowers the attacker's Speed by one stage."
    },
    :SURPRISE => {
      :full => "In fog, counters priority moves with Astonish, a 40 BP Ghost-type attack that comes out first and always flinches. Ignores the negative effects of fog."
    },
    :TAG => {
      :full => "When an enemy attempts to switch out, automatically hits it with a 20 BP Pursuit before it leaves. Does not work while asleep or frozen."
    },
    :TALONTRAP => {
      :short => "50% to trap foes that touch it. 100% on their first turn out.",
      :full => "A foe that hits this Pokemon with a contact move has a 50% chance to be trapped, as if by the move Snap Trap. The chance is 100% on that foe's first turn out."
    },
    :TECHNICIAN => {
      :full => "Boosts moves with 60 BP or less by 1.5x. The check uses the move's power at that moment, so a move that can grow stronger is still boosted while it is at 60 BP or less."
    },
    :TEMPORALRUPTURE => {
      :full => "Roar of Time becomes a 100 BP +0 Priority attack with no recharge turn that changes the target's Ability to Slow Start (halves Attack and Speed for 5 turns)."
    },
    :TERAVOLT => {
      :full => "Allows moves to ignore the target's abilities and innates that interfere with effects or reduce damage, including defense boosts such as Grass Pelt. The user also has the Electric type on top of its own types, all the time, in and out of battle."
    },
    :TERMINALVELOCITY => {
      :short => "Non-contact moves use 20% of its Speed stat additionally."
    },
    :THUNDERCALL => {
      :full => "After using any Electric-type move, Thundercall automatically triggers a follow-up Smite attack at 20% power (24 base power). This physical Electric attack never misses, can paralyze targets (20% chance), and applies the Smack Down effect - grounding Flying-types."
    },
    :THUNDERCLOUDS => {
      :short => "Triggers 35BP Thunderbolt after using a special move.",
      :full => "Triggers 35BP Thunderbolt after using a special move."
    },
    :TOXICBOOST => {
      :full => "Increases the Pokemon's Attack stat by 50% when poisoned (regular or badly poisoned). Immediately poisons the user in Toxic Terrain if it is grounded. Nullifies poison damage."
    },
    :TOXICSHELL => {
      :full => "Shell Armor: Incoming damage is reduced by 20% (x0.8), multiplicative with other damage reduction. Additionally, critical hits are blocked, functioning as regular hits and not activating on-crit effects like To The Bone's bleed.\n\nPoison Point: Has a 30% chance to inflict poison on contact moves, both when attacking and being attacked."
    },
    :TRACE => {
      :full => "Copies the ability of an opposing Pokemon when entering battle, replacing itself in the current ability slot. Cannot copy Trace, Receiver, Power of Alchemy, and most form related abilities. In doubles, picks one valid opponent at random."
    },
    :TRANSISTOR => {
      :full => "Transistor increases the power of all Electric-type moves by 50%. Stacks multiplicatively with other damage modifiers."
    },
    :TRUANT => {
      :full => "After using an attacking move, the user loafs around on its next turn and cannot use any move. Using a status move does not cause loafing."
    },
    :TUMMYACHE => {
      :full => "Thick Fat: Reduces damage received from Fire and Ice-type moves by 50%. Multiplicative with other sources of damage reduction.\n\nCorrosion: Poison-type moves become super effective against Steel-type Pokemon. Additionally, this Pokemon can inflict poison status on any type."
    },
    :TURBOBLAZE => {
      :full => "Allows moves to ignore the target's abilities and innates that interfere with effects or reduce damage, including defense boosts such as Grass Pelt. The user also has the Fire type on top of its own types, all the time, in and out of battle."
    },
    :TWISTDIMENSION => {
      :short => "Trick Room on entry for 3 turns, or ends it if already up.",
      :full => "Sets up Trick Room on entry, lasts 3 turns. If Trick Room is already up, ends it instead."
    },
    :TWOSTEP => {
      :full => "After using a dance move, follows up with a 40 BP Revelation Dance, which matches the user's primary type."
    },
    :UNNERVE => {
      :short => "Foes can't eat Berries.",
      :full => "Prevents all opposing Pokemon from eating Berries."
    },
    :UNSTABLECORE => {
      :full => "Power Core: Adds 20% of Defense stat to physical attacks and 20% of Special Defense stat to special attacks when calculating damage.\n\nAftermath: Uses a 100BP Explosion (if Attack is higher) or Outburst (if Special Attack is higher) when knocked out by an attack. Using explosion moves will always flinch the target."
    },
    :VICTORYSTAR => {
      :full => "Boosts the accuracy of the user and its allies by 1.2x."
    },
    :VITALSPIRIT => {
      :short => "Can't sleep or be Taunted. Fighting-type moves heal status.",
      :full => "Immune to sleep and Taunt. When the Pokemon uses a Fighting-type move, it heals all status conditions immediately after the move resolves. Removes sleep when gained."
    },
    :WATERBORNE => {
      :short => "Aquatic + Adaptability.",
      :full => "Aquatic: Gives the user the Water type on top of its own types. It has this type all the time, in and out of battle.\n\nAdaptability: Raises the STAB boost on moves from 1.5x to 2.0x."
    },
    :WATERGUN => {
      :desc => "A quick squirt of water. 10% drench chance. +1 priority. Mega Launcher boost."
    },
    :WEAKARMOR => {
      :short => "If hit by a physical move: -1 Defense and +2 Speed.",
      :full => "When hit by a physical move, raises the user's Speed by 2 stages and lowers their Defense by 1 stage. Activates on each hit of a multihit move."
    },
    :WILDFIRE => {
      :full => "Uses Fire Spin upon switching into battle, a 50 BP Fire-type Special move that traps the opponent for 4-5 turns. The target takes 1/16 max HP damage each turn and cannot switch out until the trap ends."
    },
    :WIMPOUT => {
      :full => "When damage drops this Pokemon's HP below half, it switches out to safety. In a wild battle it flees, ending the battle. Can happen again after healing. Activates on the last hit of multihit moves."
    },
    :WISHMAKER => {
      :full => "Uses Wish on entry. On the following turn, the Pokemon in that spot recovers HP equal to half of the Wishmaker's max HP. Activates 3 times per battle."
    },
    :WITCHBROOM => {
      :full => "Hyper Aggressive: Makes all attacks hit twice in succession. The first hit deals 100%, while the second hit deals 25%. Each hit rolls secondary effects independently (except flinch).\n\nHover: Adds the Psychic type to the user's types, in and out of battle, even if it loses the ability. The user is immune to Ground-type moves and other ground effects such as Spikes and terrains."
    },
    :WONDERSCALE => {
      :full => "At the end of each turn, there's a 30% chance for the user to cure status conditions afflicted on them. Immune to all damage boosting ability effects from opponents, other than Parental Bond, Familia Bond and Multi-Headed."
    },
    :WRESTLESHOWMAN => {
      :full => "Flying Press and Sky Attack gain 10 BP and inflict Taunt."
    },
    :XSCISSOR => {
      :desc => "Slashes with crossed claws. High crit. 10% bleed chance. Sharpness boost."
    },
    :YUKIONNA => {
      :full => "Lowers both Attack and Special Attack of opposing Pokemon upon entry by one stage. Contact moves, dealt or taken, have a 30% chance to infatuate a foe of the opposite gender, halving its Attack and Sp. Atk when it attacks this Pokemon."
    },
    :ZENHEADBUTT => {
      :desc => "The user focuses, and strikes the foe. 30% flinch chance. Field-based."
    }
  }

  # er-config calls Keen Edge "Sharpness" now; many move texts still use the old name
  [MOVES, ER_ONLY_MOVES].each { |h| h.each_value { |m| m[:desc] = m[:desc].gsub(/keen edge/i, "Sharpness") if m[:desc] } }

  TEXT_FIXES.each do |id, fields|
    fields.each do |key, value|
      entry = key == :desc ? (MOVES[id] || ER_ONLY_MOVES[id]) : ABILITY_TEXT[id]
      entry[key] = value if entry
    end
  end

  # One spelling (the game's own) and a full stop at the end of every text
  # (er-config leaves many off)
  tidy = lambda do |t|
    next t unless t.is_a?(String)
    t = t.gsub(/\bPokemon\b/, "Pokémon")
    t =~ /[.!?)"]\z/ || t.empty? ? t : t + "."
  end
  [MOVES, ER_ONLY_MOVES].each { |h| h.each_value { |m| m[:desc] = tidy.call(m[:desc]) if m[:desc] } }
  ABILITY_TEXT.each_value { |a| [:short, :full].each { |k| a[k] = tidy.call(a[k]) if a[k] } }
end
