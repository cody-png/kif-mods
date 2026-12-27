#===============================================================================
# KIF: Elite Redux – choice abilities
#   Each species has 3 ER choice abilities; a fusion picks from its head's 3
#   plus its body's 3, a triple fusion from its three Pokémon's 9. The Pokémon's ability is the picked one.
#   Starting pick = PIF's own pick (2026-10-13):
#     non-fusion: PIF ability slot 1 / 2 / hidden -> ER choice 1 / 2 / 3
#     fusion:     slot 1 (PIF: body's ability) -> body's choice 1,
#                 slot 2 (PIF: head's ability) -> head's choice 1,
#                 hidden -> body's choice 3
#     triple:     slot 1 / 2 -> the 1st / 2nd Pokémon's choice 1,
#                 hidden -> the 3rd's choice 3
#   Saved on the Pokémon only once the player picks: @kifer_choice (Integer
#   index into the list), @kifer_choice_id (the picked Symbol),
#   @kifer_choice_fused (true/false: which list).
#   An ability set from outside (trainer data, KIF Endgame teams, events:
#   Pokemon#ability=) wins over the ER choice: @kifer_forced = true, and
#   PIF's own ability (@ability, then the ability slot) is used. The player's
#   Pokémon never keep it (2026-10-18): it is cleared for wild Pokémon
#   and when one is caught, and the player picking a choice clears it.
#   Ability Capsule / Secret Capsule (Innates on): switch between the ER
#   choices on the ability screen (015); never a plain PIF ability.
#   An evolution keeps the pick; becoming / stopping being a fusion goes back
#   to the starting pick.
#   A pick the mod hasn't coded yet falls back to PIF's ability.
#===============================================================================
module KIFER
  # [ability Symbols] the Pokémon can choose from (fusions: head 3 + body 3;
  # triple fusions: 3 + 3 + 3)
  def self.choice_list(pkmn)
    return [] if pkmn.respond_to?(:egg?) && pkmn.egg?
    kit = kit_for(pkmn)   # another mod's kit (Megas), 002
    return kit[:choices].dup if kit && kit[:choices].is_a?(Array)
    return parts(pkmn).flat_map { |id| choices_of(id) }
  end

  def self.choices_of(species_id)
    e = entry(species_id)
    return e ? e[:choices].dup : []
  end

  def self.default_choice(pkmn, list)
    idx = pkmn.ability_index rescue 0
    if pkmn.isFusion?
      head = choices_of(pkmn.get_head_species.id).length
      return head if idx == 0                 # body's choice 1
      return 0 if idx == 1                    # head's choice 1
      return [head + 2, list.length - 1].min  # body's choice 3
    end
    if triple?(pkmn)
      first = choices_of(parts(pkmn)[0]).length
      return [[0, first][idx] || list.length - 1, list.length - 1].min
    end
    return [[idx, 0].max, list.length - 1].min
  end

  # Index of the picked choice. Until the player picks one, it follows PIF's
  # own ability slot (so PIF changing the slot - Ability Capsule, fusing -
  # still counts). A pick is kept while the Pokémon stays fused / unfused.
  def self.choice_index(pkmn, list = choice_list(pkmn))
    return nil if list.empty?
    fused = pkmn.isFusion? ? true : false
    if pkmn.instance_variable_get(:@kifer_choice_fused) == fused
      pick = [pkmn.instance_variable_get(:@kifer_choice), pkmn.instance_variable_get(:@kifer_choice_id)]
      idx = pick_in(list, *pick) || other_form_pick(pkmn, *pick)
      return idx if idx
    end
    return default_choice(pkmn, list)
  end

  # Where a saved pick is in the list now. The saved ability beats the index:
  # a DNA Reverser or a new fusion partner moves the list around. Not in the
  # list any more -> nil (start pick). Older saves (no ability) use the index.
  def self.pick_in(list, idx, id, avoid = nil)
    return nil unless idx.is_a?(Integer)
    return idx if idx >= 0 && idx < list.length && idx != avoid && (id.nil? || list[idx] == id)
    return nil if id.nil?
    return (0...list.length).find { |i| list[i] == id && i != avoid }
  end

  # The pick was made in the Pokémon's other form (002 FORMS): the place it has
  # in that form's list, by its index or else (a DNA Reverser) by its name
  def self.other_form_pick(pkmn, idx, id)
    return nil if !idx.is_a?(Integer) || id.nil?
    lists = other_form_parts(pkmn).map { |p| p.flat_map { |s| choices_of(s) } }
    return idx if lists.any? { |l| l[idx] == id }
    lists.each { |l| i = l.index(id); return i if i }
    return nil
  end

  # Is PIF's own ability shown instead of the ER choice? (see the top)
  def self.forced?(pkmn)
    return pkmn.instance_variable_get(:@kifer_forced) == true
  end

  def self.set_choice(pkmn, idx)
    pkmn.instance_variable_set(:@kifer_choice, idx)
    pkmn.instance_variable_set(:@kifer_choice_id, idx.is_a?(Integer) ? choice_list(pkmn)[idx] : nil)
    pkmn.instance_variable_set(:@kifer_forced, nil)
    pkmn.instance_variable_set(:@kifer_choice_fused, pkmn.isFusion? ? true : false)
    refresh_hp(pkmn)
  end

  def self.wonder_guard_hp?(pkmn)
    return false unless KIFER.enabled? && pkmn && !pkmn.egg?
    return true if pkmn.ability_id == :WONDERGUARD
    # Only look: this runs inside calc_stats, also during Pokemon.new before the
    # personal ID is final, so the innate pick rolled here is not kept
    kept = [:@kifer_picked, :@kifer_picked_at].map { |v| [v, pkmn.instance_variable_get(v)] }
    begin
      return battle_innates(pkmn).include?(:WONDERGUARD)
    ensure
      kept.each { |v, x| pkmn.instance_variable_set(v, x) }
    end
  end

  # Recalculate stats after a choice or innate change (e.g. Wonder Guard <-> 1 HP)
  # without reviving a fainted Pokémon or fainting a hurt one.
  def self.refresh_hp(pkmn)
    return unless pkmn && !pkmn.egg? && pkmn.respond_to?(:calc_stats)
    ko = pkmn.hp <= 0
    pkmn.calc_stats
    pkmn.instance_variable_set(:@hp, ko ? 0 : 1) if ko ? pkmn.hp != 0 : pkmn.hp <= 0
  end

  # The picked choice (Symbol), coded or not
  def self.chosen_ability(pkmn)
    list = choice_list(pkmn)   # worked out once (it runs on every ability check)
    idx = choice_index(pkmn, list)
    return nil if idx.nil?
    return list[idx]
  end

  def self.coded?(id)
    return GameData::Ability.exists?(id)
  end

  # Display name / texts for any ER ability (coded or not)
  def self.ability_name(id)
    a = GameData::Ability.try_get(id)
    return a.name if a && AbilityTexts.api?   # KIF's ability text: ER's, or another mod's version
    t = ABILITY_TEXT[id]
    return t[:name] if t
    return a ? a.name : id.to_s
  end

  def self.ability_full_text(id)
    other = AbilityTexts.other_description(id)
    return other if other                      # another mod's version won
    t = ABILITY_TEXT[id]
    return t[:full] if t
    a = GameData::Ability.try_get(id)
    return a ? a.description : ""
  end

  class << self
    # true while PIF's fusion screen runs: ability_id gives PIF's own ability
    # there, so PIF never saves an ER ability in @ability (011_FusionPick.rb)
    attr_accessor :raw_ability
  end
