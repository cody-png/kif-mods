#===============================================================================
# QoL Extras - Day Care in the pause menu
# Same rules as the Day Care people (Map012 / Map013 events): leave one
# non-Egg Pokemon (never the last one, never the last able one), take it back
# when the party has room and you can pay (PIF's pbDayCareGetCost), take the
# Egg when the party has room. Everything goes through PIF's own functions
# (pbDayCareDeposit / pbDayCareWithdraw / pbDayCareGenerateEgg), so KIF's
# level cap handling on withdraw still runs.
#===============================================================================
module QolExtras
  def self.daycare_leave
    if $Trainer.party.length <= 1
      pbMessage("You only have one Pokemon.")
      return
    end
    pbChooseNonEggPokemon(1, 3)   # the Day Care man's own picker (it fills variable 1)
    idx = pbGet(1)
    return if idx.nil? || idx < 0
    unless $Trainer.has_other_able_pokemon?(idx)
      pbMessage("You need another Pokemon that can battle.")
      return
    end
    name = $Trainer.party[idx].name
    pbDayCareDeposit(idx)
    pbMessage("#{name} was left at the Day Care.")
  end

  def self.daycare_take(i)
    pk = $PokemonGlobal.daycare[i][0]
    return unless pk
    if $Trainer.party_full?
      pbMessage("Your party is full.")
      return
    end
    cost = pbDayCareGetCost(i)
    if $Trainer.money < cost
      pbMessage("You don't have enough money.")
      return
    end
    grown = pk.level - $PokemonGlobal.daycare[i][1]
    return unless pbConfirmMessage("#{pk.name} grew #{grown} level(s). Take it back for $#{cost}?")
    $Trainer.money -= cost
    pbDayCareWithdraw(i)
    pbMessage("You took #{pk.name} back.")
  end

  def self.daycare_egg
    if $Trainer.party_full?
      pbMessage("Your party is full.")
      return
    end
    pbDayCareGenerateEgg
    $PokemonGlobal.daycareEgg = 0
    $PokemonGlobal.daycareEggSteps = 0
    pbMessage("You received the Egg.")
  end

  def self.daycare_menu(scene)
    scene.pbHideMenu
    loop do
      labels = []
      acts = []
      2.times do |i|
        pk = $PokemonGlobal.daycare[i][0]
        next unless pk
        labels << "Take back #{pk.name} (Lv. #{pk.level}, $#{pbDayCareGetCost(i)})"
        acts << proc { daycare_take(i) }
      end
      if pbDayCareDeposited < 2
        labels << "Leave a Pokemon"
        acts << proc { daycare_leave }
      end
      if pbEggGenerated?
        labels << "Take the Egg"
        acts << proc { daycare_egg }
      end
      labels << "Cancel"
      cmd = pbMessage(pbDayCareDeposited == 0 ? "The Day Care is empty." : "What about the Day Care?", labels, labels.length)
      break if cmd < 0 || cmd >= acts.length
      acts[cmd].call
    end
    return :stay
  end
end

if defined?(KIF::PauseMenu)
  KIF::PauseMenu.add(:qolx_daycare, "Day Care", icon: "menuIcons/POKEMON", order: 50,
    condition: proc { QolExtras.on?(:daycare) },
    handler: proc { |scene|
      if KIF::PauseMenu.restricted?
        scene.pbHideMenu
        pbMessage(_INTL("Can't use that here."))
        next :close
      end
      QolExtras.daycare_menu(scene)
    })
end
