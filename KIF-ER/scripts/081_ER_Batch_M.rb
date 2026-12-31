#===============================================================================
# KIF: Elite Redux – Elite Redux abilities PIF doesn't have (batch M)
#   Mechanics follow the Elite Redux code.
#
#   Sun Dance       – after it uses a dance move: Sunny Day, once a turn
#   Hemolysis       – while one is on the field, a poisoned foe can't heal (its
#                     own healing moves fail) and its raised Attack, Defense, Sp. Atk, Sp. Def and Speed
#                     don't count (they aren't removed; drops still count, and
#                     accuracy and evasion are left alone)
#   Photokinesis    – light moves x1.3
#   Photon Burst    – Photokinesis, and light moves hit Defense
#   Set Ablaze      – a Pokemon it burns becomes afraid too ("New battle
#                     effects" setting)
#   Beautiful Music – its sound attacks: 50% chance to infatuate, any gender
#                     (ER's infatuation, "New battle effects" setting)
#   Thick Blubber   – Fire and Ice damage x0.25 (Mold Breaker too), Speed halved
#
#   Battle AI: counts the Hemolysis stages, Photon Burst's stat, the damage
#   and Speed changes and Set Ablaze's fear. Sun Dance and Beautiful Music's
#   chance aren't scored.
#===============================================================================
KIFER.er_code(:SUNDANCE, :HEMOLYSIS, :PHOTOKINESIS, :PHOTONBURST, :SETABLAZE,
              :BEAUTIFULMUSIC, :THICKBLUBBER)

module KIFER
  module BatchM
    # Elite Redux's light moves that this game has (not in it yet: Sparkling
    # Barrage, Merculight, Arc Blast, Glitter Beam, Luster Glow, Sparkling
    # Blast, Scorching Ray)
    LIGHT_MOVES = [:AURORABEAM, :SOLARBEAM, :CONFUSERAY, :LIGHTSCREEN, :FLASH,
                   :SYNTHESIS, :MOONLIGHT, :LUSTERPURGE, :SIGNALBEAM, :POWERGEM,
                   :ENERGYBALL, :MIRRORSHOT, :FLASHCANNON, :TECHNOBLAST,
                   :DAZZLINGGLEAM, :LIGHTOFRUIN, :SOLARBLADE, :SPOTLIGHT,
                   :PHOTONGEYSER, :ARCBLAST, :GLITTERBEAM, :LUSTERGLOW,
                   :SCORCHINGRAY, :SPARKLEBLAST]
    # stages Hemolysis stops from counting while raised
    BUFFS = [:ATTACK, :DEFENSE, :SPECIAL_ATTACK, :SPECIAL_DEFENSE, :SPEED]

    #---------------------------------------------------------------------------
    # Sun Dance
    #---------------------------------------------------------------------------
    def self.sun_dance(user, choice)
      move = choice[2]
      return if !move.is_a?(PokeBattle_Move) || !move.danceMove? || KIFER.in_extra_move?(user)
      battle = user.battle
      return if battle.decision > 0 || user.fainted?
      return if user.lastMoveUsed != move.id || user.lastMoveFailed
      return if user.effects[PBEffects::TwoTurnAttack]
      return if !KIFER.on_field?(battle, :SUNDANCE) || !KIFER::BatchH.has?(user, :SUNDANCE)
      used = user.instance_variable_get(:@kifer_m_sundance)
      return if used && used[0] == battle.turnCount && used[1].equal?(user.pokemon)
      user.instance_variable_set(:@kifer_m_sundance, [battle.turnCount, user.pokemon])
      KIFER::BatchF.use_extra_move(user, :SUNNYDAY, -1, nil, :SUNDANCE)
    end

    #---------------------------------------------------------------------------
    # Hemolysis
    #---------------------------------------------------------------------------
    def self.hemolyzed?(b)
      return false if !b || b.status != :POISON
      battle = b.battle
      return false if !battle || !KIFER.on_field?(battle, :HEMOLYSIS)
      battle.eachOtherSideBattler(b.index) { |o| return true if KIFER::BatchH.has?(o, :HEMOLYSIS) }
      return false
    end

    # Runs the block with the hemolyzed battlers' raised stages at 0
    def self.capped(*battlers)
      saved = []
      battlers.uniq.each do |b|
        next if !hemolyzed?(b) || !b.stages
        saved << [b, b.stages.dup]
        BUFFS.each { |s| b.stages[s] = 0 if b.stages[s] > 0 }
      end
      begin
        return yield
      ensure
        saved.each { |b, stages| stages.each { |k, v| b.stages[k] = v } }
      end
    end

    # Recover, Rest and the like (not Wish, Healing Wish or Lunar Dance, which
    # heal later)
    def self.heal_blocked?(move, user)
      return false if !user || !move.healingMove? || !hemolyzed?(user)
      return false if ["0D7", "0E3", "0E4"].include?(move.function)
      t = move.pbTarget(user)
      return t && t.id == :User ? true : false
    end

    # Every move class with its own stat choice (Foul Play, Psyshock...); not
    # the whole of pbCalcDamage, so Stored Power still counts the raises
    def self.hook_stats
      [:pbGetAttackStats, :pbGetDefenseStats].each do |meth|
        ObjectSpace.each_object(Class).select { |c| c <= PokeBattle_Move }.each do |c|
          next if !c.name || !c.instance_methods(false).include?(meth)
          orig = :"kifer_m_#{meth}_#{c.name}"
          next if c.method_defined?(orig)
          c.send(:alias_method, orig, meth)
          c.send(:define_method, meth) do |user, target|
            next KIFER::BatchM.capped(user, target) { send(orig, user, target) }
          end
        end
      end
    end

    #---------------------------------------------------------------------------
    # Set Ablaze: what the fear a burning move would add is worth to the AI
    #---------------------------------------------------------------------------
    def self.burn_fear_value(ai, move, user, target)
      return 0 if !target || user.equal?(target) || !user.opposes?(target)
      return 0 if !KIFER::BatchH.has?(user, :SETABLAZE) || !KIFER::Fear.can_fear?(target)
      func = KIFER.pif_function(move)
      return 0 if !["00A", "00B", "017", "0C6"].include?(func)
      return 0 if !target.pbCanBurn?(user, false, move)
      chance = 100.0   # Will-O-Wisp
      if !move.statusMove?
        return 0 if move.addlEffect > 0 && user.hasActiveAbility?(:SHEERFORCE)
        chance = move.pbAdditionalEffectChance(user, target).to_f
        chance *= 0.1 if func == "00B"
        chance /= 3 if func == "017"
      end
      value = KIFER::AI::STATUS_VALUE * [chance, 100].min / 100.0
      value *= 1 + KIFER::AI::FEAR_TRAP_BONUS if value > 0 && KIFER::AI.foe_wants_out?(ai, user, target)
      return value
    rescue StandardError => e
      KIFER.log("AI Set Ablaze: #{e.class}: #{e.message}")
      return 0
    end

    #---------------------------------------------------------------------------
    # Beautiful Music: ER's infatuation, whatever the genders
    #---------------------------------------------------------------------------
    def self.serenade(ability, user, target)
      return if !KIFER.feature_on?(:erlove)
      return if user.fainted? || target.fainted? || user.equal?(target)
      return if target.effects[PBEffects::Attract] >= 0
      battle = user.battle
      if !battle.moldBreaker
        return if target.hasActiveAbility?([:OBLIVIOUS, :AROMAVEIL])
        veil = false
        target.eachAlly { |a| veil = true if a.hasActiveAbility?(:AROMAVEIL) }
        return if veil
      end
      return if battle.pbRandom(100) >= 50
      battle.pbShowAbilitySplash(user, false, true, KIFER.ability_name(ability))
      KIFER::Specials2.love = true
      begin
        target.pbAttract(user)
      ensure
        KIFER::Specials2.love = false
      end
      battle.pbHideAbilitySplash(user)
    end
  end
