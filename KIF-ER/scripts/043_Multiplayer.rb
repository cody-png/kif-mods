#===============================================================================
# KIF: Elite Redux – co-op and PvP
#   The other game rebuilds a partner's Pokémon from KIF's wire fields, which
#   carry none of the picks, and its choice lists and innates come from its own
#   save (randomizer rolls). So a Pokémon sent for a battle carries the
#   abilities it really has here, and the game running the battle uses those.
#   The pin goes only on battle copies (read_join), never on a caught Pokémon
#   sent over to be kept.
#===============================================================================
module KIFER
  # The sender's abilities for this battle copy, or nil. A Mega Evolution (or
  # another mod's kit) after joining wins: the pin was made before it, and the
  # picks are found by name in this game's lists (kept only where both saves
  # have the same randomizer rolls).
  def self.net_pin(pkmn)
    pin = pkmn.instance_variable_get(:@kifer_net)
    return nil unless pin && !kit_for(pkmn)
    return nil if defined?(::Megas) && ::Megas.respond_to?(:current) && ::Megas.current(pkmn)
    return pin
  end

  # What goes over the wire with a Pokémon (the main ability is KIF's "ai").
  # With Innates off the list is empty, and it fights that way there too.
  def self.net_dump(pkmn)
    a2 = enabled? ? chosen_ability2(pkmn) : nil
    return { "a2" => a2.to_s, "in" => pkmn.innates.map(&:to_s) }
  end

  # A trade keeps normal picks, limited to the receiving save's choices.
  def self.trade_picks!(pkmn, msg)
    er = msg["er"]
    return unless enabled? && er.is_a?(Hash) && er["in"].is_a?(Array)
    return if pkmn.egg?
    list = choice_list(pkmn)
    first = list.index { |a| a.to_s == msg["ai"] }
    set_choice(pkmn, first) if first
    if dual?(pkmn)
      main = choice_index(pkmn)
      second = list.each_index.find { |i| i != main && list[i].to_s == er["a2"] }
      set_choice2(pkmn, second) if second
    elsif picks_innates?(pkmn) && er["a2"] == "" && !er["in"].empty?
      pool = fusion_pool(*parts(pkmn))
      if er["in"].length == [3, pool.size].min
        picks = er["in"].map { |name| pool.find { |a| a.to_s == name } }
        if sub_multiset?(picks, pool)
          pkmn.kifer_pick = picks   # also refreshes HP
          return
        end
      end
    end
    refresh_hp(pkmn) if first || second
  end

  # msg: the other game's Pokémon fields. Names are only looked up, never
  # interned; an ability this game doesn't have is dropped, and no more than a
  # Pokémon can have is taken (a 2nd ability and 6 innates: dual fusions only).
  def self.net_pin!(pkmn, msg)
    er = msg.is_a?(Hash) && msg["er"]
    return false unless er.is_a?(Hash) && er["in"].is_a?(Array)
    sym = proc { |v| ::KIF::Coop::Mon.sym(v, GameData::Ability) }
    fused = pkmn.isFusion? ? true : false
    a1 = sym.call(msg["ai"])
    a2 = fused ? sym.call(er["a2"]) : nil
    # dual by what was sent, not by whether this version has the 2nd ability
    dual = fused && er["a2"].is_a?(String) && !er["a2"].empty?
    seen = Hash.new(0)   # at most 2 copies of one (head's and body's), 3 on a triple fusion
    most = triple?(pkmn) ? 3 : 2
    innates = er["in"].first(8).map(&sym).compact.select { |a| (seen[a] += 1) <= most }.first(dual ? 6 : 3)
    pkmn.instance_variable_set(:@kifer_net, { :a1 => a1, :a2 => a2, :dual => dual, :innates => innates })
    # The same as picks, found by name: a Mega Evolution's kit reads these
    # (nil, not 0, without a name: 0 alone would mean the list's first)
    pkmn.instance_variable_set(:@kifer_choice, a1 && 0)
    pkmn.instance_variable_set(:@kifer_choice_id, a1)
    pkmn.instance_variable_set(:@kifer_choice_fused, fused)
    pkmn.instance_variable_set(:@kifer_choice2, a2 && 0)
    pkmn.instance_variable_set(:@kifer_choice2_id, a2)
    pkmn.instance_variable_set(:@kifer_picked, picks_innates?(pkmn) && !dual ? innates.dup : nil)
    pkmn.instance_variable_set(:@kifer_picked_at, nil)
    return true
  end

  class << self
    # Dual or not is the partner's game's call, whatever this game's switches
    # say, through a Mega Evolution too (so not net_pin)
    alias kifer_net_dual? dual? unless method_defined?(:kifer_net_dual?)
    def dual?(pkmn)
      pin = pkmn && pkmn.instance_variable_get(:@kifer_net)
      return enabled? && pin[:dual] if pin
      return kifer_net_dual?(pkmn)
    end

    alias kifer_net_chosen_ability chosen_ability unless method_defined?(:kifer_net_chosen_ability)
    def chosen_ability(pkmn)
      pin = net_pin(pkmn)
      return pin[:a1] if pin && pin[:a1]
      return kifer_net_chosen_ability(pkmn)
    end

    alias kifer_net_chosen_ability2 chosen_ability2 unless method_defined?(:kifer_net_chosen_ability2)
    def chosen_ability2(pkmn)
      pin = net_pin(pkmn)
      return pin[:a2] if pin
      return kifer_net_chosen_ability2(pkmn)
    end

    alias kifer_net_pokemon_innates pokemon_innates unless method_defined?(:kifer_net_pokemon_innates)
    def pokemon_innates(pkmn)
      pin = net_pin(pkmn)
      return pin[:innates].dup if pin
      return kifer_net_pokemon_innates(pkmn)
    end
  end
