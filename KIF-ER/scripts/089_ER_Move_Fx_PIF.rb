#===============================================================================
# KIF: Elite Redux – the last PIF moves that kept PIF's version (88 moves)
#   Each move's rule is its ER text; the ER source fills in what the text
#   leaves open. Most of them only needed a PIF class or one of 062's. The new
#   classes:
#   Cut, Slash, Razor Leaf – always a critical hit, bleed chance
#   Frost Breath    – always a critical hit, frostbite chance
#   Horn Drill      – bleed chance; ignores the target's ability and stages
#   False Swipe     – can't KO, bleed chance
#   Captivate       – double damage to an infatuated target
#   Chip Away       – 40% Attack -1 and 40% Defense -1, rolled apart
#   Wring Out       – Core Enforcer's effect, ignores abilities
#   Dive, Surf, Whirlpool, Splash, Water Spout – drench chance
#   Dragon Rage     – hits types immune to it neutrally
#   Dragon Rush     – flinch chance, 1/3 recoil
#   Fire, Grass, Water Pledge – rainbow (user's side), swamp or sea of fire
#                     (target's side) from the weather and Grassy Terrain
#   Fissure         – plain hit, also on Pokemon underground
#   Fling           – 90 power, 130 with an Iron Ball or Big Nugget; a gem
#                     gives its type
#   Stomp           – removes the terrain, flinch chance
#   Twister         – traps; double damage to a Pokemon in the air
#   Muddy Water, Flying Press – the better of two types against each target
#                     (ER's source compares the damage and takes the higher)
#   Nature Power    – Terrain Pulse's rules, Toxic Terrain = Poison
#   Nightmare       – hits a sleeping target and gives it nightmares
#   Poison Tail     – forces a switch, poison chance
#   Punishment      – +20 power per raised stage of the user (up to 200);
#                     ignores the target's raised defenses
#   Razor Wind      – no charge turn; +1 priority under either side's Tailwind
#   Scary Face, Worry Seed – also cause fear
#   Spiky Shield    – contact makes the attacker bleed
#   Spit Up         – the user's first type; uses a stockpile instead of PP
#   Steamroller     – the turn order counts the user's Speed x1.5
#   Battle AI (both): scored as the PIF move each works like; powers, critical
#   hits and the two-type moves' better type are in its damage estimate.
#===============================================================================
module KIFER
  module MoveFxPIF
    AI_AS = { "KERG01" => "0A0", "KERG02" => "0A0", "KERG03" => "000", "KERG04" => "0E9",
              "KERG05" => "000", "KERG06" => "042", "KERG07" => "165", "KERG08" => "0EC",
              "KERG09" => "000", "KERG10" => "00F", "KERG11" => "000", "KERG12" => "000",
              "KERG13" => "0F7", "KERG14" => "00F", "KERG15" => "0CF", "KERG16" => "0CF",
              "KERG17" => "047", "KERG18" => "000", "KERG19" => "000", "KERG20" => "10F",
              "KERG21" => "0EC", "KERG22" => "000", "KERG23" => "000", "KERG24" => "04D",
              "KERG25" => "0AA", "KERG26" => "000", "KERG27" => "000", "KERG28" => "000",
              "KERG29" => "000", "KERG30" => "000", "KERG31" => "064" }
    AI_CRIT  = ["KERG01", "KERG02"]
    # their pbBaseDamage only reads: the AI asks it directly
    AI_POWER = ["KERG05", "KERG08", "KERG15", "KERG19", "KERG22", "KERG27", "KERG30"]
    TWO_TYPES = { :MUDDYWATER => [:GROUND, :WATER], :FLYINGPRESS => [:FIGHTING, :FLYING] }
    TERRAIN_TYPE = { :Electric => :ELECTRIC, :Grassy => :GRASS, :Misty => :FAIRY,
                     :Psychic => :PSYCHIC, :Toxic => :POISON }

    module_function

    def raining?(battle)
      return [:Rain, :HeavyRain].include?(battle.pbWeather)
    end

    # The terrain type Nature Power takes, nil if none reaches the user
    def terrain_type(battle, user)
      return user.affectedByTerrain? ? TERRAIN_TYPE[battle.field.terrain] : nil
    end

    # Which of a two-type move's types hurts this target more; the first on a tie
    def better_type(types, user, target)
      battle = user.battle
      return types.each_with_index.max_by do |t, i|
        v = (t == :GROUND && target.airborne?) ? 0.0 : yield(t).to_f
        v *= 1.5 if user.pbHasType?(t)
        if t == :WATER
          v *= 1.5 if raining?(battle)
          v *= 0.5 if KIFER::BatchH.sunny?(battle)
        end
        next [v, -i]
      end[0]
    end

    def bleed(move, user, target)
      return if target.damageState.substitute || !KIFER.feature_on?(:bleeding)
      target.pbBleed(user) if target.pbCanBleed?(user, false, move)
    end

    def drench(user, target)   # the move's chance is already rolled
      KIFER::Drench.on_hit(user, target, nil, 100) if !target.damageState.substitute
    end
  end
