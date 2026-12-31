#===============================================================================
# KIF: Elite Redux - Elite Redux 2.65 abilities (batch O)
#   Mechanics follow the Elite Redux code; where the 2.65 text differs, the text.
#
#   Room Breaker     - Trick, Wonder, Magic and Inverse Room do nothing while it
#                      is on the field (their turns still run out)
#   Magic Blanket    - end of each turn: uses Inverse Room (used while it is on,
#                      the move turns it off, as in ER)
#   Rabbit Hat       - hit and left at 1/3 HP or less: Teleport (switches out;
#                      ends a wild battle), with Emergency Exit's checks
#   Hocus / Pocus    - takes half damage while an ally has Hocus or Pocus
#   Electric Current - Static + Grip Pincer
#   Crashout         - when hit: a 50 power Explosion once the attack is over,
#                      once a turn; it doesn't faint from it (as Aftermath)
#   Fae Domain       - Misty Surge + Aroma Veil
#   Metachrosis      - before a hit, becomes the type that takes the least from
#                      it, if that beats its own types
#   Big Apple        - Multi-Headed + Self Sufficient
#   Downpour         - on entry: rain that also takes 1/16 HP a turn from
#                      Pokemon that aren't Water; 8 turns, 12 with Damp Rock
#   Da Vinci         - adds the Flying type (077) + Wind Rider
#   Snail Shell      - Gooey + Shell Armor
#   Misty Shield     - in Misty Terrain: x0.75 damage, blocks priority moves
#   Snuggie          - Cute Charm + Fur Coat
#   Projectail       - slicing moves are Mega Launcher moves, x1.3, no contact
#   Cursed Doll      - Bad Omen (minimum rolls, critical hits x0.25) + Fearless
#
#   Battle AI: rooms with Room Breaker, damage, types (Metachrosis), priority
#   blocks and Downpour's damage. Not scored: Rabbit Hat leaving, Crashout's
#   blast, Magic Blanket's coming Inverse Room.
#===============================================================================
KIFER.er_code(:ROOMBREAKER, :MAGICBLANKET, :RABBITHAT, :HOCUS, :POCUS,
              :ELECTRICCURRENT, :CRASHOUT, :FAEDOMAIN, :METACHROSIS, :BIGAPPLE,
              :DOWNPOUR, :DAVINCI, :SNAILSHELL, :MISTYSHIELD, :SNUGGIE,
              :PROJECTAIL, :CURSEDDOLL)

