#===============================================================================
# KIF: Elite Redux – PIF moves whose ER description needs more than PIF's effect
#   Used only while the "Moves" setting is On; with Moves Off every move is PIF's.
#   Draining Kiss  – heals half (PIF: 75%).
#   Flame Burst    – the target's ally loses 1/4 of its current HP.
#   Heal Bell      – also heals the user 30%, as Aromatherapy (063).
#   Gear Up        – the user: Speed +2, Sp. Atk +1.
#   Guard / Power / Speed Swap, Power Trick – stats and stat stages.
#   Echoed Voice, Fury Cutter – 3 hits of rising power (Triple Kick).
#   Shell Trap     – keeps PIF's target (the data's "depends" hits nothing).
#   Misty Terrain  – grounded Pokemon's Fairy moves x1.3.
#   Volt Tackle    – 25% recoil.
#   Skull Bash     – Attack (not Defense) +1 while charging.
#   Rototiller     – 2 stages on Grassy Terrain.
#   Tearful Look   – Sp. Atk only.
#   Play Nice, Noble Roar, Supersonic – both foes.
#   Reflect Type   – the target takes the user's types.
#   Signal Beam 20% confusion; Fleur Cannon is a Mega Launcher move.
#===============================================================================
module KIFER
  module MoveTextRules
    # new code => the PIF code the AI scores it as
    AI_AS = { "KERS01" => "074", "KERS02" => "02B", "KERS03" => "053", "KERS04" => "052",
              "KERS05" => "161", "KERS06" => "057", "KERS07" => "0C8", "KERS08" => "0FD",
              "KERS09" => "13E", "KERS10" => "045", "KERS11" => "000" }

    module_function

    # the stored values: the readers are swapped while a Wonder Room is up
    def swap_stats(a, b, *stats)
      stats.each do |s|
        iv = :"@#{s}"
        mine = a.instance_variable_get(iv)
        a.instance_variable_set(iv, b.instance_variable_get(iv))
        b.instance_variable_set(iv, mine)
      end
    end
  end
end

class PokeBattle_Move_KERS01 < PokeBattle_Move   # Flame Burst
  def pbEffectWhenDealingDamage(user, target)
    target.eachAlly do |b|
      next if !b.near?(target.index) || !b.takesIndirectDamage?
      old = b.hp
      b.pbReduceHP(b.hp / 4, false)
      @battle.pbDisplay(_INTL("The bursting flame hit {1}!", b.pbThis(true)))
      b.pbItemHPHealCheck
      b.pbEffectsOnSwitchIn(true) if b.pbAbilitiesOnDamageTaken(old)
    end
  end
end

class PokeBattle_Move_KERS02 < PokeBattle_MultiStatUpMove   # Gear Up
  def initialize(battle, move)
    super
    @statUp = [:SPEED, 2, :SPECIAL_ATTACK, 1]
  end
end

class PokeBattle_Move_KERS03 < PokeBattle_Move_053   # Guard Swap
  def pbEffectAgainstTarget(user, target)
    super
    KIFER::MoveTextRules.swap_stats(user, target, :defense, :spdef)
  end
end

class PokeBattle_Move_KERS04 < PokeBattle_Move_052   # Power Swap
  def pbEffectAgainstTarget(user, target)
    super
    KIFER::MoveTextRules.swap_stats(user, target, :attack, :spatk)
  end
end

class PokeBattle_Move_KERS05 < PokeBattle_Move_161   # Speed Swap
  def pbEffectAgainstTarget(user, target)
    user.stages[:SPEED], target.stages[:SPEED] = target.stages[:SPEED], user.stages[:SPEED]
    super
  end
end

class PokeBattle_Move_KERS06 < PokeBattle_Move_057   # Power Trick
  def pbEffectGeneral(user)
    user.stages[:ATTACK], user.stages[:DEFENSE] = user.stages[:DEFENSE], user.stages[:ATTACK]
    # the stored values, not 057's readers: those are swapped under a Wonder Room
    atk = user.instance_variable_get(:@attack)
    user.instance_variable_set(:@attack, user.instance_variable_get(:@defense))
    user.instance_variable_set(:@defense, atk)
    user.effects[PBEffects::PowerTrick] = !user.effects[PBEffects::PowerTrick]
    @battle.pbDisplay(_INTL("{1} switched its Attack and Defense!", user.pbThis))
  end