end

#-------------------------------------------------------------------------------
# Move classes (used only while Moves is On)
#-------------------------------------------------------------------------------
class PokeBattle_Move_KERG01 < PokeBattle_Move_KERB27   # Cut, Slash, Razor Leaf
  def pbCritialOverride(user, target); return 1; end
end

class PokeBattle_Move_KERG02 < PokeBattle_Move_00C   # Frost Breath
  def pbCritialOverride(user, target); return 1; end
end

class PokeBattle_Move_KERG03 < PokeBattle_Move_KERB27   # Horn Drill
  def pbChangeUsageCounters(user, specialUsage)   # as Sunsteel Strike (163)
    super
    @battle.moldBreaker = true if !specialUsage
  end

  def pbCalcAccuracyModifiers(user, target, modifiers)
    super
    modifiers[:evasion_stage] = 0
  end

  def pbGetDefenseStats(user, target)
    stat, _stage = super
    return stat, 6
  end
end

class PokeBattle_Move_KERG04 < PokeBattle_Move_0E9   # False Swipe
  def pbAdditionalEffect(user, target); KIFER::MoveFxPIF.bleed(self, user, target); end
end

class PokeBattle_Move_KERG05 < PokeBattle_Move   # Captivate
  def pbBaseDamage(baseDmg, user, target)
    return target.effects[PBEffects::Attract] >= 0 ? baseDmg * 2 : baseDmg
  end
end

class PokeBattle_Move_KERG06 < PokeBattle_Move   # Chip Away
  # The battler rolls once: for "at least one drop" here, then which one below
  def pbAdditionalEffectChance(user, target, effectChance = 0)
    @kifer_chip = [super, 100].min
    return @kifer_chip if @kifer_chip <= 0
    return (100 - ((100 - @kifer_chip)**2) / 100.0).round
  end

  def pbAdditionalEffect(user, target)
    return if target.damageState.substitute
    p = @kifer_chip || 100
    both = p * p
    one = p * (100 - p)
    r = @battle.pbRandom(both + one * 2)
    stats = r < both ? [:ATTACK, :DEFENSE] : [r < both + one ? :ATTACK : :DEFENSE]
    stats.each { |s| target.pbLowerStatStage(s, 1, user) if target.pbCanLowerStatStage?(s, user, self) }
  end
end

class PokeBattle_Move_KERG07 < PokeBattle_Move_165   # Wring Out
  def pbChangeUsageCounters(user, specialUsage)
    super
    @battle.moldBreaker = true if !specialUsage
  end
end

# Dive keeps PIF's code: it is what hides the user underwater (as Toxic Plunge, 073)
class PokeBattle_Move_0CB
  alias kifer_pif_pbAdditionalEffect pbAdditionalEffect unless method_defined?(:kifer_pif_pbAdditionalEffect)
  def pbAdditionalEffect(user, target)
    return kifer_pif_pbAdditionalEffect(user, target) if @id != :DIVE
    KIFER::MoveFxPIF.drench(user, target)
  end