module KIFER
  module BatchO
    PARTS = {
      :ELECTRICCURRENT => [:STATIC, :GRIPPINCER],
      :FAEDOMAIN       => [:MISTYSURGE, :AROMAVEIL],
      :BIGAPPLE        => [:MULTIHEADED, :SELFSUFFICIENT],
      :DAVINCI         => [:WINDRIDER],
      :SNAILSHELL      => [:GOOEY, :SHELLARMOR],
      :SNUGGIE         => [:CUTECHARM, :FURCOAT],
      :CURSEDDOLL      => [:BADOMEN, :FEARLESS]
    }.freeze
    ROOMS = [PBEffects::TrickRoom, PBEffects::WonderRoom, PBEffects::MagicRoom].freeze
    ROOM_FUNCTIONS = ["11F", "124", "0F9", "KERE01"].freeze   # KERE01: Inverse Room (075)

    def self.has?(battler, id)
      return KIFER::BatchH.has?(battler, id)
    end

    # Handlers of an "A + B" ability: its parts' ones (two parts never share a
    # hash that passes a value on)
    def self.compose(whole, parts)
      KIFER::TRIGGERS.each_key do |name|
        next if !BattleHandlers.const_defined?(name)
        hash = BattleHandlers.const_get(name)
        have = parts.select { |pt| hash[pt] }
        next if have.empty?
        hash.add(whole, proc { |_ability, *args|
          ret = nil
          have.each do |pt|
            # Cute Charm's own code asks for its name (no gender rule)
            r = KIFER::ERVersions.forced { hash[pt].call(pt == :CUTECHARM ? pt : whole, *args) }
            ret = r if !ret
          end
          next ret
        })
      end
    end

    # The ability to name for a part: the "A + B" one if that's what it has
    def self.shown_id(battler, part)
      id  = KIFER.ability_id(part)
      ids = [battler.ability_id] + battler.active_innates
      return id if ids.include?(id)
      return ids.find { |i| PARTS[i] && PARTS[i].include?(id) } || id
    end

    # true the first time this turn for this Pokemon
    def self.first_this_turn?(battler, key)
      mark = [battler.battle.turnCount, battler.pokemon]
      old = battler.instance_variable_get(key)
      return false if old && old[0] == mark[0] && old[1].equal?(mark[1])
      battler.instance_variable_set(key, mark)
      return true
    end

    #---------------------------------------------------------------------------
    # Room Breaker
    #---------------------------------------------------------------------------
    def self.rooms_broken?(battle)
      return false if !battle || !KIFER.on_field?(battle, :ROOMBREAKER)
      return battle.battlers.any? { |b| b && has?(b, :ROOMBREAKER) }
    end

    # Runs the block as if no room was up
    def self.rooms_off(battle)
      e = battle.field.effects
      return yield if ROOMS.none? { |r| e[r] > 0 } || !rooms_broken?(battle)
      saved = ROOMS.map { |r| e[r] }
      ROOMS.each { |r| e[r] = 0 }
      begin
        return yield
      ensure
        ROOMS.each_with_index { |r, i| e[r] = saved[i] }
      end
    end

    #---------------------------------------------------------------------------
    # Rabbit Hat: the targets of the attack that just ended, while the game
    # checks Emergency Exit
    #---------------------------------------------------------------------------
    def self.with_hit_targets(battle, targets)
      old = battle.instance_variable_get(:@kifer_o_hit)
      battle.instance_variable_set(:@kifer_o_hit, targets.map { |b| b.pokemon })
      begin
        return yield
      ensure
        battle.instance_variable_set(:@kifer_o_hit, old)
      end
    end

    def self.rabbit_hat(battler, old_hp)
      battle = battler.battle
      return false if battler.fainted? || battler.hp >= old_hp || battler.hp > battler.totalhp / 3
      hit = battle.instance_variable_get(:@kifer_o_hit)
      return false if !hit || hit.none? { |pk| pk.equal?(battler.pokemon) }
      return false if [:SLEEP, :FROZEN].include?(battler.status) || !has?(battler, :RABBITHAT)
      return KIFER.with_context(battler, :RABBITHAT) do
        BattleHandlers::AbilityOnHPDroppedBelowHalf[:EMERGENCYEXIT].call(:RABBITHAT, battler, battle)
      end
    end

    #---------------------------------------------------------------------------
    # Crashout
    #---------------------------------------------------------------------------
    def self.crash_list(battle)
      return battle.instance_variable_get(:@kifer_o_crash) ||
             battle.instance_variable_set(:@kifer_o_crash, [])
    end

    def self.crash_run(battle)
      list = crash_list(battle)
      return if list.empty?
      todo = list.dup
      list.clear
      todo.each do |b, pkmn, turn|
        break if battle.decision > 0
        next if turn != battle.turnCount || b.fainted? || !b.pokemon.equal?(pkmn)
        next if [:SLEEP, :FROZEN].include?(b.status)
        next if battle.battlers.none? { |o| o && !o.equal?(b) && !o.fainted? && o.near?(b) }
        old = KIFER::Specials2.outburst
        KIFER::Specials2.outburst = :explosion   # 035's: its user doesn't faint
        begin
          KIFER::BatchF.use_extra_move(b, :EXPLOSION, -1, 50, :CRASHOUT)
        ensure
          KIFER::Specials2.outburst = old
        end
      end
    end

    #---------------------------------------------------------------------------
    # Metachrosis: [type, matchup] that takes less from the move type than the
    # target does now, or nil. calc: the move, or the battle AI
    #---------------------------------------------------------------------------
    def self.better_type(calc, type, user, target, current)
      return nil if !type || current <= 0 || GameData::Type.get(type).pseudo_type || !target.canChangeType?
      best = nil
      GameData::Type.each do |t|
        next if t.pseudo_type || KIF::Types::SPLIT.key?(t.id)
        one = single_mod(calc, type, t.id, user, target)
        m = one * Effectiveness::NORMAL_EFFECTIVE / Effectiveness::NORMAL_EFFECTIVE_ONE
        next if m >= (best ? best[1] : current)
        best = [t.id, m]
        break if m == 0
      end
      return best
    end

    # A Flying type is off the ground, which the Ground matchup asks the target
    def self.single_mod(calc, type, def_type, user, target)
      return calc.pbCalcTypeModSingle(type, def_type, user, target) if type != :GROUND || def_type != :FLYING
      old = target.effects[PBEffects::Type3]
      target.effects[PBEffects::Type3] = :FLYING
      begin
        return calc.pbCalcTypeModSingle(type, def_type, user, target)
      ensure
        target.effects[PBEffects::Type3] = old
      end
    end

    # Once the move is sure to reach the target; false when the new type is immune
    def self.metachrosis(move, user, target)
      return true if !move.damagingMove? || user.index == target.index || target.fainted?
      battle = target.battle
      return true if battle.moldBreaker || !has?(target, :METACHROSIS)
      return true if user.effects[PBEffects::TwoTurnAttack]             # the charging turn
      return true if move.function == "111" && !battle.futureSight      # only foreseen
      type, _mod = better_type(move, move.calcType, user, target, target.damageState.typeMod)
      return true if !type
      name = KIFER.ability_name(:METACHROSIS)
      battle.pbShowAbilitySplash(target, false, true, name)
      target.pbChangeTypes(type)
      battle.pbDisplay(_INTL("{1}'s {2} made it the {3} type!", target.pbThis, name, GameData::Type.get(type).name))
      battle.pbHideAbilitySplash(target)
      target.damageState.typeMod = move.pbCalcTypeMod(move.calcType, user, target)
      return true if !Effectiveness.ineffective?(target.damageState.typeMod)
      battle.pbDisplay(_INTL("It doesn't affect {1}...", target.pbThis(true)))
      return false
    end

    #---------------------------------------------------------------------------
    # Downpour: PIF's rain with a mark on the field, so all that checks rain
    # works in it. Any change of the weather takes the mark off.
    #---------------------------------------------------------------------------
    def self.downpour?(battle)
      return battle.field.kifer_o_downpour && battle.pbWeather == :Rain ? true : false
    end

    def self.start_downpour(battler, battle, ability)
      field = battle.field
      return if KIFER::ERVersions::PRIMAL.include?(field.weather) || field.kifer_o_downpour
      battle.pbShowAbilitySplash(battler, false, true, KIFER.ability_name(ability))
      battle.pbStartWeather(battler, :Rain, true) if field.weather != :Rain
      battle.pbHideAbilitySplash(battler)
      return if field.weather != :Rain   # Clear Skies
      field.kifer_o_downpour = true
      field.weatherDuration = battler.hasActiveItem?(:DAMPROCK) ? 12 : 8
      battle.pbDisplay(_INTL("The rain became a downpour!"))
    end

    def self.takes_downpour?(b)
      return false if b.fainted? || !b.takesIndirectDamage? || b.pbHasType?(:WATER)
      return false if b.inTwoTurnAttack?("0CA", "0CB")   # Dig, Dive
      return false if b.hasActiveItem?(:SAFETYGOGGLES)
      return !has?(b, [:OVERCOAT, :GUARDIANCOAT])
    end

    def self.downpour_damage(battle, priority)
      return if !downpour?(battle)
      priority.each do |b|
        next if !takes_downpour?(b)
        battle.pbDisplay(_INTL("{1} is buffeted by the downpour!", b.pbThis))
        battle.scene.pbDamageAnimation(b)
        b.pbReduceHP(b.totalhp / 16, false)
        b.pbItemHPHealCheck
        b.pbFaint if b.fainted?
      end
    end

    #---------------------------------------------------------------------------
    # Projectail / Cursed Doll
    #---------------------------------------------------------------------------
    def self.projectail?(user, move)
      return KIFER::SLICING_MOVES.include?(move.id) && has?(user, :PROJECTAIL)
    end

    def self.bad_omen?(user, target)
      return false if !user || !target || !user.opposes?(target) || target.battle.moldBreaker
      return has?(target, :BADOMEN)
    end
  end
