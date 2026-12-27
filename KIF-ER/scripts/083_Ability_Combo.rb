#===============================================================================
# KIF: Elite Redux - the calculation behind "With this set" (no drawing here)
#   KIFER::Combo.lines(pkmn, chosen_ids, innate_ids, ability_id)
#     -> [[heading, text], ...] about what ability_id does in this ability set.
#   Throwaway battles with a copy of the Pokemon and a plain foe (no ability,
#   ??? type, nothing on the field) run the game's own methods. The set with
#   every copy of the ability is compared with the set without it (with two or
#   more copies also with one copy fewer). Only differences are listed;
#   whatever isn't listed was not worked out.
#===============================================================================
module KIFER
  # The throwaway battles draw their random numbers from their own generator,
  # so looking at a set never moves the game's (or a running battle's) rolls
  @probe_rng = nil
  def self.probe_rng; return @probe_rng; end

  # Kernel#rand's answers from the own generator (rand(0) is a float, a
  # negative limit counts as positive)
  def self.rng_rand(x)
    return @probe_rng.rand if x.nil? || x == 0
    return @probe_rng.rand(x.abs) if x.is_a?(Numeric)
    return @probe_rng.rand(x)
  end

  def self.keep_rng
    return yield if @probe_rng
    begin
      @probe_rng = Random.new(0)
      return yield
    ensure
      @probe_rng = nil
    end
  end
end

# the game's rand goes through Kernel.rand to Kernel.oldRand (002_RubyUtilities)
class << Kernel
  KIFER_RAND = method_defined?(:oldRand) ? :oldRand : :rand
  alias_method :kifer_rand, KIFER_RAND unless method_defined?(:kifer_rand)
  define_method(KIFER_RAND) { |*a| KIFER.probe_rng ? KIFER.rng_rand(a[0]) : kifer_rand(*a) }
end

class << Random
  alias kifer_rand rand unless method_defined?(:kifer_rand)
  def rand(*a)
    return KIFER.probe_rng ? KIFER.rng_rand(a[0]) : kifer_rand(*a)
  end
end

