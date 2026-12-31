#===============================================================================
# KIF: Elite Redux - Elite Redux 2.65 abilities (batch N)
#   Mechanics follow the Elite Redux code; where the 2.65 text differs, the text.
#
#   Guardian Coat    - no sandstorm / hail damage or powder moves; physical x0.8
#   Feathercoat      - takes x0.85, or x0.7 from a resisted hit
#   Insectivore      - x1.5 to Bug types, x0.5 from Bug types
#   High Temperature - x1.5 to Steel types, x0.5 from Steel types
#   Fearless         - no fear, no stat drops from foes, resists Ghost moves
#   Earth Wire       - its Electric moves are super effective on Ground
#   Unerring         - its status moves never miss and ignore abilities
#   True Aim         - its moves never miss (not out-of-reach targets)
#   Tidal Force      - Water moves x2
#   Fight Club       - Fighting moves x2
#   Martial Arts     - punching and kicking moves x1.5
#   Bone Master      - all its moves are bone moves
#   Executioner      - its critical hits knock out
#   Perfect Pitch    - its sound moves always crit
#   Empty Handed     - x1.5 with no held item
#   Ruthless         - statused foe: x1.25 and hits its lower defense
#   Weak Spot        - hits the foe's lower defense
#   Power Horns      - horn moves x1.3 and hit Sp. Def
#   Enchanted        - Fairy moves x1.2, or x1.5 at 1/3 HP or less
#   Crest of Hope    - Fairy moves x1.3, or x1.8 at 1/3 HP or less
#   Beachball        - Normal moves do x0.5 and raise its Speed by 1
#
#   Battle AI: damage, type, accuracy, powder and status-move immunities, and a
#   sure crit with Executioner.
#===============================================================================
KIFER.er_code(:GUARDIANCOAT, :FEATHERCOAT, :INSECTIVORE, :FEARLESS, :EARTHWIRE,
              :UNERRING, :TIDALFORCE, :FIGHTCLUB, :MARTIALARTS, :BONEMASTER,
              :EXECUTIONER, :PERFECTPITCH, :EMPTYHANDED, :TRUEAIM, :RUTHLESS,
              :WEAKSPOT, :POWERHORNS, :HIGHTEMPERATURE, :ENCHANTED,
              :CRESTOFHOPE, :BEACHBALL)

module KIFER
  module BatchN
    def self.has?(battler, id)
      return KIFER::BatchH.has?(battler, id)
    end

    # Guardian Coat against a powder (Mold Breaker gets past)
    def self.coat?(battler)
      return !battler.battle.moldBreaker && has?(battler, :GUARDIANCOAT)
    end

    # The accuracy check is skipped (out-of-reach targets are still missed)
    def self.sure_hit?(user, move)
      return true if has?(user, :TRUEAIM)
      return move.statusMove? && has?(user, :UNERRING)
    end

    # Ruthless / Weak Spot: the foe's lower defense is the one that counts
    def self.lower_defense?(user, target)
      return true if has?(user, :WEAKSPOT)
      return has?(user, :RUTHLESS) && statused?(target)
    end

    def self.statused?(b)
      return b.status != :NONE || has?(b, :COMATOSE)
    end

    # Battle AI: Unerring's status moves are rated as a Mold Breaker's
    def self.unerring_ai(move, user)
      return yield if !move || !move.statusMove? || !has?(user, :UNERRING)
      old = user.instance_variable_get(:@kifer_n_breaks)
      user.instance_variable_set(:@kifer_n_breaks, true)
      begin
        return yield
      ensure
        user.instance_variable_set(:@kifer_n_breaks, old)
      end
    end

    # Battle AI: this hit is certain to be critical (no random roll)
    def self.sure_crit?(move, user, target)
      return false if target.pbOwnSide.effects[PBEffects::LuckyChant] > 0
      c = 0
      c = BattleHandlers.triggerCriticalCalcUserAbility(user.ability, user, target, c) if user.abilityActive?
      always = move.pbCritialOverride(user, target)   # the game's spelling
      return false if always < 0
      c = 99 if always > 0 || user.effects[PBEffects::LaserFocus] > 0
      return false if c <= 50
      if target.abilityActive? && !user.hasMoldBreaker?
        c = BattleHandlers.triggerCriticalCalcTargetAbility(target.ability, user, target, c)
      end
      return c > 50
    end
  end