end

#-------------------------------------------------------------------------------
# "A + B" abilities: the parts' handlers, and the parts count in
# hasActiveAbility? (003)
#-------------------------------------------------------------------------------
KIFER::BatchO::PARTS.each do |whole, parts|
  KIFER::BatchO.compose(whole, parts)
  parts.each { |pt| KIFER.counts_as(pt, whole) }
end
KIFER.counts_as(:DRIZZLE, :DOWNPOUR)   # the AI's rain setters
KIFER::Specials2::KEEP_MULTIHIT << :BIGAPPLE if !KIFER::Specials2::KEEP_MULTIHIT.include?(:BIGAPPLE)

# Da Vinci gained in battle (Skill Swap...): the type comes with it
kifer_o_davinci = BattleHandlers::AbilityOnSwitchIn[:DAVINCI]
BattleHandlers::AbilityOnSwitchIn.add(:DAVINCI,
  proc { |ability, battler, battle|
    KIFER::BatchH.add_type(ability, battler, battle, :FLYING)
    kifer_o_davinci.call(ability, battler, battle)
  }
)

class << KIFER::BatchG
  # Air Blower's Tailwind for a Da Vinci that came first
  alias kifer_o_wind_rider_before? wind_rider_before? unless method_defined?(:kifer_o_wind_rider_before?)
  def wind_rider_before?(battler, ability)
    return true if kifer_o_wind_rider_before?(battler, ability)
    order = [battler.ability_id] + battler.active_innates
    dv = order.index(:DAVINCI)
    me = order.index(KIFER.ability_id(ability))
    return battler.hasActiveAbility?(:DAVINCI) && dv && me && dv < me
  end
