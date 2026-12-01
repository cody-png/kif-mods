#===============================================================================
# QoL Extras - level lock
# Party menu row "Lock level" / "Unlock level". A locked Pokemon gets no Exp
# from battles (Rare Candies, Exp Candies and other items are not touched), so
# it stays at its level. The lock is one plain true on the Pokemon
# (@qolx_lock), so a save loads fine without the mod. Its party panel shows
# KIF's padlock (the Evolution Lock one), beside that one if both are locked.
# Kanto Reloaded's level locking is separate (own data, own menu entry, it
# caps Exp for everything): both can be used together.
#===============================================================================
module QolExtras
  def self.locked?(pkmn)
    return !!(pkmn && pkmn.instance_variable_get(:@qolx_lock))
  end

  # KIF's own padlock spot (EvolutionLock.rb: 130, 64; big icons: over the
  # icon); 14 to the left when the Evolution Lock padlock is there too
  def self.lock_pos(pkmn, text)
    big = defined?(KIF::BigIcons) && KIF::BigIcons.respond_to?(:party_layout?) && KIF::BigIcons.party_layout?(pkmn, text)
    x, y = big ? KIF::BigIcons::PARTY_LOCK_POS : [130, 64]
    x += big ? 14 : -14 if pkmn.respond_to?(:kif_evo_locked?) && pkmn.kif_evo_locked?
    return [x, y]
  end

  def self.toggle_lock(pkmn)
    pkmn.instance_variable_set(:@qolx_lock, locked?(pkmn) ? nil : true)
    return locked?(pkmn)
  end
end

if defined?(KIF::PartyMenu)
  KIF::PartyMenu.add(:qolx_lock, proc { |pkmn| QolExtras.locked?(pkmn) ? "Unlock level" : "Lock level" },
    condition: proc { |pkmn, _idx| QolExtras.on?(:levellock) && !pkmn.egg? },
    handler: proc { |screen, pkmn, _idx|
      if QolExtras.toggle_lock(pkmn)
        screen.pbDisplay("#{pkmn.name} is level locked. It gets no Exp from battles.")
      else
        screen.pbDisplay("#{pkmn.name} can gain Exp again.")
      end
    },
    order: 50)
end

class PokeBattle_Battle
  alias qolx_pbGainExpOne pbGainExpOne unless method_defined?(:qolx_pbGainExpOne)

  def pbGainExpOne(idxParty, *args)
    pkmn = pbParty(0)[idxParty]
    if pkmn && QolExtras.on?(:levellock) && QolExtras.locked?(pkmn)
      pkmn.calc_stats   # the EVs it just got still count
      return
    end
    return qolx_pbGainExpOne(idxParty, *args)
  end
end

# Saved level-cap Exp (kif_banked_exp) would level a locked Pokemon when the cap rises: keep it banked
if defined?(KIF::LevelCap)
  class << KIF::LevelCap
    alias qolx_release release unless method_defined?(:qolx_release)

    def release(pkmn, show)
      return if QolExtras.on?(:levellock) && QolExtras.locked?(pkmn)
      return qolx_release(pkmn, show)
    end
  end
end

class PokemonPartyPanel
  alias qolx_refresh refresh unless method_defined?(:qolx_refresh)

  def refresh
    redraw = @refreshBitmap
    qolx_refresh
    return unless redraw && @pokemon && !@pokemon.egg? && QolExtras.on?(:levellock) && QolExtras.locked?(@pokemon)
    return if @text && @text.length > 0   # "ABLE"/"NOT ABLE" annotations use the panel
    return unless @overlaysprite && !@overlaysprite.disposed? && @overlaysprite.bitmap
    return unless defined?(KIF.draw_evolock_icon)
    KIF.draw_evolock_icon(@overlaysprite.bitmap, *QolExtras.lock_pos(@pokemon, @text))
  end
end
