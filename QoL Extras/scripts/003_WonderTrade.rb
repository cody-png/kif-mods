#===============================================================================
# QoL Extras - Wonder Trade in the pause menu
# Calls PIF's pbWonderTrade the way the Wonder Trade building does (Map129,
# the "EV015" attendant): pbWonderTrade(1, [], [], premium), same tickets
# (variable 111 Premium, variable 248 Standard, switch 252 = unlimited
# Standard pass), same Autosave and trade counter (variable 164). The only
# difference: no Gym badge is needed to open it, because nothing else gates a
# Wonder Trade except the tickets.
#===============================================================================
module QolExtras
  WT_PREMIUM = 111 unless defined?(WT_PREMIUM)
  WT_STANDARD = 248 unless defined?(WT_STANDARD)
  WT_PASS = 252 unless defined?(WT_PASS)
  WT_COUNT = 164 unless defined?(WT_COUNT)
  WT_MIN_BST = 120 unless defined?(WT_MIN_BST)

  def self.wondertrade_menu(scene)
    scene.pbHideMenu
    premium_ok = pbGet(WT_PREMIUM) > 0
    standard_ok = pbGet(WT_STANDARD) > 0 || $game_switches[WT_PASS]
    unless premium_ok || standard_ok
      pbMessage("You have no Wonder Trade tickets.")
      return :stay
    end
    premium = premium_ok
    if premium_ok && standard_ok
      cmd = pbMessage("Which type of Wonder Trade would you like to make?", ["Premium", "Standard", "Cancel"], 3)
      return :stay if cmd < 0 || cmd > 1
      premium = (cmd == 0)
    end
    return :stay unless pbConfirmMessage("This will save the game automatically. Is this OK?")
    $game_variables[WT_MIN_BST] = 25 * $Trainer.badge_count
    ticket = premium ? WT_PREMIUM : WT_STANDARD
    before = pbGet(ticket)
    pbWonderTrade(1, [], [], premium)
    if pbGet(ticket) < before   # a ticket is only used up by a real trade
      $game_variables[WT_COUNT] += 1
      Kernel.Autosave
    end
    return :stay
  end
end

if defined?(KIF::PauseMenu)
  KIF::PauseMenu.add(:qolx_wondertrade, "Wonder Trade", icon: "menuIcons/POKEMON", order: 60,
    condition: proc { QolExtras.on?(:wondertrade) },
    handler: proc { |scene|
      if KIF::PauseMenu.restricted?
        scene.pbHideMenu
        pbMessage(_INTL("Can't use that here."))
        next :close
      end
      QolExtras.wondertrade_menu(scene)
    })
end