end

#-------------------------------------------------------------------------------
# Damage multipliers
#-------------------------------------------------------------------------------
BattleHandlers::DamageCalcTargetAbility.add(:GUARDIANCOAT,
  proc { |ability, user, target, move, mults, baseDmg, type|
    mults[:final_damage_multiplier] *= 0.8 if move.physicalMove?
  }
)

BattleHandlers::DamageCalcTargetAbility.add(:FEATHERCOAT,
  proc { |ability, user, target, move, mults, baseDmg, type|
    resisted = Effectiveness.resistant?(target.damageState.typeMod)
    mults[:final_damage_multiplier] *= resisted ? 0.7 : 0.85
  }
)

{ :INSECTIVORE => :BUG, :HIGHTEMPERATURE => :STEEL }.each do |id, t|
  BattleHandlers::DamageCalcUserAbility.add(id,
    proc { |ability, user, target, move, mults, baseDmg, type|
      mults[:base_damage_multiplier] *= 1.5 if target.pbHasType?(t)
    }
  )
  BattleHandlers::DamageCalcTargetAbility.add(id,
    proc { |ability, user, target, move, mults, baseDmg, type|
      mults[:final_damage_multiplier] *= 0.5 if user.pbHasType?(t)
    }
  )
end

{ :TIDALFORCE => :WATER, :FIGHTCLUB => :FIGHTING }.each do |id, t|
  BattleHandlers::DamageCalcUserAbility.add(id,
    proc { |ability, user, target, move, mults, baseDmg, type|
      mults[:base_damage_multiplier] *= 2 if type == t
    }
  )
end

{ :ENCHANTED => [1.2, 1.5], :CRESTOFHOPE => [1.3, 1.8] }.each do |id, (normal, pinch)|
  BattleHandlers::DamageCalcUserAbility.add(id,
    proc { |ability, user, target, move, mults, baseDmg, type|
      next if type != :FAIRY
      mults[:base_damage_multiplier] *= (user.hp <= user.totalhp / 3) ? pinch : normal
    }
  )
end

BattleHandlers::DamageCalcUserAbility.add(:MARTIALARTS,
  proc { |ability, user, target, move, mults, baseDmg, type|
    mults[:base_damage_multiplier] *= 1.5 if KIFER.punch_move?(move) || KIFER.kick_move?(move)
  }
)

BattleHandlers::DamageCalcUserAbility.add(:EMPTYHANDED,
  proc { |ability, user, target, move, mults, baseDmg, type|
    mults[:base_damage_multiplier] *= 1.5 if !user.item
  }
)

BattleHandlers::DamageCalcUserAbility.add(:RUTHLESS,
  proc { |ability, user, target, move, mults, baseDmg, type|
    mults[:base_damage_multiplier] *= 1.25 if KIFER::BatchN.statused?(target)
  }
)

BattleHandlers::DamageCalcUserAbility.copy(:MIGHTYHORN, :POWERHORNS)

#-------------------------------------------------------------------------------
# Beachball (Mold Breaker doesn't get past it, as in ER)
#-------------------------------------------------------------------------------
BattleHandlers::DamageCalcTargetAbilityNonIgnorable.add(:BEACHBALL,
  proc { |ability, user, target, move, mults, baseDmg, type|
    mults[:final_damage_multiplier] *= 0.5 if type == :NORMAL
  }
)

BattleHandlers::TargetAbilityOnHit.add(:BEACHBALL,
  proc { |ability, user, target, move, battle|
    next if move.calcType != :NORMAL || target.fainted?
    next if !target.pbCanRaiseStatStage?(:SPEED, target)
    target.pbRaiseStatStageByAbility(:SPEED, 1, target, true, KIFER.ability_name(ability))
  }
)