end

#-------------------------------------------------------------------------------
# Hocus / Pocus (Mold Breaker doesn't get past them, as in ER)
#-------------------------------------------------------------------------------
[:HOCUS, :POCUS].each do |id|
  BattleHandlers::DamageCalcTargetAbilityNonIgnorable.add(id,
    proc { |ability, user, target, move, mults, baseDmg, type|
      magic = false
      target.eachAlly { |b| magic = true if KIFER::BatchO.has?(b, [:HOCUS, :POCUS]) }
      mults[:final_damage_multiplier] *= 0.5 if magic
    }
  )
end

#-------------------------------------------------------------------------------
# Misty Shield (as Sand Guard, 022)
#-------------------------------------------------------------------------------
BattleHandlers::DamageCalcTargetAbility.add(:MISTYSHIELD,
  proc { |ability, user, target, move, mults, baseDmg, type|
    mults[:final_damage_multiplier] *= 0.75 if user.battle.field.terrain == :Misty
  }
)

BattleHandlers::MoveBlockingAbility.add(:MISTYSHIELD,
  proc { |ability, bearer, user, targets, move, battle|
    next false if battle.field.terrain != :Misty || battle.moldBreaker
    next false if !battle.choices[user.index][4] || battle.choices[user.index][4] <= 0
    next false if !bearer.opposes?(user)
    next false if !targets.any? { |b| b.opposes?(user) }
    next bearer.hasActiveAbility?(:MISTYSHIELD)   # names it on the game's splash
  }
)

#-------------------------------------------------------------------------------
# Projectail
#-------------------------------------------------------------------------------
BattleHandlers::DamageCalcUserAbility.add(:PROJECTAIL,
  proc { |ability, user, target, move, mults, baseDmg, type|
    mults[:base_damage_multiplier] *= 1.3 if KIFER::SLICING_MOVES.include?(move.id)
  }
)

# Artillery and Pyro Shells look a move up by id
kifer_o_artillery = BattleHandlers::AccuracyCalcUserAbility[:ARTILLERY]
BattleHandlers::AccuracyCalcUserAbility.add(:ARTILLERY,
  proc { |ability, mods, user, target, move, type|
    kifer_o_artillery.call(ability, mods, user, target, move, type)
    mods[:base_accuracy] = 0 if KIFER::BatchO.projectail?(user, move)
  }
)