end

class PokeBattle_Move_KERS07 < PokeBattle_Move_0C8   # Skull Bash
  def pbChargingTurnEffect(user, target)
    user.pbRaiseStatStage(:ATTACK, 1, user) if user.pbCanRaiseStatStage?(:ATTACK, user, self)
  end
end

class PokeBattle_Move_KERS08 < PokeBattle_Move_0FD   # Volt Tackle
  def pbRecoilDamage(user, target)
    return (target.damageState.totalHPLost / 4.0).round
  end
end

class PokeBattle_Move_KERS09 < PokeBattle_Move_13E   # Rototiller
  def pbEffectAgainstTarget(user, target)
    n = (@battle.field.terrain == :Grassy) ? 2 : 1
    anim = true
    [:ATTACK, :SPECIAL_ATTACK].each do |s|
      next if !target.pbCanRaiseStatStage?(s, user, self)
      anim = false if target.pbRaiseStatStage(s, n, user, anim)
    end
  end
end

class PokeBattle_Move_KERS10 < PokeBattle_Move_13A   # Tearful Look
  def initialize(battle, move)
    super
    @statDown = [:SPECIAL_ATTACK, 1]
  end
end

class PokeBattle_Move_KERS11 < PokeBattle_Move   # Reflect Type
  def ignoresSubstitute?(user); return true; end

  def pbFailsAgainstTarget?(user, target)
    if user.pbTypes(true).empty? || !target.canChangeType? ||
       (user.pbTypes == target.pbTypes && user.effects[PBEffects::Type3] == target.effects[PBEffects::Type3])
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.pbChangeTypes(user)
    @battle.pbDisplay(_INTL("{1}'s type changed to match {2}'s!", target.pbThis, user.pbThis(true)))
  end
end

class PokeBattle_Move
  alias kifer_mtr_pbCalcDamageMultipliers pbCalcDamageMultipliers unless method_defined?(:kifer_mtr_pbCalcDamageMultipliers)
  def pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    kifer_mtr_pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    if type == :FAIRY && @battle.field.terrain == :Misty && KIFER::Moves.applied? && user.affectedByTerrain?
      multipliers[:base_damage_multiplier] *= 1.3
    end
  end
end

# AI scoring and Enrage wrap (069); Sleep Talk and co. treat Skull Bash as before
KIFER::AIAs.add(KIFER::MoveTextRules::AI_AS)
KIFER::MoveFxAttacks::BLACKLIST_LIKE["KERS07"] = "0C8"

KIFER::Moves.coded(:DRAININGKISS, function_code: "0DD")
KIFER::Moves.coded(:FLAMEBURST, function_code: "KERS01")
KIFER::Moves.coded(:HEALBELL, function_code: "KERC09")
KIFER::Moves.coded(:GEARUP, function_code: "KERS02", target: :User)
KIFER::Moves.coded(:GUARDSWAP, function_code: "KERS03")
KIFER::Moves.coded(:POWERSWAP, function_code: "KERS04")
KIFER::Moves.coded(:SPEEDSWAP, function_code: "KERS05")
KIFER::Moves.coded(:POWERTRICK, function_code: "KERS06")
KIFER::Moves.coded(:ECHOEDVOICE, :FURYCUTTER, function_code: "0BF")
KIFER::Moves.coded(:SHELLTRAP, target: :AllNearFoes)
KIFER::Moves.coded(:SKULLBASH, function_code: "KERS07")
KIFER::Moves.coded(:VOLTTACKLE, function_code: "KERS08")
KIFER::Moves.coded(:ROTOTILLER, function_code: "KERS09")
KIFER::Moves.coded(:TEARFULLOOK, function_code: "KERS10")
KIFER::Moves.coded(:REFLECTTYPE, function_code: "KERS11")
KIFER::Moves.coded(:PLAYNICE, :NOBLEROAR, :SUPERSONIC, target: :AllNearFoes)
KIFER::Moves.coded(:SIGNALBEAM, chance: 20)
KIFER::Moves.coded(:FLEURCANNON, flags: "befm")