#-------------------------------------------------------------------------------
# Perfect Pitch (the AI passes no move: the one it is looking at)
#-------------------------------------------------------------------------------
BattleHandlers::CriticalCalcUserAbility.add(:PERFECTPITCH,
  proc { |ability, user, target, c|
    m = KIFER::BatchA.crit_move || KIFER::AIInnates.current_move
    next 99 if m && KIFER.sound_move?(m)
  }
)

#-------------------------------------------------------------------------------
# True Aim / Unerring (the AI reads the accuracy handler)
#-------------------------------------------------------------------------------
BattleHandlers::AccuracyCalcUserAbility.add(:TRUEAIM,
  proc { |ability, mods, user, target, move, type|
    mods[:base_accuracy] = 0
  }
)

BattleHandlers::AccuracyCalcUserAbility.add(:UNERRING,
  proc { |ability, mods, user, target, move, type|
    mods[:base_accuracy] = 0 if move.statusMove?
  }
)

#-------------------------------------------------------------------------------
# Fearless
#-------------------------------------------------------------------------------
BattleHandlers::StatLossImmunityAbility.copy(:CLEARBODY, :FEARLESS)

class << KIFER::Fear
  alias kifer_n_can_fear? can_fear? unless method_defined?(:kifer_n_can_fear?)
  def can_fear?(target)
    return false if !kifer_n_can_fear?(target)
    return target.battle.moldBreaker || !KIFER::BatchN.has?(target, :FEARLESS)
  end
end

#-------------------------------------------------------------------------------
# Bone Master - for Bone Zone, the one thing that asks for a bone move
#-------------------------------------------------------------------------------
class << KIFER::BatchA
  alias kifer_n_bone_zone? bone_zone? unless method_defined?(:kifer_n_bone_zone?)
  def bone_zone?(user, move)
    return true if kifer_n_bone_zone?(user, move)
    return false unless user && move
    return KIFER::BatchN.has?(user, :BONEMASTER) && KIFER::BatchN.has?(user, :BONEZONE)
  end

  # Power Horns, Ruthless and Weak Spot pick the defense stat
  alias kifer_n_defense_stats defense_stats unless method_defined?(:kifer_n_defense_stats)
  def defense_stats(user, target, stat, stage, move = nil)
    return kifer_n_defense_stats(user, target, stat, stage, move) unless user && target
    if move && KIFER::BatchH::HORN_MOVES.include?(move.id) && KIFER::BatchN.has?(user, :POWERHORNS)
      stat, stage = target.spdef, target.stages[:SPECIAL_DEFENSE] + 6
    end
    stat, stage = kifer_n_defense_stats(user, target, stat, stage, move)
    if KIFER::BatchN.lower_defense?(user, target)
      stat, stage = lower_defense(user, target, move)
      stage = 6 if target.effects[PBEffects::Trapping] > 0 && KIFER::BatchN.has?(user, :GRIPPINCER)
    end
    return stat, stage
  end
end

kifer_n_bonezone = BattleHandlers::DamageCalcUserAbility[:BONEZONE]
BattleHandlers::DamageCalcUserAbility.add(:BONEZONE,
  proc { |ability, user, target, move, mults, baseDmg, type|
    kifer_n_bonezone.call(ability, user, target, move, mults, baseDmg, type)
    next if KIFER::BatchA::BONE_MOVES.include?(move.id) || !KIFER::BatchN.has?(user, :BONEMASTER)
    eff = move.pbCalcTypeMod(type, user, target)
    next if eff <= 0
    mults[:final_damage_multiplier] *= 2 if eff.to_f / Effectiveness::NORMAL_EFFECTIVE <= 0.5
  }
)