kifer_o_pyro = BattleHandlers::UserAbilityEndOfMove[:PYROSHELLS]
BattleHandlers::UserAbilityEndOfMove.add(:PYROSHELLS,
  proc { |ability, user, targets, move, battle|
    kifer_o_pyro.call(ability, user, targets, move, battle)
    next if !KIFER::BatchO.projectail?(user, move)
    next if KIFER::Specials2.in_extra?(user) || user.fainted? || user.lastMoveFailed
    next if targets.none? { |b| !b.equal?(user) && !b.fainted? && !b.damageState.unaffected }
    next if KIFER::Specials2.extra_used?(user)
    user.instance_variable_set(:@kifer_sp2_follow, [ability, move.physicalMove? ? :explosion : :outburst])
  }
)

#-------------------------------------------------------------------------------
# Cursed Doll - critical hits x0.25 (the minimum roll is below)
#-------------------------------------------------------------------------------
BattleHandlers::DamageCalcTargetAbility.add(:CURSEDDOLL,
  proc { |ability, user, target, move, mults, baseDmg, type|
    mults[:final_damage_multiplier] *= 0.25 if target.damageState.critical
  }
)

class PokeBattle_Move
  alias kifer_o_pbCalcDamageMultipliers pbCalcDamageMultipliers unless method_defined?(:kifer_o_pbCalcDamageMultipliers)
  def pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    omen = KIFER::BatchO.bad_omen?(user, target)
    old = @battle.kifer_b_min_roll
    @battle.kifer_b_min_roll = true if omen
    begin
      kifer_o_pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    ensure
      @battle.kifer_b_min_roll = old if omen
    end
  end

  # Projectail: this use of the move is a Mega Launcher one without contact
  # (the mark is for the checks that don't know the user)
  alias kifer_o_pbCalcType pbCalcType unless method_defined?(:kifer_o_pbCalcType)
  def pbCalcType(user)
    ret = kifer_o_pbCalcType(user)
    @kifer_o_projectail = KIFER::BatchO.projectail?(user, self)
    return ret
  end

  alias kifer_o_pulseMove? pulseMove? unless method_defined?(:kifer_o_pulseMove?)
  def pulseMove?
    return @kifer_o_projectail || kifer_o_pulseMove?
  end

  alias kifer_o_contactMove? contactMove? unless method_defined?(:kifer_o_contactMove?)
  def contactMove?
    return false if @kifer_o_projectail
    return kifer_o_contactMove?
  end

  alias kifer_o_pbContactMove? pbContactMove? unless method_defined?(:kifer_o_pbContactMove?)
  def pbContactMove?(user)
    return false if KIFER::BatchO.projectail?(user, self)
    return kifer_o_pbContactMove?(user)
  end

  alias kifer_o_pbTarget pbTarget unless method_defined?(:kifer_o_pbTarget)
  def pbTarget(user)
    t = kifer_o_pbTarget(user)
    return t if !t || !user.is_a?(PokeBattle_Battler) || !KIFER::BatchO.projectail?(user, self)
    to = KIFER::BatchG::ARTILLERY_TARGETS[t.id]
    return (to && KIFER::BatchO.has?(user, :ARTILLERY)) ? GameData::Target.get(to) : t
  end
end

#-------------------------------------------------------------------------------
# Magic Blanket
#-------------------------------------------------------------------------------
BattleHandlers::EOREffectAbility.add(:MAGICBLANKET,
  proc { |ability, battler, battle|
    next if battler.fainted? || [:SLEEP, :FROZEN].include?(battler.status)
    next if !KIFER.feature_on?(:inverse_room) || battle.pbAllFainted?(battler.idxOpposingSide)
    next if !KIFER::BatchO.first_this_turn?(battler, :@kifer_o_blanket)
    was = KIFER::BatchO.inverse_up?(battle)
    KIFER::BatchF.use_extra_move(battler, :INVERSEROOM, -1, nil, ability)
    # this round's countdown still runs (as Inversion, 034)
    if !was && KIFER::BatchO.inverse_up?(battle)
      battle.instance_variable_set(:@kifer_sp1_inverse, battle.instance_variable_get(:@kifer_sp1_inverse) + 1)
    end
  }
)