end

class PokeBattle_Move_KERG08 < PokeBattle_Move_0EC   # Roar of Time
  include KIFER::TemporalRupture

  def pbBaseDamage(baseDmg, user, target)
    return kifer_sp1_rupture?(user) ? 100 : baseDmg
  end

  def pbEffectAgainstTarget(user, target)
    return super if !kifer_sp1_rupture?(user)
    kifer_sp1_slow_start(user, target)
  end

  def pbSwitchOutTargetsEffect(user, *args)
    super if !kifer_sp1_rupture?(user)
  end
end

BattleHandlers::PriorityChangeAbility.add(:TEMPORALRUPTURE,
  proc { |ability, battler, move, pri|
    next move.function == "KERG08" ? pri - move.priority : pri
  }
)

class PokeBattle_Move_KERG09 < PokeBattle_Move   # Dragon Rage
  def pbCalcTypeModSingle(moveType, defType, user, target)
    ret = super
    return ret == 0 ? Effectiveness::NORMAL_EFFECTIVE_ONE : ret
  end
end

class PokeBattle_Move_KERG10 < PokeBattle_Move_0FB   # Dragon Rush
  def flinchingMove?; return true; end

  def pbAdditionalEffect(user, target)
    target.pbFlinch(user) if !target.damageState.substitute
  end
end

class PokeBattle_Move_KERG11 < PokeBattle_PledgeMove   # Fire, Grass, Water Pledge
  def pbOnStartUse(user, targets); end
  def pbDamagingMove?; return damagingMove?; end
  def pbBaseDamage(baseDmg, user, target); return baseDmg; end
  def pbEffectGeneral(user); end

  def kifer_pledges(user)
    sun = KIFER::BatchH.sunny?(@battle) || KIFER::BatchH.chloroplast?(user)
    rain = KIFER::MoveFxPIF.raining?(@battle)
    grass = @battle.field.terrain == :Grassy
    case @id
    when :WATERPLEDGE then return [(:Rainbow if sun), (:Swamp if grass)].compact
    when :FIREPLEDGE  then return [(:Rainbow if rain), (:SeaOfFire if grass)].compact
    end
    return [(:SeaOfFire if sun), (:Swamp if rain)].compact
  end

  def pbEffectAfterAllHits(user, target)
    return if target.damageState.unaffected
    kifer_pledges(user).each do |e|
      next if e != :Rainbow && !user.opposes?(target)   # PIF's messages name the foe's side
      @pledgeCombo = true
      @comboEffect = e
      super(user, target)
    end
  ensure
    @pledgeCombo = false
    @comboEffect = nil
  end
end

class PokeBattle_Move_KERG12 < PokeBattle_Move   # Fissure
  def hitsDiggingTargets?; return true; end
end

class PokeBattle_Move_KERG13 < PokeBattle_Move_0F7   # Fling
  STRONG = [:IRONBALL, :BIGNUGGET]

  def kifer_gem_type(user)
    return nil if !user.item || !user.item.is_gem?
    t = user.item_id.to_s.sub(/GEM\z/, "").to_sym
    return GameData::Type.exists?(t) ? t : nil
  end

  def pbCheckFlingSuccess(user)
    super
    @willFail = false if @willFail && user.itemActive? && kifer_gem_type(user) && !user.unlosableItem?(user.item)
  end

  def pbBaseType(user)
    return kifer_gem_type(user) || super
  end

  def pbBaseDamage(baseDmg, user, target)
    return STRONG.include?(user.item_id) ? 130 : baseDmg
  end
end

class PokeBattle_Move_KERG14 < PokeBattle_Move_KERD15   # Stomp
  def flinchingMove?; return true; end

  def pbAdditionalEffect(user, target)
    target.pbFlinch(user) if !target.damageState.substitute
  end
