#===============================================================================
# KIF: Elite Redux – types from abilities (PokeRogue Redux style)
#   Aquatic, Metallic, Phantom... give their Pokemon those types, as many as its
#   main ability and innates give (a 3rd, 4th... type), in battle from the
#   start and on the Summary. The entry effect then finds the type already
#   there and does nothing. KIF (000_Core/020_KIF_Types) holds and draws any
#   number of types; this file only says which ones the abilities give.
#   Turboblaze / Teravolt add their type only with Ability versions: Elite
#   Redux. Monster Mash (a type for the foe) is unchanged. The old "Types from
#   abilities" setting is gone; a saved value for it is forgotten at load.
#===============================================================================
module KIFER
  module AbilityTypes
    SETTING = :kifer_ability_types   # 0 = Elite Redux, 1 = PokeRogue Redux

    # abilities that add a type to their own Pokemon (composites too)
    TYPES = { :AQUATIC => :WATER, :WATERBORNE => :WATER, :GROUNDED => :GROUND,
              :HALFDRAKE => :DRAGON, :DRAGONFLY => :DRAGON, :METALLIC => :STEEL,
              :METALLICJAWS => :STEEL, :PHANTOM => :GHOST, :WITCHBROOM => :PSYCHIC,
              :OMINOUSSHROUD => :GHOST, :DAVINCI => :FLYING }
    ER_VERSION_TYPES = { :TURBOBLAZE => :FIRE, :TERAVOLT => :ELECTRIC }

    module_function

    # Always PokeRogue Redux style: there is no setting
    def register_setting
      KIFER.forget_setting(SETTING)
    end

    def refresh_battler(battler)
      return if !battler
      abils = [battler.ability_id] + Array(battler.instance_variable_get(:@innate_ids))   # with a dual 2nd ability (010)
      types = extra_types(abils, [battler.type1, battler.type2])
      battler.kif_extra_types = types.empty? ? nil : types
    rescue StandardError => e
      KIFER.log("ability types failed: #{e.class}: #{e.message}")
    end

    def type_of(ability)
      t = TYPES[ability]
      t ||= ER_VERSION_TYPES[ability] if defined?(KIFER::ERVersions) && KIFER::ERVersions.on? && !dd_wins?(ability)
      return (t && GameData::Type.exists?(t)) ? t : nil
    end

    # Differentiating Duplicates' "This mod wins" runs its own Turboblaze / Teravolt
    def dd_wins?(ability)
      return defined?(::DiffDupes) && DiffDupes.respond_to?(:ability_on?) && DiffDupes.ability_on?(ability)
    end

    # Types the abilities give, besides the base ones
    def extra_types(abilities, base)
      return (abilities.compact.map { |a| type_of(a) }.compact - base).uniq
    end

    def for_pokemon(pkmn)
      return [] if !pkmn || pkmn.egg?
      return extra_types([pkmn.ability_id] + KIFER.battle_innates(pkmn), [pkmn.type1, pkmn.type2])
    rescue StandardError
      return []
    end
  end
end

class PokeBattle_Battler
  alias kifer_at_pbInitPokemon pbInitPokemon unless method_defined?(:kifer_at_pbInitPokemon)
  def pbInitPokemon(pkmn, idxParty)
    kifer_at_pbInitPokemon(pkmn, idxParty)
    KIFER::AbilityTypes.refresh_battler(self)
  end
end

# The Summary, the PC and the other screens draw them with the Pokemon's own
KIF::Types.add_source { |pkmn| KIFER::AbilityTypes.for_pokemon(pkmn) }

begin
  if defined?(::ModSettingsMenu) && ::ModSettingsMenu.respond_to?(:register_enum)
    KIFER::AbilityTypes.register_setting
  else
    $MOD_SETTINGS_PENDING_REGISTRATIONS ||= []
    $MOD_SETTINGS_PENDING_REGISTRATIONS << proc { KIFER::AbilityTypes.register_setting }
  end
rescue StandardError => e
  KIFER.log("Types from abilities setting not registered: #{e.class}: #{e.message}")
end
