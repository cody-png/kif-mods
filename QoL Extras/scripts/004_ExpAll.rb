#===============================================================================
# QoL Extras - Exp. All from the start
# PIF's battle code (pbGainExp) checks the bag for the real EXPALL item, and
# the Bag toggles it to EXPALLOFF to turn it off. So the real item is given
# once: not when the bag already holds EXPALL or EXPALLOFF (the player's own
# on/off choice stays), and never again after it was given or found (the flag
# is one plain true on $PokemonGlobal, so saves load fine without the mod).
#===============================================================================
module QolExtras
  def self.has_expall?
    return $PokemonBag.pbHasItem?(:EXPALL) || $PokemonBag.pbHasItem?(:EXPALLOFF)
  end

  def self.give_expall
    return unless on?(:expall) && $PokemonBag && $PokemonGlobal
    return if $PokemonGlobal.instance_variable_get(:@qolx_expall_given)
    return unless GameData::Item.exists?(:EXPALL)
    # the flag is set only once the player has one (a failed store tries again)
    $PokemonGlobal.instance_variable_set(:@qolx_expall_given, true) if has_expall? || $PokemonBag.pbStoreItem(:EXPALL, 1)
  end
end

# The fusion NPC in Map213 also hands out an Exp. All: not a second one, and not an
# Off one turned back On. (Skipped when the randomizer swaps given items.)
alias qolx_pbReceiveItem pbReceiveItem unless defined?(qolx_pbReceiveItem)

def pbReceiveItem(item, *args)
  if QolExtras.on?(:expall) && $PokemonBag && GameData::Item.exists?(item) && GameData::Item.get(item).id == :EXPALL &&
     !($game_switches && defined?(SWITCH_RANDOM_GIVEN_ITEMS) && $game_switches[SWITCH_RANDOM_GIVEN_ITEMS]) && QolExtras.has_expall?
    pbMessage("You already have the Exp. All.")
    return true
  end
  return qolx_pbReceiveItem(item, *args)
end

QolExtras::EXPALL_EVENT = proc { |*_args| QolExtras.give_expall } unless defined?(QolExtras::EXPALL_EVENT)
Events.onMapSceneChange += QolExtras::EXPALL_EVENT   # + ignores a proc it already holds