end

class PokeBattle_Move_KERG15 < PokeBattle_Move_0CF   # Twister
  def hitsFlyingTargets?; return true; end

  def pbBaseDamage(baseDmg, user, target)
    air = target.inTwoTurnAttack?("0C9", "0CC", "0CE") || target.effects[PBEffects::SkyDrop] >= 0
    return air ? baseDmg * 2 : baseDmg
  end
end

class PokeBattle_Move_KERG16 < PokeBattle_Move_0CF   # Whirlpool
  def hitsDivingTargets?; return true; end
  def pbAdditionalEffect(user, target); KIFER::MoveFxPIF.drench(user, target); end
end

# Muddy Water, Flying Press: the type is picked again for each target wherever
# PIF is about to read it. Left alone when something else changed the type.
module KIFER
  module BetterType
    def kifer_pick_type(user, target)
      types = KIFER::MoveFxPIF::TWO_TYPES[@id]
      return if !types || !types.include?(@calcType)
      @calcType = kifer_better_type(user, target)
    end

    def kifer_better_type(user, target)
      return KIFER::MoveFxPIF.better_type(KIFER::MoveFxPIF::TWO_TYPES[@id], user, target) do |t|
        PokeBattle_Move.instance_method(:pbCalcTypeMod).bind(self).call(t, user, target)
      end
    end

    def pbCalcTypeMod(moveType, user, target)
      types = KIFER::MoveFxPIF::TWO_TYPES[@id]
      return super if !types || !types.include?(moveType)
      kifer_pick_type(user, target)
      return super(kifer_better_type(user, target), user, target)
    end

    def pbCalcDamage(user, target, numTargets = 1)
      kifer_pick_type(user, target)
      super
    end

    def pbRecordDamageLost(user, target)
      kifer_pick_type(user, target)
      super
    end

    def pbEffectAgainstTarget(user, target)
      kifer_pick_type(user, target)
      super
    end
  end
end

class PokeBattle_Move_KERG17 < PokeBattle_Move_047   # Muddy Water
  include KIFER::BetterType
end

class PokeBattle_Move_KERG18 < PokeBattle_Move   # Flying Press
  include KIFER::BetterType

  def unusableInGravity?; return true; end
end

class PokeBattle_Move_KERG19 < PokeBattle_Move   # Nature Power
  def pbBaseType(user)
    return KIFER::MoveFxPIF.terrain_type(@battle, user) || super
  end

  def pbBaseDamage(baseDmg, user, target)
    return KIFER::MoveFxPIF.terrain_type(@battle, user) ? baseDmg * 2 : baseDmg
  end
end

class PokeBattle_Move_KERG20 < PokeBattle_Move   # Nightmare
  def pbFailsAgainstTarget?(user, target)
    return false if target.asleep?
    @battle.pbDisplay(_INTL("But it failed!"))
    return true
  end

  def pbAdditionalEffect(user, target)
    return if target.damageState.substitute || !target.asleep? || target.effects[PBEffects::Nightmare]
    target.effects[PBEffects::Nightmare] = true
    @battle.pbDisplay(_INTL("{1} began having a nightmare!", target.pbThis))
  end
end

class PokeBattle_Move_KERG21 < PokeBattle_Move_0EC   # Poison Tail
  def pbAdditionalEffect(user, target)
    return if target.damageState.substitute
    target.pbPoison(user) if target.pbCanPoison?(user, false, self)
  end
end

class PokeBattle_Move_KERG22 < PokeBattle_Move   # Punishment
  def pbBaseDamage(baseDmg, user, target)
    up = 0
    GameData::Stat.each_battle { |s| up += user.stages[s.id] if user.stages[s.id] > 0 }
    return [baseDmg + 20 * up, 200].min
  end

  def pbCalcAccuracyModifiers(user, target, modifiers)
    super
    modifiers[:evasion_stage] = [modifiers[:evasion_stage], 0].min
  end

  def pbGetDefenseStats(user, target)
    stat, stage = super
    return stat, [stage, 6].min
  end