end

#-------------------------------------------------------------------------------
# Sun Dance – with batch I's follow-ups, while Backstreet Boy's kicks still
# count as dance moves
#-------------------------------------------------------------------------------
class << KIFER::BatchI
  alias kifer_m_follow_ups follow_ups unless method_defined?(:kifer_m_follow_ups)
  def follow_ups(user, choice)
    kifer_m_follow_ups(user, choice)
    KIFER::BatchM.sun_dance(user, choice)
  end
end

#-------------------------------------------------------------------------------
# Hemolysis – a healing move fails (through the check 031 puts on every
# healing move, so "HP was restored" never shows)
#-------------------------------------------------------------------------------
class << KIFER::Statuses
  alias kifer_m_bleed_heal_cure bleed_heal_cure unless method_defined?(:kifer_m_bleed_heal_cure)
  def bleed_heal_cure(move, user)
    if KIFER::BatchM.heal_blocked?(move, user)
      user.battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return kifer_m_bleed_heal_cure(move, user)
  end
end

#-------------------------------------------------------------------------------
# Hemolysis – healing, Speed and attacking / defending stats; Set Ablaze
#-------------------------------------------------------------------------------
class PokeBattle_Battler
  alias kifer_m_canHeal? canHeal? unless method_defined?(:kifer_m_canHeal?)
  def canHeal?
    return false if KIFER::BatchM.hemolyzed?(self)
    return kifer_m_canHeal?
  end

  alias kifer_m_pbRecoverHP pbRecoverHP unless method_defined?(:kifer_m_pbRecoverHP)
  def pbRecoverHP(amt, anim = true, anyAnim = true)
    return 0 if amt > 0 && KIFER::BatchM.hemolyzed?(self)
    return kifer_m_pbRecoverHP(amt, anim, anyAnim)
  end

  alias kifer_m_pbSpeed pbSpeed unless method_defined?(:kifer_m_pbSpeed)
  def pbSpeed
    return KIFER::BatchM.capped(self) { kifer_m_pbSpeed }
  end

  # Set Ablaze: burns with a source (not Flame Orb or its own)
  alias kifer_m_pbInflictStatus pbInflictStatus unless method_defined?(:kifer_m_pbInflictStatus)
  def pbInflictStatus(newStatus, newStatusCount = 0, msg = nil, user = nil)
    kifer_m_pbInflictStatus(newStatus, newStatusCount, msg, user)
    return if newStatus != :BURN || !user || user.equal?(self)
    KIFER::Fear.inflict(self, user, :SETABLAZE) if KIFER::BatchH.has?(user, :SETABLAZE)
  end
