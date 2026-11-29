#===============================================================================
# Differentiating Duplicates - entry point
#   Loads scripts/*.rb in name order. Runs once.
#===============================================================================
# Skip only if already loaded in THIS script session (an F12 soft reset reloads
# PokeBattle_Battler and clears :dd_pbInitEffects, so the mod reloads cleanly).
return if defined?(::PokeBattle_Battler) && ::PokeBattle_Battler.method_defined?(:dd_pbInitEffects)

module DiffDupes
  LOADED  = true unless const_defined?(:LOADED, false)
  ROOT    = File.dirname(File.expand_path(__FILE__)) unless const_defined?(:ROOT, false)
  VERSION = (File.read(File.join(ROOT, "mod.json"))[/"version"\s*:\s*"([^"]+)"/, 1] rescue nil) || "?" unless const_defined?(:VERSION, false)
  if const_defined?(:HOOKS, false)
    HOOKS.clear
    @hooks_installed = false
    @kifer_setting_done = false
    @kifer_yield_done = false
    @kifer_patched = false
  end
end

# One broken file is logged and skipped; the rest of the mod still loads
Dir[File.join(DiffDupes::ROOT, "scripts", "*.rb")].sort.each do |f|
  next if File.basename(f) == "030_Ability_Text.rb"   # 0.5.0 file, now 030_Texts.rb (left by an unzip over an old copy)
  begin
    load f
  rescue ScriptError, StandardError => e
    DiffDupes.log("#{File.basename(f)} not loaded: #{e.class}: #{e.message.lines.first.to_s.strip}") if DiffDupes.respond_to?(:log)
  end
end
DiffDupes.log("Differentiating Duplicates #{DiffDupes::VERSION} loaded") if DiffDupes.respond_to?(:log)