end

class PokeBattle_Move_KERG23 < PokeBattle_Move   # Razor Wind
  def priority
    return @priority + 1 if @battle.sides.any? { |s| s.effects[PBEffects::Tailwind] > 0 }
    return @priority
  end
end

class PokeBattle_Move_KERG24 < PokeBattle_Move_04D   # Scary Face
  def pbFailsAgainstTarget?(user, target)
    return false if KIFER::Fear.can_fear?(target)
    return super
  end

  def pbEffectAgainstTarget(user, target)
    super if target.pbCanLowerStatStage?(:SPEED, user, self)
    KIFER::Fear.inflict(target, user)
  end
end

class PokeBattle_Move_KERG25 < PokeBattle_Move_KERD72   # Spiky Shield
  def kifer_guard; return :bleed; end   # contact (074)
end
KIFER::MoveFxAttacks::BLACKLIST_LIKE["KERG25"] = "0AA"

class PokeBattle_Move_KERG26 < PokeBattle_Move   # Spit Up
  def pbBaseType(user); return user.pbTypes[0] || super; end

  def pbDisplayUseMessage(user)
    super
    KIFER::MoveFxSupport.spend_stockpile(user, self) if user.instance_variable_get(:@kifer_mfs_stock)
  end
end

class PokeBattle_Move_KERG27 < PokeBattle_Move_09B   # Splash
  def unusableInGravity?; return true; end
  def pbAdditionalEffect(user, target); KIFER::MoveFxPIF.drench(user, target); end
end

class PokeBattle_Move_KERG28 < PokeBattle_Move; end   # Steamroller (pbSpeed below)

class PokeBattle_Move_KERG29 < PokeBattle_Move_KERB28   # Surf
  def hitsDivingTargets?; return true; end
end

class PokeBattle_Move_KERG30 < PokeBattle_Move_08B   # Water Spout
  def pbAdditionalEffect(user, target); KIFER::MoveFxPIF.drench(user, target); end
end

class PokeBattle_Move_KERG31 < PokeBattle_Move_064   # Worry Seed
  def pbEffectAgainstTarget(user, target)
    super
    KIFER::Fear.inflict(target, user)
  end
end

#-------------------------------------------------------------------------------
# Steamroller: Speed x1.5, only while the turn order is worked out
#-------------------------------------------------------------------------------
class PokeBattle_Battle
  attr_reader :kifer_pif_order

  alias kifer_pif_pbCalculatePriority pbCalculatePriority unless method_defined?(:kifer_pif_pbCalculatePriority)
  def pbCalculatePriority(*args)
    old = @kifer_pif_order
    @kifer_pif_order = true
    return kifer_pif_pbCalculatePriority(*args)
  ensure
    @kifer_pif_order = old
  end
end

class PokeBattle_Battler
  alias kifer_pif_pbSpeed pbSpeed unless method_defined?(:kifer_pif_pbSpeed)
  def pbSpeed(*args)
    ret = kifer_pif_pbSpeed(*args)
    return ret if !@battle.kifer_pif_order
    ch = @battle.choices[@index]
    return ret if !ch || ch[0] != :UseMove || !ch[2] || ch[2].function != "KERG28"
    return (ret * 1.5).floor
  end

  # Every target was hit before the first one reacts: back to this one's type
  alias kifer_pif_pbEffectsOnMakingHit pbEffectsOnMakingHit unless method_defined?(:kifer_pif_pbEffectsOnMakingHit)
  def pbEffectsOnMakingHit(move, user, target)
    move.kifer_pick_type(user, target) if move.is_a?(KIFER::BetterType)
    kifer_pif_pbEffectsOnMakingHit(move, user, target)
  end

  # KIF's Letdown challenge forces a Splash that does nothing, not ER's attack
  if method_defined?(:kif_challenge_forced_move)
    alias kifer_pif_kif_challenge_forced_move kif_challenge_forced_move unless method_defined?(:kifer_pif_kif_challenge_forced_move)
    def kif_challenge_forced_move(*args)
      ret = kifer_pif_kif_challenge_forced_move(*args)
      return ret if !ret || ret.function != "KERG27"
      ret = PokeBattle_Move_001.new(@battle, Pokemon::Move.new(:SPLASH))
      { :@function => "001", :@baseDamage => 0, :@type => :NORMAL, :@category => 2, :@accuracy => 0,
        :@addlEffect => 0, :@target => :User }.each { |iv, v| ret.instance_variable_set(iv, v) }
      return ret
    end
  end