end

KIFER::BatchM.hook_stats

class PokeBattle_AI
  alias kifer_m_pbRoughStat pbRoughStat unless method_defined?(:kifer_m_pbRoughStat)
  def pbRoughStat(battler, stat, skill)
    return KIFER::BatchM.capped(battler) { kifer_m_pbRoughStat(battler, stat, skill) }
  end

  alias kifer_m_pbRoughDamage pbRoughDamage unless method_defined?(:kifer_m_pbRoughDamage)
  def pbRoughDamage(move, user, target, *args)
    return KIFER::BatchM.capped(user, target) { kifer_m_pbRoughDamage(move, user, target, *args) }
  end
end

#-------------------------------------------------------------------------------
# Photokinesis / Photon Burst
#-------------------------------------------------------------------------------
[:PHOTOKINESIS, :PHOTONBURST].each do |id|
  BattleHandlers::DamageCalcUserAbility.add(id,
    proc { |ability, user, target, move, mults, baseDmg, type|
      mults[:base_damage_multiplier] *= 1.3 if KIFER::BatchM::LIGHT_MOVES.include?(move.id)
    }
  )
end

# Defense goes in before batch A's changes, so Elude and the like still win
class << KIFER::BatchA
  alias kifer_m_defense_stats defense_stats unless method_defined?(:kifer_m_defense_stats)
  def defense_stats(user, target, stat, stage, move = nil)
    if move && user && target && KIFER::BatchM::LIGHT_MOVES.include?(move.id) &&
       KIFER::BatchH.has?(user, :PHOTONBURST)
      stat, stage = target.defense, target.stages[:DEFENSE] + 6
    end
    return kifer_m_defense_stats(user, target, stat, stage, move)
  end
end

#-------------------------------------------------------------------------------
# The AI: Set Ablaze (damaging moves, then Will-O-Wisp), Hemolysis (no point
# healing)
#-------------------------------------------------------------------------------
class << KIFER::AI
  alias kifer_m_added_status_value added_status_value unless method_defined?(:kifer_m_added_status_value)
  def added_status_value(ai, move, user, target)
    ret = kifer_m_added_status_value(ai, move, user, target)
    return ret + KIFER::BatchM.burn_fear_value(ai, move, user, target)
  end

  alias kifer_m_adjust_score adjust_score unless method_defined?(:kifer_m_adjust_score)
  def adjust_score(ai, score, move, user, target)
    ret = kifer_m_adjust_score(ai, score, move, user, target)
    return ret if !ret.is_a?(Numeric) || ret <= 0 || !move.statusMove?
    return 0 if KIFER::BatchM.heal_blocked?(move, user)
    add = KIFER::BatchM.burn_fear_value(ai, move, user, target)
    return add > 0 ? ret + add.round : ret
  end
end

#-------------------------------------------------------------------------------
# Beautiful Music
#-------------------------------------------------------------------------------
BattleHandlers::UserAbilityOnHit.add(:BEAUTIFULMUSIC,
  proc { |ability, user, target, move, battle|
    KIFER::BatchM.serenade(ability, user, target) if KIFER.sound_move?(move)
  }
)

#-------------------------------------------------------------------------------
# Thick Blubber
#-------------------------------------------------------------------------------
BattleHandlers::DamageCalcTargetAbilityNonIgnorable.add(:THICKBLUBBER,
  proc { |ability, user, target, move, mults, baseDmg, type|
    mults[:final_damage_multiplier] *= 0.25 if type == :FIRE || type == :ICE
  }
)

BattleHandlers::SpeedCalcAbility.add(:THICKBLUBBER,
  proc { |ability, battler, mult|
    next mult * 0.5
  }
)

#-------------------------------------------------------------------------------
# Hemolysis: an HP item has no effect, so it goes back to the Bag
#-------------------------------------------------------------------------------
unless Object.private_method_defined?(:kifer_m_pbBattleHPItem) || Object.method_defined?(:kifer_m_pbBattleHPItem)
  alias kifer_m_pbBattleHPItem pbBattleHPItem
end

def pbBattleHPItem(pkmn, battler, restoreHP, scene)
  if battler && KIFER::BatchM.hemolyzed?(battler)
    scene.pbDisplay(_INTL("It won't have any effect."))
    return false
  end
  return kifer_m_pbBattleHPItem(pkmn, battler, restoreHP, scene)
end
