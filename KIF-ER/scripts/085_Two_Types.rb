#===============================================================================
# KIF: Elite Redux – moves with more than one type (2026-12-21)
#   Two abilities that both change Normal moves (Intoxicate + Draconize...) give
#   the move both types; before, only the first one counted.
#     * Matchups multiply, as Flying Press: an immunity to either type stands.
#     * STAB adds up as for any move (025, add_stab): once for being one of the
#       types and once for each ability that gives it. Everything else that looks
#       at the type (items, weather, terrain, resist berries...) counts for each
#       type.
#     * Immunities, redirection and on-hit effects see both types.
#   Damage: PIF's whole multiplier step runs once per type and once with no real
#   type (???); type parts multiply, the rest cancels out. Same for the AI.
#===============================================================================
module KIFER
  module TwoTypes
    NEUTRAL = :QMARKS
    # PIF checks these on calcType outside any handler (Levitate; Powder, thaw,
    # Heavy Rain; Harsh Sun)
    # shortcut: a move with two of them only gets the first one's check, upgrade if it matters
    FIRST = [:GROUND, :FIRE, :WATER]
    ON_HIT = [:TargetAbilityOnHit, :UserAbilityOnHit, :UserAbilityEndOfMove, :TargetAbilityAfterMoveUse,
              :TargetItemOnHit, :TargetItemAfterMoveUse, :UserItemAfterMoveUse]

    class << self
      attr_accessor :reads, :rolls
    end
    self.reads = 0
    self.rolls = 0

    module_function

    # Every type the user's abilities give a move of this type
    def collect(user, move, type, ability)
      h = BattleHandlers::MoveBaseTypeModifierAbility
      ids = ([KIFER.ability_id(ability)] + user.active_innates).select { |id| id && h[id] }
      return nil if ids.length < 2
      types = [type]
      normal = (type == :NORMAL)   # a Normal move until something changed it
      ids.each do |id|
        change = proc { |t| KIFER.with_context(user, id) { h.trigger(id, user, move, t) } || t }
        extra = (normal && !types.include?(:NORMAL)) ? change.call(:NORMAL) : :NORMAL
        types = types.map { |t| change.call(t) }.uniq
        normal = true if types.include?(:NORMAL)
        next if extra == :NORMAL || types.include?(extra)
        types << extra
        KIFER.note_worked(user.battle, user, id) if KIFER.track_worked? && !KIFER.ai_thinking?
      end
      return types.length > 1 ? types.sort_by.with_index { |t, i| [FIRST.index(t) || FIRST.length, i] } : nil
    end

    def product(types)
      ret = types.inject(1.0) { |r, t| r * yield(t) / Effectiveness::NORMAL_EFFECTIVE }
      ret *= Effectiveness::NORMAL_EFFECTIVE
      return ret == ret.to_i ? ret.to_i : ret
    end

    # Per-type results a, b... and the one with no type: a * b / none
    def combine(values, none)
      return 0 if values.include?(0)
      return values[0] if none == 0
      return values.inject(none.to_f) { |r, v| r * v / none }
    end

    # Each run had its own STABs, which combine multiplied: what turns that into
    # one total. given: how many the abilities gave the run with no type (Mystic
    # Power) and each type's run
    def stab_fix(user, types, given, blocked = false)
      return 1.0 if KIFER::Specials2.relic_on?(user)
      each = blocked ? 1.5 : KIFER::BatchF.stab_mult(user)
      total = proc { |n| KIFER::BatchF.stab_total(n, each) }
      own = types.map { |t| KIFER::BatchF.own_stabs(user, t) }
      any, *given = given
      counted = combine(own.zip(given).map { |a, b| total.call(a + b) }, total.call(any))
      return total.call(own.max + any + given.sum { |n| n - any }) / counted
    end

    # A handler that reads the move's type runs for each type, until it did something
    def on_hit(args)
      move = args.find { |a| a.is_a?(PokeBattle_Move) }
      types = move && move.kifer_types
      return yield if !types
      old = move.calcType
      battle = move.instance_variable_get(:@battle)
      ret = nil
      begin
        types.each do |t|
          move.calcType = t
          before = [self.reads, self.rolls, battle.instance_variable_get(:@kifer_msgs)]
          r = yield
          ret ||= r
          break if self.reads == before[0] ||
                   [self.rolls, battle.instance_variable_get(:@kifer_msgs)] != before[1, 2]
        end
      ensure
        move.calcType = old
      end
      return ret
    end
  end
end