end

#-------------------------------------------------------------------------------
# Battle AI (both versions). Reads only.
#-------------------------------------------------------------------------------
class PokeBattle_AI
  # A two-type move carries its better type against this target for the call
  def kifer_pif_better(move, user, target)
    types = move.is_a?(KIFER::BetterType) && user && target ? KIFER::MoveFxPIF::TWO_TYPES[move.id] : nil
    return yield if !types
    old = [move.type, @kif_memo]
    move.instance_variable_set(:@type, move.kifer_better_type(user, target))
    @kif_memo = nil if move.type != old[0]   # kept answers belong to the first type
    begin
      return yield
    ensure
      move.instance_variable_set(:@type, old[0])
      @kif_memo = old[1]
    end
  end

  alias kifer_pif_pbGetMoveScore pbGetMoveScore unless method_defined?(:kifer_pif_pbGetMoveScore)
  def pbGetMoveScore(move, user, target, skill = 100)
    return kifer_pif_better(move, user, target) { kifer_pif_pbGetMoveScore(move, user, target, skill) }
  end

  alias kifer_pif_pbCheckMoveImmunity pbCheckMoveImmunity unless method_defined?(:kifer_pif_pbCheckMoveImmunity)
  def pbCheckMoveImmunity(score, move, user, target, skill)
    return kifer_pif_better(move, user, target) { kifer_pif_pbCheckMoveImmunity(score, move, user, target, skill) }
  end

  alias kifer_pif_pbRoughDamage pbRoughDamage unless method_defined?(:kifer_pif_pbRoughDamage)
  def pbRoughDamage(move, user, target, *args)
    ret = kifer_pif_better(move, user, target) { kifer_pif_pbRoughDamage(move, user, target, *args) }
    return ret if !ret.is_a?(Numeric) || !KIFER::MoveFxPIF::AI_CRIT.include?(move.function)
    return (ret * 1.5).round
  end

  alias kifer_pif_pbMoveBaseDamage pbMoveBaseDamage unless method_defined?(:kifer_pif_pbMoveBaseDamage)
  def pbMoveBaseDamage(move, user, target, *rest)
    if move && KIFER::MoveFxPIF::AI_POWER.include?(move.function)
      return move.pbBaseDamage(move.baseDamage, user, target)
    end
    return kifer_pif_pbMoveBaseDamage(move, user, target, *rest)
  end

  # Dragon Rage's and Mud Bomb's matchup (as 068 does for :super_vs)
  alias kifer_pif_pbCalcTypeModSingle pbCalcTypeModSingle unless method_defined?(:kifer_pif_pbCalcTypeModSingle)
  def pbCalcTypeModSingle(moveType, defType, user, target)
    ret = kifer_pif_pbCalcTypeModSingle(moveType, defType, user, target)
    m = ret == 0 && defined?(KIFER::AIInnates) ? KIFER::AIInnates.current_move : nil
    return ret if !m
    return Effectiveness::NORMAL_EFFECTIVE_ONE if m.function == "KERG09" ||
                                                  (m.function == "11C" && moveType == :GROUND && defType == :FLYING)
    return ret
  end
end