#-------------------------------------------------------------------------------
# Crashout / Downpour
#-------------------------------------------------------------------------------
BattleHandlers::TargetAbilityOnHit.add(:CRASHOUT,
  proc { |ability, user, target, move, battle|
    next if target.fainted? || user.index == target.index || !move.damagingMove?
    next if !KIFER::BatchO.first_this_turn?(target, :@kifer_o_crashed)
    KIFER::BatchO.crash_list(battle) << [target, target.pokemon, battle.turnCount]
  }
)

# with batch I's moves used once the attack is over
class << KIFER::BatchI
  alias kifer_o_run_queue run_queue unless method_defined?(:kifer_o_run_queue)
  def run_queue(battle)
    kifer_o_run_queue(battle)
    KIFER::BatchO.crash_run(battle)
  end
end

BattleHandlers::AbilityOnSwitchIn.add(:DOWNPOUR,
  proc { |ability, battler, battle|
    KIFER::BatchO.start_downpour(battler, battle, ability)
  }
)

class PokeBattle_ActiveField
  attr_accessor :kifer_o_downpour

  alias kifer_o_set_weather weather= unless method_defined?(:kifer_o_set_weather)
  def weather=(value)
    @kifer_o_downpour = nil
    kifer_o_set_weather(value)
  end
end

class PokeBattle_Battle
  alias kifer_o_pbEORWeather pbEORWeather unless method_defined?(:kifer_o_pbEORWeather)
  def pbEORWeather(priority)
    kifer_o_pbEORWeather(priority)
    KIFER::BatchO.downpour_damage(self, priority)
  end

  # Room Breaker
  alias kifer_o_pbCalculatePriority pbCalculatePriority unless method_defined?(:kifer_o_pbCalculatePriority)
  def pbCalculatePriority(*args)
    return KIFER::BatchO.rooms_off(self) { kifer_o_pbCalculatePriority(*args) }
  end
end

class PokeBattle_Battler
  [:defense, :spdef, :itemActive?].each do |m|
    orig = :"kifer_o_#{m}"
    next if method_defined?(orig)
    alias_method orig, m
    define_method(m) { |*args| KIFER::BatchO.rooms_off(@battle) { send(orig, *args) } }
  end

  # Rabbit Hat
  alias kifer_o_pbEffectsAfterMove2 pbEffectsAfterMove2 unless method_defined?(:kifer_o_pbEffectsAfterMove2)
  def pbEffectsAfterMove2(user, targets, move, numHits, switchedBattlers)
    KIFER::BatchO.with_hit_targets(@battle, targets) do
      kifer_o_pbEffectsAfterMove2(user, targets, move, numHits, switchedBattlers)
    end
  end

  alias kifer_o_pbAbilitiesOnDamageTaken pbAbilitiesOnDamageTaken unless method_defined?(:kifer_o_pbAbilitiesOnDamageTaken)
  def pbAbilitiesOnDamageTaken(oldHP, newHP = -1)
    return true if kifer_o_pbAbilitiesOnDamageTaken(oldHP, newHP)
    return KIFER::BatchO.rabbit_hat(self, oldHP)
  end

  # Metachrosis
  alias kifer_o_pbSuccessCheckAgainstTarget pbSuccessCheckAgainstTarget unless method_defined?(:kifer_o_pbSuccessCheckAgainstTarget)
  def pbSuccessCheckAgainstTarget(move, user, target)
    return false if !kifer_o_pbSuccessCheckAgainstTarget(move, user, target)
    return KIFER::BatchO.metachrosis(move, user, target)
  end
end

module KIFER
  module BatchO
    # Inverse Room's own turns, whatever Room Breaker does to it
    def self.inverse_up?(battle)
      return KIFER::Specials1.kifer_o_inverse_room?(battle)
    end
  end
end

class << KIFER::Specials1
  alias kifer_o_inverse_room? inverse_room? unless method_defined?(:kifer_o_inverse_room?)
  def inverse_room?(battle)
    return kifer_o_inverse_room?(battle) && !KIFER::BatchO.rooms_broken?(battle)
  end