#-------------------------------------------------------------------------------
# Earth Wire, Fearless's Ghost resistance
#-------------------------------------------------------------------------------
class PokeBattle_Move
  alias kifer_n_pbCalcTypeModSingle pbCalcTypeModSingle unless method_defined?(:kifer_n_pbCalcTypeModSingle)
  def pbCalcTypeModSingle(moveType, defType, user, target)
    ret = kifer_n_pbCalcTypeModSingle(moveType, defType, user, target)
    if moveType == :ELECTRIC && defType == :GROUND && user && KIFER::BatchN.has?(user, :EARTHWIRE)
      return Effectiveness::SUPER_EFFECTIVE_ONE
    end
    return ret
  end

  alias kifer_n_pbCalcTypeMod pbCalcTypeMod unless method_defined?(:kifer_n_pbCalcTypeMod)
  def pbCalcTypeMod(moveType, user, target)
    ret = kifer_n_pbCalcTypeMod(moveType, user, target)
    if (@kifer_types || [moveType]).include?(:GHOST) && ret > 0 && target && !@battle.moldBreaker &&
       KIFER::BatchN.has?(target, :FEARLESS)
      ret /= 2.0
    end
    return ret
  end

  # Executioner: a critical hit takes all the HP left (Sturdy, Focus Sash and
  # Endure still apply when the damage is dealt)
  alias kifer_n_pbCalcDamage pbCalcDamage unless method_defined?(:kifer_n_pbCalcDamage)
  def pbCalcDamage(user, target, numTargets = 1)
    kifer_n_pbCalcDamage(user, target, numTargets)
    ds = target.damageState
    return if !ds.critical || ds.disguise || ds.calcDamage <= 0 || ds.calcDamage >= target.hp
    ds.calcDamage = target.hp if KIFER::BatchN.has?(user, :EXECUTIONER)
  end
end

class PokeBattle_Battler
  alias kifer_n_hasMoldBreaker? hasMoldBreaker? unless method_defined?(:kifer_n_hasMoldBreaker?)
  def hasMoldBreaker?
    return true if @kifer_n_breaks   # the AI rating an Unerring status move
    return kifer_n_hasMoldBreaker?
  end

  # Unerring: its status moves ignore abilities
  alias kifer_n_pbFindTargets pbFindTargets unless method_defined?(:kifer_n_pbFindTargets)
  def pbFindTargets(choice, move, user)
    @battle.moldBreaker = true if move.statusMove? && KIFER::BatchN.has?(user, :UNERRING)
    return kifer_n_pbFindTargets(choice, move, user)
  end

  alias kifer_n_pbSuccessCheckPerHit pbSuccessCheckPerHit unless method_defined?(:kifer_n_pbSuccessCheckPerHit)
  def pbSuccessCheckPerHit(move, user, target, skipAccuracyCheck)
    skipAccuracyCheck ||= KIFER::BatchN.sure_hit?(user, move)
    return kifer_n_pbSuccessCheckPerHit(move, user, target, skipAccuracyCheck)
  end

  # Guardian Coat - powder moves and weather damage
  alias kifer_n_pbSuccessCheckAgainstTarget pbSuccessCheckAgainstTarget unless method_defined?(:kifer_n_pbSuccessCheckAgainstTarget)
  def pbSuccessCheckAgainstTarget(move, user, target)
    ret = kifer_n_pbSuccessCheckAgainstTarget(move, user, target)
    return ret if !ret || !move.powderMove? || user.index == target.index || !KIFER::BatchN.coat?(target)
    @battle.pbShowAbilitySplash(target, false, true, KIFER.ability_name(:GUARDIANCOAT))
    @battle.pbDisplay(_INTL("It doesn't affect {1}...", target.pbThis(true)))
    @battle.pbHideAbilitySplash(target)
    return false
  end

  alias kifer_n_affectedByPowder? affectedByPowder? unless method_defined?(:kifer_n_affectedByPowder?)
  def affectedByPowder?(showMsg = false)
    return false if !kifer_n_affectedByPowder?(showMsg)
    return true if !KIFER::BatchN.coat?(self)
    @battle.pbDisplay(_INTL("{1} is unaffected!", pbThis)) if showMsg
    return false
  end

  alias kifer_n_takesSandstormDamage? takesSandstormDamage? unless method_defined?(:kifer_n_takesSandstormDamage?)
  def takesSandstormDamage?
    return false if KIFER::BatchN.has?(self, :GUARDIANCOAT)
    return kifer_n_takesSandstormDamage?
  end

  alias kifer_n_takesHailDamage? takesHailDamage? unless method_defined?(:kifer_n_takesHailDamage?)
  def takesHailDamage?
    return false if KIFER::BatchN.has?(self, :GUARDIANCOAT)
    return kifer_n_takesHailDamage?
  end