class << BattleHandlers
  alias_method :kifer_tt_type, :triggerMoveBaseTypeModifierAbility unless method_defined?(:kifer_tt_type)
  def triggerMoveBaseTypeModifierAbility(ability, user, move, type)
    ret = kifer_tt_type(ability, user, move, type)
    return ret if !user.is_a?(PokeBattle_Battler) || !move.is_a?(PokeBattle_Move)
    types = KIFER::TwoTypes.collect(user, move, type, ability)
    move.kifer_types = types
    return types ? types[0] : ret
  end

  KIFER::TwoTypes::ON_HIT.each do |name|
    # inside the innates' loop where there is one, so each ability is asked alone
    meth = [:"kifer_trigger#{name}", :"trigger#{name}"].find { |m| method_defined?(m) }
    orig = :"kifer_tt_#{name}"
    next if !meth || method_defined?(orig)
    alias_method orig, meth
    define_method(meth) { |*args| KIFER::TwoTypes.on_hit(args) { send(orig, *args) } }
  end

  alias_method :kifer_tt_immune, :kifer_triggerMoveImmunityTargetAbility unless method_defined?(:kifer_tt_immune)
  def kifer_triggerMoveImmunityTargetAbility(ability, user, target, move, type, battle)
    types = (move.is_a?(PokeBattle_Move) && move.kifer_types) || [type]
    return types.any? { |t| kifer_tt_immune(ability, user, target, move, t, battle) }
  end
end

class PokeBattle_Battle
  alias kifer_tt_pbRandom pbRandom unless method_defined?(:kifer_tt_pbRandom)
  # @kifer_tt_rolls: one damage step worked out several times uses the same rolls
  def pbRandom(x)
    KIFER::TwoTypes.rolls += 1
    list = @kifer_tt_rolls
    return kifer_tt_pbRandom(x) if !list
    i = @kifer_tt_at
    @kifer_tt_at += 1
    list[i] = [x, kifer_tt_pbRandom(x)] if !list[i] || list[i][0] != x
    return list[i][1]
  end

  def kifer_tt_same_rolls
    old = [@kifer_tt_rolls, @kifer_tt_at]
    @kifer_tt_rolls = []
    return yield(proc { @kifer_tt_at = 0 })
  ensure
    @kifer_tt_rolls, @kifer_tt_at = old
  end
end

class PokeBattle_Move
  attr_accessor :kifer_types   # two or more types, or nil

  alias kifer_tt_calcType calcType unless method_defined?(:kifer_tt_calcType)
  def calcType
    KIFER::TwoTypes.reads += 1
    return kifer_tt_calcType
  end

  alias kifer_tt_pbCalcType pbCalcType unless method_defined?(:kifer_tt_pbCalcType)
  def pbCalcType(user)
    @kifer_types = nil
    ret = kifer_tt_pbCalcType(user)
    # Electrify and anything else that sets the type afterwards wins
    @kifer_types = nil if @kifer_types && (ret != @kifer_types[0] || user.effects[PBEffects::Electrify])
    return ret
  end

  alias kifer_tt_pbCalcTypeMod pbCalcTypeMod unless method_defined?(:kifer_tt_pbCalcTypeMod)
  def pbCalcTypeMod(moveType, user, target)
    types = @kifer_types
    return kifer_tt_pbCalcTypeMod(moveType, user, target) if !types || !(types.include?(moveType) || moveType == KIFER::TwoTypes::NEUTRAL)
    return KIFER::TwoTypes.product(types) { |t| kifer_tt_pbCalcTypeMod(t, user, target) }
  end

  alias kifer_tt_pbCalcDamageMultipliers pbCalcDamageMultipliers unless method_defined?(:kifer_tt_pbCalcDamageMultipliers)
  def pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    types = @kifer_types
    if !types || @kifer_tt_step
      return kifer_tt_pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    end
    old = @calcType
    @kifer_tt_step = true
    begin
      # the first type goes last: what a step leaves behind is the shown type's
      runs = @battle.kifer_tt_same_rolls do |restart|
        [KIFER::TwoTypes::NEUTRAL, *types.reverse].map do |t|
          restart.call
          @calcType = t
          m = multipliers.dup
          kifer_tt_pbCalcDamageMultipliers(user, target, numTargets, t, baseDmg, m)
          next m
        end
      end
      given = runs.map { |m| m.instance_variable_get(:@kifer_stabs).to_i }.values_at(0, *(1..types.length).to_a.reverse)
      none = runs.shift
      none.each_key { |k| multipliers[k] = KIFER::TwoTypes.combine(runs.map { |m| m[k] }, none[k]) }
      multipliers[:final_damage_multiplier] *= KIFER::TwoTypes.stab_fix(user, types, given, KIFER::Specials2.blocks?(user, target))
    ensure
      @kifer_tt_step = nil
      @calcType = old
    end
  end
end

class PokeBattle_Battler
  alias kifer_tt_pbChangeTargets pbChangeTargets unless method_defined?(:kifer_tt_pbChangeTargets)
  def pbChangeTargets(move, user, targets)
    types = move.kifer_types
    return kifer_tt_pbChangeTargets(move, user, targets) if !types
    old = move.calcType
    before = targets.map { |b| b.index }
    begin
      types.each do |t|
        move.calcType = t
        targets = kifer_tt_pbChangeTargets(move, user, targets)
        break if targets.map { |b| b.index } != before
      end
    ensure
      move.calcType = old
    end
    return targets
  end
end

