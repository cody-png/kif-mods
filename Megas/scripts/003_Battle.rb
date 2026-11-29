#===============================================================================
# Mega Evolution in battle. PIF ships Essentials' Mega code but switches it off
# in pbCanMegaEvolve?; this turns it back on with its own rules, minus the
# Mega Ring (the stone alone is enough).
#===============================================================================
class PokeBattle_Battle
  def pbCanMegaEvolve?(idxBattler)
    battler = @battlers[idxBattler]
    return false if !battler || !battler.hasMega?
    return false if Megas.permanent? && Megas.available(battler.pokemon, :mega)   # Permanent: already Mega from the start
    return false if wildBattle? && opposes?(idxBattler)
    return false if battler.effects[PBEffects::SkyDrop] >= 0
    # KIF-ER's Magic Room stops Mega Evolution; this def replaces its wrapper
    # (Megas loads after it), so ask it here
    return false if defined?(KIFER::MoveFxField) && KIFER::MoveFxField.respond_to?(:magic_room?) && KIFER::MoveFxField.magic_room?(self)
    side  = battler.idxOwnSide
    owner = pbGetOwnerIndexFromBattlerIndex(idxBattler)
    used = @megaEvolution[side][owner]   # -2 once this trainer has Mega Evolved
    return true if used == -1
    # a Manual Primal doesn't use up the Mega, so it can still revert after one
    pk = battler.pokemon
    return used == -2 && !Megas.available(pk, :mega) && Megas.available(pk, :primal) ? true : false
  end

  def megas_mega_done?(side, owner)
    return (@megas_done || {})[[side, owner]] ? true : false
  end

  # Un-ticking the button sets -1: after a Mega it has to stay -2
  [:pbUnregisterMegaEvolution, :pbToggleRegisteredMegaEvolution].each do |m|
    alias_method :"megas_#{m}", m unless method_defined?(:"megas_#{m}")
    define_method(m) do |idxBattler|
      send(:"megas_#{m}", idxBattler)
      side  = @battlers[idxBattler].idxOwnSide
      owner = pbGetOwnerIndexFromBattlerIndex(idxBattler)
      @megaEvolution[side][owner] = -2 if @megaEvolution[side][owner] == -1 && megas_mega_done?(side, owner)
    end
  end
end

# Mega and Primal Pokémon turn back at the end of battle (faint and capture
# already do it); Permanent mode makes the player's holders Mega again after
class PokeBattle_RealBattlePeer
  alias megas_pbOnLeavingBattle pbOnLeavingBattle unless method_defined?(:megas_pbOnLeavingBattle)
  def pbOnLeavingBattle(battle, pkmn, usedInBattle, endBattle = false)
    # Permanent: a Mega or Primal that stays one isn't turned back (that would
    # reset its KIF-ER ability pick); the sync after the battle sorts out the rest
    pkmn.makeUnmega if endBattle && pkmn && Megas.current(pkmn) && !(Megas.permanent? && (pkmn.mega? || pkmn.primal?))
    megas_pbOnLeavingBattle(battle, pkmn, usedInBattle, endBattle)
  end
end

class PokeBattle_Battle
  # Each trainer's party as the mode wants it before anyone is sent out:
  # Permanent, holders Mega; Once per battle, nobody (a save made at the end
  # of a battle can hold a Mega). Wild Pokémon never Mega Evolve.
  alias megas_pbStartBattle pbStartBattle unless method_defined?(:megas_pbStartBattle)
  def pbStartBattle
    Megas.trainer_parties(self, 0).each { |party| Megas.sync(party) }   # player, partner, rentals
    Megas.trainer_parties(self, 1).each { |party| Megas.sync(party) } if trainerBattle?
    return megas_pbStartBattle
  end

  # PIF only resets the player's side (party 0); trainers' Pokémon turn back
  # too, so a reused party never starts a battle already Mega
  alias megas_pbEndOfBattle pbEndOfBattle unless method_defined?(:megas_pbEndOfBattle)
  def pbEndOfBattle
    (pbParty(1) || []).each { |pkmn| pkmn.makeUnmega if pkmn && Megas.current(pkmn) }
    ret = megas_pbEndOfBattle
    Megas.sync($Trainer.party) if Megas.permanent? && $Trainer
    return ret
  end
end