# KIF's fight menu hint: a known ability has to take the type used on this foe
if defined?(KIF::MoveEffect) && KIF::MoveEffect.respond_to?(:known_immunity?)
  class << KIF::MoveEffect
    alias kifer_pif_known_immunity? known_immunity? unless method_defined?(:kifer_pif_known_immunity?)
    def known_immunity?(move, type, user, target, val)
      type = move.kifer_better_type(user, target) if (KIFER::MoveFxPIF::TWO_TYPES[move.id] || []).include?(type) &&
                                                     move.is_a?(KIFER::BetterType)
      return kifer_pif_known_immunity?(move, type, user, target, val)
    end
  end
end

KIFER::AIAs.add(KIFER::MoveFxPIF::AI_AS)   # AI scoring and Enrage wrap (069)

#-------------------------------------------------------------------------------
# Registering (ER values come from the data; here: the class and what it lacks)
#-------------------------------------------------------------------------------
# PIF's own class already does it
# ER's older data has power 1 for these, and its text doesn't say that these PIF status moves deal damage
{
  :CRUSHGRIP => 120, :DRAGONRAGE => 80, :FISSURE => 120, :FLAIL => 85, :FLING => 90, :FRUSTRATION => 75,
  :GUILLOTINE => 120, :HORNDRILL => 95, :POWERTRIP => 20, :PSYWAVE => 40, :PUNISHMENT => 80, :RETURN => 102,
  :REVERSAL => 80, :SHEERCOLD => 100, :SONICBOOM => 70, :SPITUP => 120, :TRUMPCARD => 85, :WRINGOUT => 80
}.each { |id, power| KIFER::MOVES[id][:power] = power }
[:FLASH, :NATUREPOWER, :POISONGAS, :SPLASH, :WHIRLWIND].each do |id|
  e = KIFER::MOVES[id]
  e[:desc] = "Deals damage. " + e[:desc] if !e[:desc].start_with?("Deals damage. ")
end

KIFER::Moves.coded(:CHATTER, :CURSE, :DIVE, :DOUBLEIRONBASH, :FREEZEDRY, :OMINOUSWIND, :TRICKORTREAT, :TWINEEDLE)
KIFER::Moves.coded(:ABSORB, :CLEARSMOG, :FORCEPALM, function_code: "050")
KIFER::Moves.coded(:AERIALACE, function_code: "0A0")
KIFER::Moves.coded(:BLIZZARD, :SHEERCOLD, function_code: "00D")   # both never miss in hail
KIFER::Moves.coded(:BOOMBURST, function_code: "0FC")
KIFER::Moves.coded(:SUBMISSION, function_code: "0FB")
KIFER::Moves.coded(:BUBBLEBEAM, :MUDSLAP, :PECK, function_code: "0C0", chance: 0)
KIFER::Moves.coded(:CROSSCHOP, function_code: "0BD")
KIFER::Moves.coded(:CRUSHGRIP, function_code: "165")
KIFER::Moves.coded(:DRAGONBREATH, function_code: "00A")
KIFER::Moves.coded(:FLAIL, :REVERSAL, :TRUMPCARD, function_code: "KERB20")
KIFER::Moves.coded(:FLASH, function_code: "042", flags: "bef")
KIFER::Moves.coded(:FRUSTRATION, function_code: "166")
KIFER::Moves.coded(:GUILLOTINE, :MEGAHORN, function_code: "KERB27")
KIFER::Moves.coded(:LANDSWRATH, function_code: "KERD15")
KIFER::Moves.coded(:LEAFTORNADO, function_code: "0CF")
KIFER::Moves.coded(:LICK, :THUNDERSHOCK, :VINEWHIP, function_code: "00F")
KIFER::Moves.coded(:MAGICALLEAF, function_code: "122")
KIFER::Moves.coded(:MIRRORSHOT, function_code: "046")
KIFER::Moves.coded(:MUDBOMB, function_code: "11C")
KIFER::Moves.coded(:NIGHTDAZE, :PRECIPICEBLADES, :RETURN, :ROLLINGKICK, :SONICBOOM, function_code: "000", chance: 0)
KIFER::Moves.coded(:POISONGAS, function_code: "005", chance: 30, flags: "bef")   # ER text: 30% (the ROM data says 20)
KIFER::Moves.coded(:POWERTRIP, function_code: "08E")
KIFER::Moves.coded(:PRESENT, function_code: "16F", power: 80, type: :QMARKS)
KIFER::Moves.coded(:PSYBEAM, function_code: "045")
KIFER::Moves.coded(:PSYWAVE, function_code: "013")
KIFER::Moves.coded(:RAGE, :UPROAR, function_code: "0D2")
KIFER::Moves.coded(:ROAROFTIME, function_code: "KERG08")
KIFER::Moves.coded(:WHIRLWIND, function_code: "0EC", flags: "bef")
KIFER::Moves.coded(:STRENGTH, function_code: "03C")
KIFER::Moves.coded(:TAKEDOWN, function_code: "044")
KIFER::Moves.coded(:WILDCHARGE, function_code: "007")