end

#-------------------------------------------------------------------------------
# The battle AIs
#-------------------------------------------------------------------------------
class << KIFER::AIInnates
  alias kifer_n_type_mod type_mod unless method_defined?(:kifer_n_type_mod)
  def type_mod(ret, mt, dt, user, target)
    if mt == :ELECTRIC && dt == :GROUND && user.respond_to?(:hasActiveAbility?) && has?(user, :EARTHWIRE)
      return Effectiveness::SUPER_EFFECTIVE_ONE
    end
    return kifer_n_type_mod(ret, mt, dt, user, target)
  end
end

class PokeBattle_AI
  alias kifer_n_pbCalcTypeMod pbCalcTypeMod unless method_defined?(:kifer_n_pbCalcTypeMod)
  def pbCalcTypeMod(moveType, user, target)
    ret = kifer_n_pbCalcTypeMod(moveType, user, target)
    two = @kifer_tt && @kifer_tt[1].equal?(user) && @kifer_tt[2]   # a two-type move (085)
    if (two || [moveType]).include?(:GHOST) && ret > 0 && target && !(user && user.hasMoldBreaker?) &&
       KIFER::BatchN.has?(target, :FEARLESS)
      ret /= 2.0
    end
    return ret
  end

  alias kifer_n_pbCheckMoveImmunity pbCheckMoveImmunity unless method_defined?(:kifer_n_pbCheckMoveImmunity)
  def pbCheckMoveImmunity(score, move, user, target, skill)
    KIFER::BatchN.unerring_ai(move, user) do
      return true if move && move.powderMove? && target && user.index != target.index &&
                     !user.hasMoldBreaker? && KIFER::BatchN.has?(target, :GUARDIANCOAT)
      return kifer_n_pbCheckMoveImmunity(score, move, user, target, skill)
    end
  end

  if method_defined?(:moldbroken)   # DemICE's
    alias kifer_n_moldbroken moldbroken unless method_defined?(:kifer_n_moldbroken)
    def moldbroken(attacker, opponent, function = "none")
      return true if attacker.instance_variable_get(:@kifer_n_breaks)
      return kifer_n_moldbroken(attacker, opponent, function)
    end
  end

  alias kifer_n_pbGetMoveScore pbGetMoveScore unless method_defined?(:kifer_n_pbGetMoveScore)
  def pbGetMoveScore(move, user, target, skill = 100)
    return KIFER::BatchN.unerring_ai(move, user) { kifer_n_pbGetMoveScore(move, user, target, skill) }
  end

  # Executioner with a sure crit: the hit is a KO
  alias kifer_n_pbRoughDamage pbRoughDamage unless method_defined?(:kifer_n_pbRoughDamage)
  def pbRoughDamage(move, user, target, *args)
    dmg = kifer_n_pbRoughDamage(move, user, target, *args)
    return dmg if !dmg.is_a?(Numeric) || dmg <= 0 || !target || dmg >= target.hp
    return dmg if !move.damagingMove? || !KIFER::BatchN.has?(user, :EXECUTIONER)
    sure = KIFER::AIInnates.with_move(move) { KIFER::BatchN.sure_crit?(move, user, target) }
    return sure ? target.hp : dmg
  end
end