end

class Pokemon
  alias kifer_ability_id ability_id unless method_defined?(:kifer_ability_id)
  def ability_id
    # Older saves: PIF's fusion screen stored an ER-only ability; forget it so
    # PIF picks its own from the ability slot again (ER_ONLY's test, from the data)
    @ability = nil if @ability && KIFER::ABILITY_TEXT[@ability] && KIFER::ABILITY_TEXT[@ability][:pif] == false
    if KIFER.enabled? && !KIFER.raw_ability && !@kifer_forced
      begin
        id = KIFER.chosen_ability(self)
        return id if id && KIFER.coded?(id)
      rescue StandardError => e
        KIFER.log("choice ability failed for #{@species.inspect}: #{e.class}: #{e.message}")
      end
    end
    return kifer_ability_id
  end

  alias kifer_set_ability ability= unless method_defined?(:kifer_set_ability)
  def ability=(value)
    kifer_set_ability(value)
    # PIF's fusion screen (raw_ability) and ER-only abilities don't count
    t = value && KIFER::ABILITY_TEXT[@ability]
    ok = KIFER.enabled? && value && GameData::Ability.exists?(value) && !KIFER.raw_ability && !(t && t[:pif] == false)
    @kifer_forced = ok ? true : nil
  end

  # Multitype's Plate type: PIF's type1/type2 read @ability, and ability_id
  # above returns the choice without storing it, so with the mod on @ability
  # stayed nil and a Plate did nothing (Arceus, Arcvoir).
  alias kifer_mt_type1 type1 unless method_defined?(:kifer_mt_type1)
  alias kifer_mt_type2 type2 unless method_defined?(:kifer_mt_type2)
  def type1; return kifer_multitype { kifer_mt_type1 }; end
  def type2; return kifer_multitype { kifer_mt_type2 }; end

  def kifer_multitype
    return yield if @ability == :MULTITYPE || !KIFER.enabled? || !@item.to_s.end_with?("PLATE")
    return yield unless ability_id == :MULTITYPE
    old = @ability
    @ability = :MULTITYPE
    begin
      return yield
    ensure
      @ability = old
    end
  end

  # PIF's adjustHPForWonderGuard only checks self.ability == :WONDERGUARD.
  # With KIF-ER on, check ER's active choice ability and innates so a fusion
  # with Wonder Guard as an innate stays at 1 HP on level-up, and one without
  # Wonder Guard uses normal fused HP.
  alias kifer_adjustHPForWonderGuard adjustHPForWonderGuard unless method_defined?(:kifer_adjustHPForWonderGuard)
  def adjustHPForWonderGuard(stats)
    return KIFER.wonder_guard_hp?(self) ? 1 : stats[:HP] if KIFER.enabled?
    return kifer_adjustHPForWonderGuard(stats)
  end