end

# The Inverse Room move itself still turns the room on and off
class PokeBattle_Move_KERE01
  alias kifer_o_pbEffectGeneral pbEffectGeneral unless method_defined?(:kifer_o_pbEffectGeneral)
  def pbEffectGeneral(user)
    return kifer_o_pbEffectGeneral(user) if !KIFER::BatchO.inverse_up?(@battle) || !KIFER::BatchO.rooms_broken?(@battle)
    @battle.instance_variable_set(:@kifer_sp1_inverse, 0)
    @battle.pbDisplay(_INTL("Type matchups returned to normal!"))
  end
end

# Battle Info's Speed order
if defined?(KIF::BattleInfo) && KIF::BattleInfo.respond_to?(:speed_order)
  class << KIF::BattleInfo
    alias kifer_o_speed_order speed_order unless method_defined?(:kifer_o_speed_order)
    def speed_order(battle)
      return KIFER::BatchO.rooms_off(battle) { kifer_o_speed_order(battle) }
    end
  end
end

#-------------------------------------------------------------------------------
# The battle AIs
#-------------------------------------------------------------------------------
class << KIFER::AI
  # A switch-in's Inverse Room (040) does nothing either
  alias kifer_o_inverse? inverse? unless method_defined?(:kifer_o_inverse?)
  def inverse?(battle)
    return kifer_o_inverse?(battle) && !KIFER::BatchO.rooms_broken?(battle)
  end

  alias kifer_o_adjust_score adjust_score unless method_defined?(:kifer_o_adjust_score)
  def adjust_score(ai, score, move, user, target)
    ret = kifer_o_adjust_score(ai, score, move, user, target)
    return ret if !ret.is_a?(Numeric) || ret <= 0 || !KIFER::BatchO::ROOM_FUNCTIONS.include?(move.function)
    return KIFER::BatchO.rooms_broken?(user.battle) ? 0 : ret
  end

  alias kifer_o_extra_chip extra_chip unless method_defined?(:kifer_o_extra_chip)
  def extra_chip(user, rest)
    ret = kifer_o_extra_chip(user, rest)
    ret += 0.0625 if KIFER::BatchO.downpour?(user.battle) && KIFER::BatchO.takes_downpour?(user)
    return ret
  end
end

class << KIFER::AIInnates
  alias kifer_o_er_immune? er_immune? unless method_defined?(:kifer_o_er_immune?)
  def er_immune?(ai, move, user, target)
    return true if kifer_o_er_immune?(ai, move, user, target)
    return false if !move || !user || !target || !user.opposes?(target)
    return false if user.battle.field.terrain != :Misty || priority(ai, user, move) <= 0
    t = move.pbTarget(user)
    return false if t && t.num_targets == 0
    mb = mold_breaker?(ai, user, target, move)
    user.battle.eachSameSideBattler(target.index) { |b| return true if has?(b, :MISTYSHIELD, mb) }
    return false
  end
end

class PokeBattle_AI
  [:pbDefaultChooseEnemyCommand, :pbDefaultChooseNewEnemy, :pbChooseMoves, :pbGetMoveScore,
   :pbEnemyShouldWithdraw?, :pbChooseBestNewEnemy].each do |m|
    orig = :"kifer_o_#{m}"
    next if !method_defined?(m) || method_defined?(orig)
    alias_method orig, m
    define_method(m) { |*args| KIFER::BatchO.rooms_off(@battle) { send(orig, *args) } }
  end

  # Metachrosis: the matchup it would have, without changing it
  alias kifer_o_pbCalcTypeMod pbCalcTypeMod unless method_defined?(:kifer_o_pbCalcTypeMod)
  def pbCalcTypeMod(moveType, user, target)
    ret = kifer_o_pbCalcTypeMod(moveType, user, target)
    return ret if !user || !target || user.index == target.index || user.hasMoldBreaker?
    return ret if !KIFER::BatchO.has?(target, :METACHROSIS)
    m = KIFER::AIInnates.current_move
    return ret if m && m.statusMove?
    best = KIFER::BatchO.better_type(self, moveType, user, target, ret)
    return best ? best[1] : ret
  end
end