# PIF's pbAfterBattle (after pbEndOfBattle) turns the whole party and the
# partner's back; in Permanent mode the Megas and Primals stay, then the sync
# sorts out who should be one (fainted ones turn back)
alias megas_pbAfterBattle pbAfterBattle unless Object.method_defined?(:megas_pbAfterBattle) || Object.private_method_defined?(:megas_pbAfterBattle)
def pbAfterBattle(*args)
  Megas.keeping = Megas.permanent?
  begin
    ret = megas_pbAfterBattle(*args)
  ensure
    Megas.keeping = false
  end
  Megas.sync($Trainer.party) if Megas.permanent? && $Trainer
  return ret
end

class PokeBattle_Battle

  # Manual Primal: the Mega button reverts Kyogre / Groudon instead. It
  # doesn't use up the trainer's Mega Evolution, before or after a Mega.
  alias megas_pbMegaEvolve pbMegaEvolve unless method_defined?(:megas_pbMegaEvolve)
  def pbMegaEvolve(idxBattler)
    b = @battlers[idxBattler]
    pk = b && b.pokemon
    if pk && !Megas.available(pk, :mega) && Megas.available(pk, :primal)
      side  = b.idxOwnSide
      owner = pbGetOwnerIndexFromBattlerIndex(idxBattler)
      old_abil = b.ability
      Megas.primal_now = true
      begin
        pbPrimalReversion(idxBattler)
      ensure
        Megas.primal_now = false
      end
      b.pbOnAbilityChanged(old_abil) if b.ability != old_abil
      pbCalculatePriority(false, [idxBattler]) if defined?(Settings::RECALCULATE_TURN_ORDER_AFTER_MEGA_EVOLUTION) && Settings::RECALCULATE_TURN_ORDER_AFTER_MEGA_EVOLUTION
      b.pbEffectsOnSwitchIn   # its switch-in ability (Primordial Sea...), as after a Mega Evolution
      if @megaEvolution[side][owner] == idxBattler
        @megaEvolution[side][owner] = megas_mega_done?(side, owner) ? -2 : -1
      end
      return
    end
    ret = megas_pbMegaEvolve(idxBattler)
    if b
      side  = b.idxOwnSide
      owner = pbGetOwnerIndexFromBattlerIndex(idxBattler)
      (@megas_done ||= {})[[side, owner]] = true if @megaEvolution[side][owner] == -2
    end
    return ret
  end
end

module Megas
  # One side's Pokémon split by trainer (one party per trainer, for One per party)
  def self.trainer_parties(battle, side)
    party = battle.pbParty(side) || []
    groups = Hash.new { |h, k| h[k] = [] }
    party.each_with_index { |pk, i| groups[battle.pbGetOwnerIndexFromPartyIndex(side, i)] << pk }
    return groups.values
  end
end

# A stone can't be knocked off, stolen or swapped while it can Mega Evolve its holder,
# also while Mega (PIF's own check only knows a double Mega fusion's head stone)
class PokeBattle_Battler
  alias megas_unlosableItem? unlosableItem? unless method_defined?(:megas_unlosableItem?)
  def unlosableItem?(check_item)
    if check_item && !@effects[PBEffects::Transform] && @pokemon
      sp = Megas.stone_species[check_item]
      return true if sp && (sp == @pokemon.species || (@pokemon.isFusion? && Megas.fusion_halves(@pokemon).include?(sp)))
    end
    return megas_unlosableItem?(check_item)
  end
end

# Permanent mode outside battle: the Summary shows the party as it will battle
# (a stone given or taken, party order changed)
class PokemonSummary_Scene
  alias megas_pbStartScene pbStartScene unless method_defined?(:megas_pbStartScene)
  def pbStartScene(party, partyindex, inbattle = false, *args)
    Megas.sync($Trainer.party) if Megas.permanent? && !inbattle && $Trainer && party.equal?($Trainer.party)
    return megas_pbStartScene(party, partyindex, inbattle, *args)
  end
end

# Mega Evolution message without the Mega Ring (Cody: "Charizard's
# Charizardite X is reacting!"); PIF's text still has the trainer and ring
module Megas
  MEGA_TEXT = "{1}'s {2} is reacting to {3}'s {4}!" unless defined?(MEGA_TEXT)
  # KIF empties its swaps on an F12 reload, so check its list, not a flag of ours
  KIF::TextSwap.add(MEGA_TEXT) { "{1}'s {2} is reacting!" } unless KIF::TextSwap.has?(MEGA_TEXT)
end
