#===============================================================================
# KIF: Elite Redux – which innates a Pokémon has
#   Non-fusion: its species' 3 innates.
#   Fusion: 3 of its head's and body's 6, picked at random the first time and
#   kept on the Pokémon (@kifer_picked). Kept through
#   evolution; only a pick that isn't in the fusion's 6 any more is drawn again.
#   Plain Ruby data, so saves load without the mod.
#   Triple fusion: 3 of its three Pokémon's 9, the same way.
#===============================================================================
class Pokemon
  # Innates this Pokémon has (Symbols), whether or not the game implements them yet
  def innates
    return [] unless KIFER.enabled?
    return KIFER.pokemon_innates(self)
  rescue StandardError => e
    KIFER.log("innates failed for #{@species.inspect}: #{e.class}: #{e.message}")
    return []
  end

  # Replace a fusion's 3 picked innates (Summary screen, phase 2). By name only:
  # each pick's half is then the first match (KIFER.picked_at)
  def kifer_pick=(list)
    @kifer_picked = list.is_a?(Array) ? list.map { |a| a.to_sym }.first(3) : nil
    @kifer_picked_at = nil
    KIFER.refresh_hp(self) if KIFER.respond_to?(:refresh_hp)
  end
end

module KIFER
  #-----------------------------------------------------------------------------
  # Kits from other mods: a mod can give a Pokémon another ER kit (Megas: a
  # Mega's choices and innates). The first provider that answers a Hash wins:
  #   KIFER.register_kit("Megas") { |pkmn| mega?(pkmn) ? { :choices => [...], :innates => [...] } : nil }
  # After a mid-battle form change, KIFER.refresh_battler(battler) re-reads
  # the battler's innates.
  #-----------------------------------------------------------------------------
  @kit_providers = []

  def self.register_kit(owner, &block)
    @kit_providers.reject! { |o, _| o == owner }
    @kit_providers << [owner, block] if block
    return nil
  end

  def self.unregister_kit(owner)
    @kit_providers.reject! { |o, _| o == owner }
    return nil
  end

  def self.kit_for(pkmn)
    return nil if @kit_providers.empty? || !pkmn.is_a?(Pokemon)
    @kit_providers.each do |owner, block|
      begin
        k = block.call(pkmn)
        return k if k.is_a?(Hash)
      rescue StandardError => e
        log("kit from #{owner} failed: #{e.class}: #{e.message}")
      end
    end
    return nil
  end

  def self.refresh_battler(battler)
    return if !battler || !battler.pokemon
    battler.instance_variable_set(:@innate_ids, battle_innates(battler.pokemon))
    if defined?(KIFER::AbilityTypes) && KIFER::AbilityTypes.respond_to?(:refresh_battler)
      KIFER::AbilityTypes.refresh_battler(battler)
    end
  end

  # The species a Pokémon is made of: [head, body], a triple fusion's three,
  # or just its own. [] for a triple fusion PIF lists no parts for (boss
  # sprites, Telemauv): it keeps PIF's ability and has no innates.
  def self.parts(pkmn)
    return triple_parts(pkmn) if triple?(pkmn)
    return [pkmn.get_head_species.id, pkmn.get_body_species.id] if pkmn.isFusion?
    return [pkmn.species]
  end

  def self.triple?(pkmn)
    return pkmn.respond_to?(:isTripleFusion?) && pkmn.isTripleFusion?
  end

  @triple_parts = {}

  def self.triple_parts(pkmn)
    if defined?(::TripleFusion) && pkmn.is_a?(::TripleFusion)   # made from any three
      return [pkmn.species1, pkmn.species2, pkmn.species3].map { |s| GameData::Species.get(s).id }
    end
    return @triple_parts[pkmn.species] ||= begin
      got = get_triple_fusion_components(pkmn.species).map { |n| GameData::Species.try_get(n) }
      got.length == 3 && got.all? ? got.map(&:id) : []
    end
  end

  # Species PIF swaps back and forth (Shields Down, Relic Song, Forecast, Photon
  # Geyser). Their abilities differ, so a pick moves to the same place in the other form's list
  # instead of being lost.
  FORMS = [[:MINIOR_M, :MINIOR_C], [:MELOETTA_A, :MELOETTA_P], [:NECROZMA, :U_NECROZMA],
           [:CASTFORM, :CASTFORM_SUNNY, :CASTFORM_RAINY, :CASTFORM_SNOWY]].freeze

  # The Pokémon's parts in every other mix of their forms (PIF swaps both halves
  # of a self-fusion at once, so those come first)
  def self.other_form_parts(pkmn)
    own = parts(pkmn)
    first, *rest = own.map { |id| [id] | (FORMS.find { |f| f.include?(id) } || []) }
    return first ? (first.product(*rest) - [own]).reverse : []
  end

  # Are the picks at their stored places in `pool`?
  def self.at_places?(picked, at, pool)
    return at.is_a?(Array) && at.map { |i| pool[i] } == picked
  end

  # Where the picks sit in `pool`: the stored places if they still hold them,
  # else the first match for each name; nil if one isn't there
  def self.pick_places(picked, at, pool)
    return at.dup if at_places?(picked, at, pool)
    return nil unless sub_multiset?(picked, pool)
    left = (0...pool.length).to_a
    return picked.map { |a| i = left.find { |k| pool[k] == a }; left.delete(i); i }
  end

  # A fusion of any kind picks its 3 innates; anything else has its species' 3
  def self.picks_innates?(pkmn)
    return pkmn.isFusion? || triple?(pkmn)
  end

  def self.pokemon_innates(pkmn)
    return [] if pkmn.respond_to?(:egg?) && pkmn.egg?
    kit = kit_for(pkmn)
    return kit[:innates].dup if kit && kit[:innates].is_a?(Array)
    return species_innates(pkmn.species) unless picks_innates?(pkmn)
    pool = fusion_pool(*parts(pkmn))
    return [] if pool.empty?
    picked = pkmn.instance_variable_get(:@kifer_picked)
    picked = nil if !picked.is_a?(Array) || picked.empty?
    at = pkmn.instance_variable_get(:@kifer_picked_at)
    unless picked && at_places?(picked, at, pool)
      others = picked ? other_form_parts(pkmn).map { |p| fusion_pool(*p) } : []
      # Picked in another form: the same places. Asked before the names, since
      # the partner can have an innate of the same name.
      idxs = at.dup if others.any? { |o| at_places?(picked, at, o) }
      if !idxs && picked && sub_multiset?(picked, pool)
        # picks saved without places: a later form change needs them
        pkmn.instance_variable_set(:@kifer_picked_at, pick_places(picked, nil, pool)) if at.nil?
        return picked.dup
      end
      others.each { |o| idxs ||= pick_places(picked, nil, o) }
      # from the personal ID: a trainer's fusion is rebuilt every fight and KIF's
      # trainer rolls restore that ID, so it gets the same innates on a retry
      rng = Random.new(pkmn.personalID.to_i)
      idxs ||= draw_places(picked, at, pool, rng)
      picked = idxs.map { |i| pool[i] }                   # keep the pool's order
      pkmn.instance_variable_set(:@kifer_picked, picked)
      pkmn.instance_variable_set(:@kifer_picked_at, idxs)
    end
    return picked.dup
  end

  # The places of the picks still in `pool`, the rest drawn at random
  def self.draw_places(picked, at, pool, rng)
    left = (0...pool.length).to_a
    kept = (picked || []).each_with_index.map do |a, n|
      own = at.is_a?(Array) ? at[n] : nil
      i = left.include?(own) && pool[own] == a ? own : left.find { |k| pool[k] == a }
      left.delete(i)
    end.compact
    return (kept + left.sample([3, pool.length].min - kept.length, random: rng)).sort
  end

  # Where each of a fusion's picked innates sits in its pool (0-2 head, 3-5
  # body; a triple fusion: 0-8), so a self-fusion's picks keep their half (Megas: a Mega half swaps
  # only its own). Picks saved without places: the first match for each.
  def self.picked_at(pkmn)
    picked = pkmn.instance_variable_get(:@kifer_picked)
    return nil if !picked.is_a?(Array) || !picks_innates?(pkmn)
    pool = fusion_pool(*parts(pkmn))
    return pick_places(picked, pkmn.instance_variable_get(:@kifer_picked_at), pool)
  end

  # Every item of `part` is in `whole`, counting copies
  def self.sub_multiset?(part, whole)
    left = whole.dup
    part.each do |a|
      i = left.index(a)
      return false unless i
      left.delete_at(i)
    end
    return true
  end

  # Innates that work in battle (the game has the ability)
  def self.battle_innates(pkmn)
    return [] unless enabled?
    return pkmn.innates.select { |a| GameData::Ability.exists?(a) }
  end
end