end

# PIF's triple fusion made from any three Pokémon has its own ability_id, over
# the one above: use the one above, with PIF's as what it falls back to
if defined?(::TripleFusion) && ::TripleFusion.instance_methods(false).include?(:ability_id)
  class ::TripleFusion
    alias kifer_ability_id ability_id
    remove_method :ability_id
  end
end

# Ability Capsule / Secret Capsule while Innates is on: pick another ER choice.
# Innates off (or no ER choices, e.g. Telemauv): KIF's own capsule.
module KIFER
  def self.use_capsule(pkmn, scene)
    list = choice_list(pkmn)
    cur  = choice_index(pkmn)
    two  = respond_to?(:choice2_index) ? choice2_index(pkmn) : nil
    opts = (0...list.length).select { |i| (i != cur || forced?(pkmn)) && i != two && coded?(list[i]) }
    if opts.empty?
      scene.pbDisplay(_INTL("It won't have any effect."))
      return false
    end
    # used up only if the ability changed
    return false unless AbilityScreen.open(pkmn, :capsule) == :saved
    scene.pbHardRefresh if scene.respond_to?(:pbHardRefresh)
    scene.pbDisplay(_INTL("{1}'s Ability changed to {2}!", pkmn.name, ability_name(chosen_ability(pkmn))))
    return true
  end
end

[:ABILITYCAPSULE, :SECRETCAPSULE].each do |item|
  old = ItemHandlers::UseOnPokemon[item]
  next unless old || (defined?(GameData::Item) && GameData::Item.exists?(item))
  ItemHandlers::UseOnPokemon.add(item, proc { |itm, pkmn, scene|
    if KIFER.enabled? && !pkmn.egg? && !KIFER.choice_list(pkmn).empty?
      next KIFER.use_capsule(pkmn, scene)
    end
    next old ? old.call(itm, pkmn, scene) : false
  })
end

# The player's Pokémon never keep a set ability: wild ones (hidden-ability
# maps) and caught ones (static overworld Pokémon) go back to the ER choice.
Events.onWildPokemonCreate += proc { |_sender, e|
  e[0].instance_variable_set(:@kifer_forced, nil) if e[0].is_a?(Pokemon)
}

module PokeBattle_BattleCommon
  alias kifer_pbStorePokemon pbStorePokemon unless method_defined?(:kifer_pbStorePokemon)
  def pbStorePokemon(pkmn)
    pkmn.instance_variable_set(:@kifer_forced, nil) if pkmn.is_a?(Pokemon)
    return kifer_pbStorePokemon(pkmn)
  end
end