#===============================================================================
# The battle AI (both versions)
#===============================================================================
class PokeBattle_AI
  alias kifer_tt_pbRoughType pbRoughType unless method_defined?(:kifer_tt_pbRoughType)
  alias kifer_tt_pbCalcTypeMod pbCalcTypeMod unless method_defined?(:kifer_tt_pbCalcTypeMod)
  alias kifer_tt_pbRoughDamage pbRoughDamage unless method_defined?(:kifer_tt_pbRoughDamage)
  alias kifer_tt_pbCheckMoveImmunity pbCheckMoveImmunity unless method_defined?(:kifer_tt_pbCheckMoveImmunity)
  alias kifer_tt_pbGetMoveScore pbGetMoveScore unless method_defined?(:kifer_tt_pbGetMoveScore)

  # The move's types when it has several and this AI looks at abilities
  def kifer_tt_types(move, user, skill)
    return nil if !move.is_a?(PokeBattle_Move) || !user || (skill || 100) < PBTrainerAI.highSkill
    return kifer_tt_memo([:tt_types, move.object_id, user.object_id]) do
      move.pbCalcType(user)
      next move.kifer_types
    end
  end

  def kifer_tt_memo(key)
    memo = @kif_memo
    return yield if !memo
    memo[key] = yield if !memo.has_key?(key)
    return memo[key]
  end

  # @kifer_tt: [move, user, types, the one type asked about (nil: all)]
  def kifer_tt_with(move, user, types, type = nil)
    old = [@kifer_tt, @kif_memo]
    @kifer_tt = [move, user, types, type]
    @kif_memo = nil if type   # answers for one type must not be kept for the move
    return yield
  ensure
    @kifer_tt = old[0]
    @kif_memo = old[1] if type
  end

  # A one-type move rated while a two-type one is being scored
  def kifer_tt_plain
    old = @kifer_tt
    @kifer_tt = nil
    return yield
  ensure
    @kifer_tt = old
  end

  def pbRoughType(move, user, skill)
    c = @kifer_tt
    return c[3] if c && c[3] && c[0].equal?(move) && c[1].equal?(user)
    return kifer_tt_pbRoughType(move, user, skill)
  end

  def pbCalcTypeMod(moveType, user, target)
    c = @kifer_tt
    if c && c[1].equal?(user) && (c[2].include?(moveType) || moveType == KIFER::TwoTypes::NEUTRAL)
      return KIFER::TwoTypes.product(c[2]) { |t| kifer_tt_pbCalcTypeMod(t, user, target) }
    end
    return kifer_tt_pbCalcTypeMod(moveType, user, target)
  end

  def pbRoughDamage(move, user, target, skill, *args)
    types = kifer_tt_types(move, user, skill)
    return kifer_tt_plain { kifer_tt_pbRoughDamage(move, user, target, skill, *args) } if !types
    return kifer_tt_memo([:tt_dmg, move.object_id, user.object_id, target.object_id, skill, args, KIFER::AI.sim_for(@battle)]) do
      runs = @battle.kifer_tt_same_rolls do |restart|
        [KIFER::TwoTypes::NEUTRAL, *types].map do |t|
          restart.call
          kifer_tt_with(move, user, types, t) { kifer_tt_pbRoughDamage(move, user, target, skill, *args) }
        end
      end
      none = runs.shift
      next runs[0] if move.is_a?(PokeBattle_FixedDamageMove)
      given = [KIFER::TwoTypes::NEUTRAL, *types].map { |t| KIFER::BatchF.ability_stabs(move, user, target, t) }
      next (KIFER::TwoTypes.combine(runs, none) * KIFER::TwoTypes.stab_fix(user, types, given)).floor
    end
  end

  def pbCheckMoveImmunity(score, move, user, target, skill)
    types = kifer_tt_types(move, user, skill)
    return kifer_tt_plain { kifer_tt_pbCheckMoveImmunity(score, move, user, target, skill) } if !types
    return kifer_tt_memo([:tt_imm, score <= 0, move.object_id, user.object_id, target.object_id, skill, KIFER::AI.sim_for(@battle)]) do
      types.any? do |t|
        kifer_tt_with(move, user, types, t) { kifer_tt_pbCheckMoveImmunity(score, move, user, target, skill) }
      end
    end
  end

  def pbGetMoveScore(move, user, target, skill = 100)
    types = kifer_tt_types(move, user, skill)
    return kifer_tt_plain { kifer_tt_pbGetMoveScore(move, user, target, skill) } if !types
    return kifer_tt_with(move, user, types) { kifer_tt_pbGetMoveScore(move, user, target, skill) }
  end
end

# KIF's fight menu hint ("No effect" when a known ability takes the move): either type
if defined?(KIF::MoveEffect) && KIF::MoveEffect.respond_to?(:known_immunity?)
  class << KIF::MoveEffect
    alias kifer_tt_known_immunity? known_immunity? unless method_defined?(:kifer_tt_known_immunity?)
    def known_immunity?(move, type, user, target, val)
      types = (move.respond_to?(:kifer_types) && move.kifer_types) || [type]
      return types.any? { |t| kifer_tt_known_immunity?(move, t, user, target, val) }
    end
  end
end