KIFER::Moves.coded(:CUT, :SLASH, :RAZORLEAF, function_code: "KERG01")
KIFER::Moves.coded(:FROSTBREATH, function_code: "KERG02")
KIFER::Moves.coded(:HORNDRILL, function_code: "KERG03")
KIFER::Moves.coded(:FALSESWIPE, function_code: "KERG04")
KIFER::Moves.coded(:CAPTIVATE, function_code: "KERG05", target: :NearOther, flags: "bef")
KIFER::Moves.coded(:CHIPAWAY, function_code: "KERG06")
KIFER::Moves.coded(:WRINGOUT, function_code: "KERG07")
KIFER::Moves.coded(:DRAGONRAGE, function_code: "KERG09")
KIFER::Moves.coded(:DRAGONRUSH, function_code: "KERG10")
KIFER::Moves.coded(:FIREPLEDGE, :GRASSPLEDGE, :WATERPLEDGE, function_code: "KERG11")
KIFER::Moves.coded(:FISSURE, function_code: "KERG12", target: :AllNearFoes)
KIFER::Moves.coded(:FLING, function_code: "KERG13")
KIFER::Moves.coded(:STOMP, function_code: "KERG14")
KIFER::Moves.coded(:TWISTER, function_code: "KERG15")
KIFER::Moves.coded(:WHIRLPOOL, function_code: "KERG16")
KIFER::Moves.coded(:MUDDYWATER, function_code: "KERG17")
KIFER::Moves.coded(:FLYINGPRESS, function_code: "KERG18")
KIFER::Moves.coded(:NATUREPOWER, function_code: "KERG19", flags: "bef")
KIFER::Moves.coded(:NIGHTMARE, function_code: "KERG20")
KIFER::Moves.coded(:POISONTAIL, function_code: "KERG21")
KIFER::Moves.coded(:PUNISHMENT, function_code: "KERG22")
KIFER::Moves.coded(:RAZORWIND, function_code: "KERG23")
KIFER::Moves.coded(:SCARYFACE, function_code: "KERG24")
KIFER::Moves.coded(:SPIKYSHIELD, function_code: "KERG25")
KIFER::Moves.coded(:SPITUP, function_code: "KERG26")
KIFER::Moves.coded(:SPLASH, function_code: "KERG27", target: :NearOther, flags: "bef")
KIFER::Moves.coded(:STEAMROLLER, function_code: "KERG28", chance: 0)
KIFER::Moves.coded(:SURF, function_code: "KERG29")
KIFER::Moves.coded(:WATERSPOUT, function_code: "KERG30", chance: 10)   # ER text: 10% (the ROM data says 0)
KIFER::Moves.coded(:WORRYSEED, function_code: "KERG31")
# the new classes get 031's bleeding hook and 033's per-target wraps too (as in 063)
KIFER::TerrainEnrage.wrap_all_moves if defined?(KIFER::TerrainEnrage) && KIFER::TerrainEnrage.respond_to?(:wrap_all_moves)
