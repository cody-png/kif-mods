#===============================================================================
# QoL Extras - settings (Mod Settings > QoL Extras), each a toggle, On by default
#===============================================================================
module QolExtras
  CATEGORY = "QoL Extras" unless defined?(CATEGORY)
  SETTINGS = {
    :daycare    => [:qolx_daycare,    "Day Care Menu",
                    "Adds Day Care to the pause menu: leave a Pokemon, take it back (same cost as the Day Care lady), take an Egg."],
    :wondertrade => [:qolx_wondertrade, "Wonder Trade Menu",
                    "Adds Wonder Trade to the pause menu. Same tickets and rules as at the Pokemon Center."],
    :expall     => [:qolx_expall,     "Exp. All From Start",
                    "Gives you the Exp. All once, so it works from the start. Turn it off in the Bag as usual."],
    :levellock  => [:qolx_levellock,  "Level Lock",
                    "Party menu: Lock level / Unlock level. A locked Pokemon gets no Exp from battles."]
  } unless defined?(SETTINGS)

  def self.on?(name)
    v = ::ModSettingsMenu.get(SETTINGS[name][0]) if defined?(::ModSettingsMenu)
    return ![0, false].include?(v)   # nil (not registered yet) counts as On, the default
  rescue StandardError
    return true
  end

  def self.register_settings
    SETTINGS.each_value do |key, name, text|
      ::ModSettingsMenu.register(key, :name => name, :type => :toggle, :default => 1,
                                 :category => CATEGORY, :description => text)
    end
  end
end

if defined?(::ModSettingsMenu) && ::ModSettingsMenu.respond_to?(:register)
  QolExtras.register_settings
else
  $MOD_SETTINGS_PENDING_REGISTRATIONS ||= []
  $MOD_SETTINGS_PENDING_REGISTRATIONS << proc { QolExtras.register_settings }
end