end

if defined?(::KIF::Coop::Mon)
  class << ::KIF::Coop::Mon
    alias kifer_dump dump unless method_defined?(:kifer_dump)
    def dump(p, full = false)
      h = kifer_dump(p, full)
      begin   # shown copies too (the other player's battle screen, foes)
        h["er"] = ::KIFER.net_dump(p)
      rescue StandardError => e
        ::KIFER.log("co-op: abilities not sent: #{e.class}: #{e.message}")
      end
      return h
    end

    # A shown copy (not full: never a Pokemon to keep) shows the sender's
    # abilities; a partner's party is pinned in read_join
    alias kifer_load load unless method_defined?(:kifer_load)
    def load(h, full = false, *args)
      p = kifer_load(h, full, *args)
      begin
        ::KIFER.net_pin!(p, h) if p && !full
      rescue StandardError => e
        ::KIFER.log("co-op: shown abilities not read: #{e.class}: #{e.message}")
      end
      return p
    end
  end

  class << ::KIF::Coop
    alias kifer_read_join read_join unless method_defined?(:kifer_read_join)
    def read_join(msg, *args)
      join = kifer_read_join(msg, *args)
      if join
        begin   # co-op keeps the stats the sender's game worked out
          join[:party].each_with_index { |p, i| ::KIFER.net_pin!(p, msg["party"][i]) }
        rescue StandardError => e
          ::KIFER.log("co-op: partner's abilities not read: #{e.class}: #{e.message}")
        end
      end
      return join
    end
  end
end

if defined?(::KIF::PvP) && ::KIF::PvP.respond_to?(:read_join)
  class << ::KIF::PvP
    alias kifer_read_join read_join unless method_defined?(:kifer_read_join)
    def read_join(msg, *args)
      join = kifer_read_join(msg, *args)
      if join
        begin
          join[:party].each_with_index do |p, i|
            next unless ::KIFER.net_pin!(p, msg["party"][i])
            p.calc_stats   # PvP works the stats out here, before the pin: Wonder Guard is 1 HP
            p.instance_variable_set(:@hp, p.totalhp)
          end
        rescue StandardError => e
          ::KIFER.log("PvP: opponent's abilities not read: #{e.class}: #{e.message}")
        end
      end
      return join
    end
  end
end

if defined?(::KIF::Trade) && ::KIF::Trade.respond_to?(:load)
  class << ::KIF::Trade
    alias kifer_trade_load load unless method_defined?(:kifer_trade_load)
    def load(msg, *args)
      pkmn = kifer_trade_load(msg, *args)
      begin
        ::KIFER.trade_picks!(pkmn, msg) if pkmn
      rescue StandardError => e
        ::KIFER.log("trade: picks not read: #{e.class}: #{e.message}")
      end
      return pkmn
    end
  end
end