module KIFER
  module Combo
    TYPES = [:NORMAL, :FIRE, :WATER, :ELECTRIC, :GRASS, :ICE, :FIGHTING, :POISON, :GROUND,
             :FLYING, :PSYCHIC, :BUG, :ROCK, :GHOST, :DRAGON, :DARK, :STEEL, :FAIRY].freeze
    # the foe's plain hits: [category, flags ("a" = contact)]
    HITS = { :contact => [0, "abef"], :phys => [0, "bef"], :special => [1, "bef"] }.freeze
    STAGE_MUL = [2, 2, 2, 2, 2, 2, 2, 3, 4, 5, 6, 7, 8].freeze
    STAGE_DIV = [8, 7, 6, 5, 4, 3, 2, 2, 2, 2, 2, 2, 2].freeze
    STAT_NAMES = { :attack => "Attack", :defense => "Defense", :spatk => "Sp. Atk",
                   :spdef => "Sp. Def", :speed => "Speed" }.freeze

    # Notes for what a calculation can't show (kit test s_997 checks them)
    MULTI_HIT = [:PARENTALBOND, :HYPERAGGRESSIVE, :RAGINGBOXER, :MULTIHEADED,
                 :DUALWIELD, :FAMILIABOND, :PRIMALMAW, :WITCHBROOM].freeze
    SETTERS = { :DRIZZLE => "rain", :DROUGHT => "sun", :SANDSTREAM => "a sandstorm",
                :SNOWWARNING => "hail", :ELECTRICSURGE => "Electric Terrain",
                :GRASSYSURGE => "Grassy Terrain", :MISTYSURGE => "Misty Terrain",
                :PSYCHICSURGE => "Psychic Terrain" }.freeze
    # their damage cut counts only until the Pokemon has moved that turn
    BEFORE_MOVE = [:STALL, :BREAKWATER, :HASTEMAKESWASTE].freeze
    LATER_HANDLERS = [:UserAbilityOnHit, :TargetAbilityOnHit, :UserAbilityEndOfMove,
                      :TargetAbilityAfterMoveUse, :EORWeatherAbility, :EORHealingAbility,
                      :EOREffectAbility, :EORGainItemAbility].freeze

    DIFFERS = "Not the same as the rows above.".freeze
    # what taken_facts calls a plain hit's kinds
    KINDS = { "all hits" => [:contact, :phys, :special], "physical" => [:contact, :phys],
              "special" => [:special], "contact hits" => [:contact], "other physical" => [:phys] }.freeze
    ASSUMES = "Plain foe, full HP, moving first, no status/weather/item. Rest not worked out.".freeze
    WIDTH = 22        # characters a line of the 224 px panel holds
    MAX_LINES = 14    # two pages
    CACHE_SIZE = 64

    @cache = {}       # finished lines
    @measured = {}    # per [Pokemon, set]
    @probing = false

    # The throwaway battle shows nothing
    if defined?(::PokeBattle_DebugSceneNoLogging)
      class Scene < ::PokeBattle_DebugSceneNoLogging
        def method_missing(*); nil; end
        def respond_to_missing?(*); true; end
      end
    end

    class << self
      def probing?; return @probing; end

      def lines(pkmn, chosen_ids, innate_ids, ability_id)
        return [] if !pkmn || pkmn.egg? || !ability_id
        chosen = Array(chosen_ids).compact
        innates = Array(innate_ids).compact
        key = [Marshal.dump(pkmn), chosen, innates, ability_id, settings]
        return @cache[key] if @cache[key]
        @cache.clear if @cache.length >= CACHE_SIZE
        return @cache[key] = KIFER.keep_rng { build(pkmn, chosen, innates, ability_id) }
      rescue StandardError => e
        KIFER.log("With this set failed: #{e.class}: #{e.message}")
        return [["With this set", "Not worked out."]]
      end

      # settings that change what a battle does
      def settings
        return [KIFER.enabled?, KIFER.er_versions?, KIFER.feature_on?,
                Marshal.dump($PokemonSystem),   # every game and KIF option (Bug and Ice buffs change the type chart)
                # other mods' settings too
                (KIF::ModSettings.values.to_a if defined?(KIF::ModSettings) && KIF::ModSettings.respond_to?(:values)),
                (KIFER::Moves.applied? if defined?(KIFER::Moves)),
                (KIF::Endgame.on? if defined?(KIF::Endgame))]
      end

      #-------------------------------------------------------------------------
      # A set as the battle has it: [main ability or nil, then the innates]
      #-------------------------------------------------------------------------
      def battle_set(pkmn, chosen, innates)
        main = chosen[0]
        # a choice the game doesn't have yet: the battle uses PIF's ability
        main = copy(pkmn).kifer_ability_id if !main || !GameData::Ability.exists?(main)
        return [main] + (chosen.drop(1) + innates).select { |a| GameData::Ability.exists?(a) }
      end

      # The set with one copy of id gone (the last one, so the order stays)
      def without(set, id)
        i = set.rindex(id)
        return set if !i
        return [nil] + set.drop(1) if i == 0
        return set[0...i] + set[(i + 1)..-1]
      end

      #-------------------------------------------------------------------------
      # Measuring
      #-------------------------------------------------------------------------
      # { :moves => [per move], :speed => n, :taken => { [type, hit] => value } }
      # A part that raises is nil: not worked out, never a number.
      def measure(pkmn, set)
        key = [Marshal.dump(pkmn), set, settings]
        return @measured[key] if @measured[key]
        @measured.clear if @measured.length >= CACHE_SIZE
        was = @probing
        @probing = true
        moves = (0...pkmn.moves.length).map { |i| attempt("move #{i}") { measure_move(pkmn, set, i) } }
        first = moves.index { |m| m && m[:hits_each] }
        if first
          crit = attempt("crit damage") { measure_move(pkmn, set, first, true) }
          moves[first][:crit_values] = crit[:hits_each] if crit
        end
        speed = attempt("speed") { arena(pkmn, set)[1].pbSpeed }
        taken = attempt("damage taken") { measure_taken(pkmn, set) }
        return @measured[key] = { :moves => moves, :speed => speed, :taken => taken }
      ensure
        @probing = was if !was.nil?
      end

      def attempt(what)
        return yield
      rescue StandardError => e
        KIFER.log("With this set, #{what}: #{e.class}: #{e.message}")
        return nil
      end

      # A deep copy without Marshal.load: KIF's mod protection counts that as
      # reading a saved-object file
      def copy(x, seen = {}.compare_by_identity)
        return x if x.frozen? || x.is_a?(Module)
        return seen[x] if seen.key?(x)
        c = seen[x] = x.dup
        c.instance_variables.each { |v| c.instance_variable_set(v, copy(c.instance_variable_get(v), seen)) }
        case c
        when Array then c.map! { |e| copy(e, seen) }
        when Hash then c.transform_values! { |e| copy(e, seen) }
        when Struct then c.members.each { |m| c[m] = copy(c[m], seen) }
        end
        return c
      end

      # A fresh battle: [battle, user (a copy with this set), foe]
      def arena(pkmn, set)
        mon = copy(pkmn)
        # no held item (a used-up one would be refilled from the real Bag);
        # Plates and Memories stay, they set the type
        mon.instance_variable_set(:@item, nil) unless mon.instance_variable_get(:@item).to_s =~ /PLATE\z|MEMORY\z/
        mon.instance_variable_set(:@kifer_combo_set, set)
        mon.instance_variable_set(:@status, :NONE)
        mon.instance_variable_set(:@chatter_text, nil)   # Chatter would show a message box
        mon.instance_variable_set(:@hp, mon.totalhp)
        foe_mon = copy(@foe_mon ||= Pokemon.new(:PORYGON, 50))
        type = GameData::TrainerType.exists?(:YOUNGSTER) ? :YOUNGSTER : GameData::TrainerType.keys.first
        battle = PokeBattle_Battle.new(Scene.new, [mon], [foe_mon],
                                       [NPCTrainer.new("A", type)], [NPCTrainer.new("B", type)])
        battle.internalBattle = false   # no badge boosts
        # its own dice, never the game's: high rolls (full damage, chance
        # effects don't happen), low ones only to count hits
        battle.instance_variable_set(:@kifer_combo_low, false)
        battle.define_singleton_method(:pbRandom) do |x|
          @kifer_combo_rolls << x if @kifer_combo_rolls
          @kifer_combo_low ? 0 : x - 1
        end
        battle.pbCreateBattler(0, mon, 0)
        battle.pbCreateBattler(1, foe_mon, 0)
        user, foe = battle.battlers[0], battle.battlers[1]
        # not the first turn, so first-turn-only boosts don't look permanent
        battle.instance_variable_set(:@turnCount, 2)
        user.turnCount = 2
        foe.turnCount = 2
        plain_foe(foe)
        return [battle, user, foe]
      end

      def plain_foe(foe)
        { :@ability_id => nil, :@innate_ids => [], :@kif_extra_types => nil, :@level => 100,
          :@type1 => :QMARKS, :@type2 => :QMARKS, :@attack => 200, :@spatk => 200, :@speed => 100,
          :@defense => 200, :@spdef => 200.0001,   # (told apart below)
          :@totalhp => 10**8, :@hp => 10**8 }.each { |k, v| foe.instance_variable_set(k, v) }
      end

      # Records what the damage formula used for every hit of `move` on `to`
      def watch(move, to, rec, force_crit = false)
        battle = move.battle
        move.define_singleton_method(:pbIsCritical?) do |u, t|
          rolls = battle.instance_variable_set(:@kifer_combo_rolls, [])
          sure = super(u, t)
          battle.instance_variable_set(:@kifer_combo_rolls, nil)
          # 0 = never, 1 = always, n = 1 in n
          rec[:crit] ||= sure ? 1 : (rolls.last || 0)
          force_crit
        end
        move.define_singleton_method(:pbGetAttackStats) do |u, t|
          rec[:atk] = super(u, t)
        end
        move.define_singleton_method(:pbGetDefenseStats) do |u, t|
          rec[:def] = super(u, t)
        end
        move.define_singleton_method(:pbCalcDamageMultipliers) do |u, t, n, type, base, m|
          super(u, t, n, type, base, m)
          next if !t.equal?(to)
          atk, a_stage = rec[:atk]
          dfn, d_stage = rec[:def]
          if t.damageState.critical
            a_stage = 6 if a_stage < 6
            d_stage = 6 if d_stage > 6
          end
          a = atk.to_f * STAGE_MUL[a_stage] / STAGE_DIV[a_stage]
          d = dfn.to_f * STAGE_MUL[d_stage] / STAGE_DIV[d_stage]
          (rec[:values] ||= []) << base * m[:base_damage_multiplier] * a * m[:attack_multiplier] /
                                   (d.floor * m[:defense_multiplier]) * m[:final_damage_multiplier]
          next if rec[:seen]
          rec[:seen] = true
          rec[:type] = type
          rec[:atk_stat] = STAT_NAMES.keys.select { |s| u.send(s) == atk }
          rec[:def_stat] = dfn > 200 ? "Sp. Def" : (dfn == 200 ? "Defense" : nil)
          if addlEffect > 0
            sheer = u.hasActiveAbility?(:SHEERFORCE)
            rec[:effect] = sheer ? 0 : [pbAdditionalEffectChance(u, t), 100].min
          end
          rec[:flinch] = [pbFlinchChance(u, t), 100].min
        end
      end

      # One of the Pokemon's moves, used through the game's own pbUseMove
      def measure_move(pkmn, set, i, force_crit = false)
        battle, user, foe = arena(pkmn, set)
        move = user.moves[i]
        battle.choices[0] = [:UseMove, i, move, 1, 0]
        battle.choices[1] = [:UseMove, 0, foe.moves[0], 0, 0]   # the foe hasn't moved yet
        battle.pbCalculatePriority(true)
        out = { :id => move.id, :name => move.name, :priority => battle.choices[0][4],
                :damaging => !move.statusMove? }
        # status, set-damage and one-hit KO moves: priority (and type) only
        return out if move.statusMove? || move.function == "070"
        return out.merge(:type => move.pbCalcType(user)) if move.is_a?(PokeBattle_FixedDamageMove) || move.function == "KERB16"
        foe.effects[PBEffects::SkyDrop] = user.index if move.is_a?(PokeBattle_Move_0CE)   # already in the air
        rec = {}
        move.instance_variable_set(:@pp, -1)   # no PP use
        watch(move, foe, rec, force_crit)
        move.define_singleton_method(:pbAccuracyCheck) { |_u, _t| true }
        move.define_singleton_method(:pbNumHits) do |u, t|
          most = super(u, t)
          battle.instance_variable_set(:@kifer_combo_low, true)
          least = super(u, t)
          battle.instance_variable_set(:@kifer_combo_low, false)
          rec[:hits] = [least, most].minmax
          least
        end
        if move.is_a?(PokeBattle_TwoTurnMove)   # straight to the attacking turn
          move.define_singleton_method(:pbIsChargingTurn?) do |u|
            super(u)
            @chargingTurn = false
            @damagingTurn = true
            false
          end
        end
        user.pbUseMove(battle.choices[0])
        return out if !rec[:values]
        out.merge!(:hits => rec[:hits] || [1, 1], :hits_each => rec[:values], :type => move.calcType,
                   :crit => rec[:crit], :effect => rec[:effect], :flinch => rec[:flinch],
                   :atk_stat => (rec[:atk_stat].length == 1 ? STAT_NAMES[rec[:atk_stat][0]] : nil),
                   :def_stat => rec[:def_stat])
        return out
      end

      # The foe's plain hits of every type on the Pokemon
      def measure_taken(pkmn, set)
        battle, user, foe = arena(pkmn, set)
        battle.choices[1] = [:UseMove, 0, nil, 0, 0]
        # one move per kind of hit, its type changed each time (making them is
        # what costs time)
        moves = HITS.map do |kind, (category, flags)|
          move = PokeBattle_Move.from_pokemon_move(battle, Pokemon::Move.new(:TACKLE))
          { :@category => category, :@flags => flags,
            :@baseDamage => 80 }.each { |k, v| move.instance_variable_set(k, v) }
          rec = {}
          watch(move, user, rec)
          [kind, move, rec]
        end
        aim = lambda do |type, move|
          move.instance_variable_set(:@type, type)
          move.calcType = move.pbCalcType(foe)
          user.damageState.reset
          user.damageState.initialHP = user.hp
        end
        out = {}
        types = [:QMARKS] + TYPES
        # contact is compared on the plain hit only (fewer calculations)
        kinds = lambda { |type| type == :QMARKS ? moves : moves.reject { |kind, _, _| kind == :contact } }
        types.each do |type|
          kinds.call(type).each do |kind, move, rec|
            aim.call(type, move)
            rec.clear
            user.damageState.typeMod = move.pbCalcTypeMod(move.calcType, foe, user)
            move.pbCalcDamage(foe, user, 1)
            out[[type, kind]] = rec[:values] ? rec[:values][0] : 0.0
          end
        end
        # immunities last: an absorbing ability may heal or boost the copy
        types.each do |type|
          kinds.call(type).each do |kind, move, _rec|
            aim.call(type, move)
            out[[type, kind]] = 0.0 if !foe.pbSuccessCheckAgainstTarget(move, foe, user)
          end
        end
        return out
      end

      #-------------------------------------------------------------------------
      # Comparing. `vals` runs from without the ability to with every copy
      # (two or more copies: without, one fewer, all)
      #-------------------------------------------------------------------------
      def num(x)
        s = format("%.2f", x)
        return s.sub(/\.?0+\z/, "")
      end

      def ordinal(n)
        return { 2 => "2nd", 3 => "3rd" }[n] || "#{n}th"
      end

      # nil: no difference
      def ratio_text(vals, copies)
        base = vals[0]
        return nil if vals.all? { |v| (v - base).abs <= base.abs * 0.004 }
        return "can now hit" if base == 0
        return "no damage" if vals.last == 0
        s = "x" + num(vals.last / base)
        if vals.length == 3 && vals[1] != 0
          s += " (#{ordinal(copies)}: x#{num(vals.last / vals[1])})"
        end
        return s
      end

      def step_text(vals)
        return nil if vals.uniq.length == 1
        return vals.map { |v| block_given? ? yield(v) : v.to_s }.join(" -> ")
      end

      def crit_text(n)
        return "never" if n == 0
        return n == 1 ? "always" : "1 in #{n}"
      end

      # [[heading, subject, value], ...] for the Pokemon's own moves
      def move_facts(list, copies, unknown)
        facts = []
        crit_done = false
        list[0][:moves].length.times do |i|
          m = list.map { |r| r[:moves][i] }
          if m.any?(&:nil?)
            unknown << true
            next
          end
          name = m[0][:name]
          add = lambda { |head, value| facts << [head, name, value] if value }
          add.call("Priority", step_text(m.map { |x| x[:priority] }) { |v| v > 0 ? "+#{v}" : v.to_s })
          hit = m.map { |x| x[:hits_each] ? true : false }
          if hit.uniq.length > 1   # fails in one set but not the other
            add.call("Damage dealt", hit.last ? "can now hit" : "does not hit")
            next
          end
          type = m.map { |x| x[:type] }.uniq.length > 1 ? "now " + GameData::Type.get(m.last[:type]).name : nil
          if !hit[0]
            add.call("Move type", type)
            next
          end
          varies = m.any? { |x| x[:hits][0] != x[:hits][1] }
          # random number of hits: one hit's damage, the count is listed apart
          each = m.map { |x| varies ? x[:hits_each][0] : x[:hits_each].sum }
          r = ratio_text(each, copies)
          add.call("Damage dealt", r && varies ? "#{r} a hit" : r)
          add.call("Hits", step_text(m.map { |x| x[:hits] }) { |a, b| a == b ? a.to_s : "#{a}-#{b}" })
          if m.all? { |x| x[:crit] }
            add.call("Critical hits", step_text(m.map { |x| x[:crit] }) { |v| crit_text(v) })
          end
          if !crit_done && m.all? { |x| x[:crit_values] }
            crit_done = true
            mult = m.map { |x| x[:crit_values][0] / x[:hits_each][0] }
            r = ratio_text(mult, copies)
            add.call("Critical hits", r && "#{r} over a normal crit")
          end
          [["Effect chance", :effect], ["Flinch chance", :flinch]].each do |head, k|
            v = m.map { |x| x[k] || 0 }
            add.call(head, step_text(v) { |n| "#{n.round}%" })
          end
          add.call("Move type", type)
          [["uses", :atk_stat], ["hits", :def_stat]].each do |verb, k|
            v = m.map { |x| x[k] }
            add.call("Stats used", "#{verb} #{v.last}") if v.all? && v.uniq.length > 1
          end
        end
        return facts
      end

      # [[value, label], ...] for the foe's hits
      def taken_facts(list, copies)
        text = lambda do |type|
          keys = type == :QMARKS ? HITS.keys : [:phys, :special]
          keys.map { |k| ratio_text(list.map { |r| r[:taken][[type, k]] }, copies) }
        end
        plain = text.call(:QMARKS)
        facts = []
        if plain.uniq.length == 1
          facts << [plain[0], "all hits"] if plain[0]
        else
          contact, phys, special = plain
          if contact == phys
            facts << [phys, "physical"] if phys
          else
            facts << [contact, "contact hits"] if contact
            facts << [phys, "other physical"] if phys
          end
          facts << [special, "special"] if special
        end
        groups = {}
        TYPES.each do |type|
          # a type that never does damage (immune already) says nothing
          next if list.all? { |r| [:phys, :special].all? { |k| r[:taken][[type, k]] == 0 } }
          t = text.call(type)
          next if t == plain.drop(1)
          (groups[t] ||= []) << GameData::Type.get(type).name
        end
        groups.each do |t, names|
          if t.uniq.length == 1
            facts << [t[0] || "no change", names]
          else
            ["physical", "special"].zip(t).each { |kind, v| facts << ["#{v || 'no change'} (#{kind})", names] }
          end
        end
        return facts
      end

      #-------------------------------------------------------------------------
      # Each ratio above is one ability's own share, which reads as the total.
      # Where other ticked abilities change the same figure, these rows say what
      # the whole set does against no abilities at all
      #-------------------------------------------------------------------------
      def together_rows(pkmn, full, set, id, facts, taken)
        return [] if (set - [id]).compact.empty?
        bare = nil
        none = lambda { bare ||= measure(pkmn, [nil]) }   # a battle of its own: only if needed
        found = {}   # [heading when it isn't a move, figure] => who
        facts.each do |head, name, value|
          own = value[/\Ax[\d.]+/]
          next if !own
          total, words, changed = total_of(head, name, full, none.call)
          next if !total || (!changed && "x" + num(total) == own)
          who = head == "Damage dealt" ? name : (head == "Speed" ? "Speed" : "Crit damage")
          (found[[head == "Damage dealt", "x#{num(total)}#{words}"]] ||= []) << who
        end
        rows = found.map { |(_, value), who| "#{who.join(', ')}: #{value}" }
        return rows if !taken.any? { |value, _| value.start_with?("x") }
        return rows if !none.call[:taken] || !full[:taken]
        more = taken_together(full, none.call, taken)
        # a cut that ends once it has moved can't share one figure with the rest
        more = [DIFFERS] if !more.empty? && !(set & BEFORE_MOVE).empty?
        return rows + more
      end

      # Only the hits the rows above are about, and only where the figure differs.
      # A plain row ("all hits", "physical"...) also stands for every type that
      # has no row of its own, so those are looked at too
      def taken_together(full, bare, taken)
        found = {}   # [figure, kinds, a plain hit?] => type names
        ratio = lambda do |type, kind|
          a, b = full[:taken][[type, kind]], bare[:taken][[type, kind]]
          "x" + num(a / b) if a && b && b != 0
        end
        add = lambda do |name, by, plain|
          by.each { |v, ks| (found[[v, ks, plain]] ||= []) << name }
        end
        listed = taken.flat_map { |_, who| who.is_a?(Array) ? who : [] }
        names = TYPES.map { |t| [GameData::Type.get(t).name, t] }.to_h
        taken.each do |value, who|
          own = value[/\Ax[\d.]+/]
          next if !own
          plain = !who.is_a?(Array)
          kinds = plain ? KINDS[who] : [:phys, :special]
          kinds = [:phys] if value.include?("(physical)")
          kinds = [:special] if value.include?("(special)")
          if !plain
            who.each do |name|
              by = {}
              kinds.each { |k| v = ratio.call(names[name], k); (by[v] ||= []) << k if v && v != own }
              add.call(name, by, false)
            end
            next
          end
          by = {}
          kinds.each { |k| v = ratio.call(:QMARKS, k); (by[v] ||= []) << k if v && v != own }
          add.call(nil, by, true)
          (names.keys - listed).each do |name|
            by = {}
            (kinds & [:phys, :special]).each do |k|
              v = ratio.call(names[name], k)
              next if !v || v == ratio.call(:QMARKS, k) || full[:taken][[names[name], k]] == 0
              (by[v] ||= []) << k
            end
            add.call(name, by, false)
          end
        end
        return found.map do |(v, ks, plain), who|
          label = if plain then KINDS.key(ks) || "other hits"
                  else who.uniq.join(", ") + (ks.length == 1 ? " (#{ks[0] == :phys ? 'physical' : 'special'})" : "")
                  end
          "Taken, #{label}: #{v}"
        end
      end

      # [the whole set's figure against nothing, words after it, hit count changed]
      def total_of(head, name, full, bare)
        if head == "Speed"
          return [full[:speed].to_f / bare[:speed], "", false] if full[:speed] && bare[:speed].to_i > 0
          return nil
        end
        i = full[:moves].index { |m| m && m[:name] == name }
        a = i && full[:moves][i]
        b = i && bare[:moves][i]
        return nil if !a || !b || !a[:hits_each] || !b[:hits_each]
        words = ""
        changed = false
        if head == "Critical hits"
          return nil if !a[:crit_values] || !b[:crit_values]
          x, y = [a, b].map { |m| m[:crit_values][0] / m[:hits_each][0] }
        elsif [a, b].any? { |m| m[:hits][0] != m[:hits][1] }
          # a random number of hits on either side: one hit against one hit, and
          # the number of hits said when the set changes it
          x, y = [a, b].map { |m| m[:hits_each][0] }
          words = " a hit"
          changed = a[:hits] != b[:hits]
          if changed
            count = lambda { |h| h[0] == h[1] ? h[0].to_s : "#{h[0]}-#{h[1]}" }
            words += ", #{count.call(b[:hits])} -> #{count.call(a[:hits])} hits"
          end
        else
          x, y = a[:hits_each].sum, b[:hits_each].sum
        end
        return y > 0 ? [x / y, words, changed] : nil
      end

      # Never at the cost of the rows above: the block, else one line, else nothing
      def with_together(pairs, rows, notes, added = false)
        return pairs if rows.empty?
        [rows.join("\n"), DIFFERS].each do |text|
          more = pairs + [[added ? "Together, if added" : "All ticked together", text]]
          return more if fits?(more, notes)
        end
        return pairs
      end

      #-------------------------------------------------------------------------
      # The view's pairs
      #-------------------------------------------------------------------------
      def build(pkmn, chosen, innates, id)
        return [["With this set", "Not in the game yet."]] if !GameData::Ability.exists?(id)
        set = battle_set(pkmn, chosen, innates)
        copies = set.count(id)
        intro = []
        if copies == 0
          intro << ["Not in your set", "Shown: if added."]
          sets = [set, set + [id]]
          copies = 1
        else
          none = set
          copies.times { none = without(none, id) }
          sets = copies > 1 ? [none, without(set, id), set] : [none, set]
        end
        list = sets.map { |s| measure(pkmn, s) }
        unknown = []
        facts = move_facts(list, copies, unknown)
        taken = []
        if list.all? { |r| r[:taken] }
          taken = taken_facts(list, copies)
          taken = taken.map { |value, who| ["#{value} until it moves", who] } if BEFORE_MOVE.include?(id)
        else
          unknown << true
        end
        speeds = list.map { |r| r[:speed] }
        if speeds.all?
          r = ratio_text(speeds.map(&:to_f), copies)
          facts << ["Speed", nil, r] if r
        else
          unknown << true
        end
        notes = notes_for(id, sets.last, copies)
        notes << "Parts of it: not worked out." if !unknown.empty?
        attacks = list.last[:moves].count { |m| m && m[:damaging] }
        pairs = nil
        # shorter and shorter until it fits two pages
        3.times do |short|
          pairs = intro + layout(facts, taken, attacks, short)
          pairs << ["With this set", "Not worked out."] if facts.empty? && taken.empty? && notes.empty?
          break if fits?(pairs, notes)
        end
        pairs = with_together(pairs, together_rows(pkmn, list.last, sets.last, id, facts, taken), notes, !intro.empty?)
        return fit(pairs, notes)
      end

      def fits?(pairs, notes, spare = 0)
        return height(pairs + notes.map { |n| ["Note", n] } + [["Assumes", ASSUMES]]) <= MAX_LINES - spare
      end

      # Still too long: numbers are dropped before notes, and it says so
      def fit(pairs, notes)
        pairs = pairs.dup
        notes = notes.dup
        cut = !fits?(pairs, notes)
        pairs.pop while cut && !pairs.empty? && !fits?(pairs, notes, 2)
        notes.shift while cut && notes.length > 1 && !fits?(pairs, notes, 2)
        pairs += notes.map { |n| ["Note", n] }
        pairs << ["More", "Not all shown."] if cut
        return pairs << ["Assumes", ASSUMES]
      end

      # short 0: names; 1: "2 moves" / "3 types"; 2: also no list for one move
      def layout(facts, taken, attacks, short)
        out = {}
        facts.group_by { |head, _, value| [head, value] }.each do |(head, value), rows|
          names = rows.map { |r| r[1] }.compact
          who = if names.empty? then nil
                elsif names.length > 1 && names.length == attacks && head != "Priority" then "all attacks"
                elsif short > 0 && (names.length > 1 || short > 1) then "#{names.length} move#{'s' if names.length > 1}"
                else names.join(", ")
                end
          (out[head] ||= []) << (who ? "#{who}: #{value}" : value)
        end
        pairs = out.map { |head, rows| [head, rows.join("\n")] }
        rows = taken.map do |value, who|
          who = short > 0 && who.length > 2 ? "#{who.length} types" : who.join(", ") if who.is_a?(Array)
          "#{who}: #{value}"
        end
        at = pairs.index { |h, _| h != "Damage dealt" } || pairs.length
        pairs.insert(at, ["Damage taken", rows.join("\n")]) if !rows.empty?
        return pairs
      end

      def height(pairs)
        return pairs.sum do |_, text|
          1 + text.split("\n").sum do |para|
            n = 1
            len = 0
            para.split(" ").each do |w|
              if len > 0 && len + 1 + w.length > WIDTH
                n += 1
                len = w.length
              else
                len += (len > 0 ? 1 : 0) + w.length
              end
            end
            n
          end
        end
      end

      def adds_type?(id)
        return defined?(KIFER::AbilityTypes) && !KIFER::AbilityTypes.type_of(id).nil?
      end

      def notes_for(id, set, copies)
        out = []
        if SETTERS[id]
          s = "Sets #{SETTERS[id]} on entry, not counted above."
          s += " A 2nd copy adds nothing." if copies > 1
          out << s
        elsif BattleHandlers::AbilityOnSwitchIn[id] && !adds_type?(id)   # (the type is counted)
          s = "May act on entry, not counted here."
          s += " 2nd copy: not worked out." if copies > 1
          out << s
        end
        if MULTI_HIT.include?(id)
          others = (set & MULTI_HIT) - [id]
          s = "Extra-hit abilities never combine."
          s += " Also here: #{others.map { |a| KIFER.ability_name(a) }.join(', ')}." if !others.empty?
          out << s
        end
        if id == :PYROSHELLS
          out << "Its follow-up is not counted: one per move, however many hits or copies."
        elsif LATER_HANDLERS.any? { |h| BattleHandlers.const_get(h)[id] }
          s = "May do more on hits or at turn end, not counted."
          s += " 2nd copy: not worked out." if copies > 1
          out << s
        end
        return out
      end
    end
  end
end

# Only the copies used above carry @kifer_combo_set: they have exactly that set
class Pokemon
  alias kifer_combo_ability_id ability_id unless method_defined?(:kifer_combo_ability_id)
  def ability_id
    return @kifer_combo_set[0] if @kifer_combo_set
    return kifer_combo_ability_id
  end
end

module KIFER
  class << self
    alias kifer_combo_battle_innates battle_innates unless method_defined?(:kifer_combo_battle_innates)
    def battle_innates(pkmn)
      set = pkmn.instance_variable_get(:@kifer_combo_set)
      return set.drop(1) if set
      return kifer_combo_battle_innates(pkmn)
    end

    # The probe's hits are never written to the damage log
    alias kifer_combo_damage_log? damage_log? unless method_defined?(:kifer_combo_damage_log?)
    def damage_log?
      return false if KIFER::Combo.probing?
      return kifer_combo_damage_log?
    end
  end
end
