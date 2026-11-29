#===============================================================================
# KIF: Elite Redux – Elite Redux innates and choice abilities for KIF
#   Entry point. Loads the generated data, then scripts/*.rb in name order.
#   Runs once, whether KIF or Mod Manager loads it (mod.json lists it).
#===============================================================================
return if defined?(::KIFER::LOADED)

module KIFER
  LOADED  = true
  LOAD_ERRORS = []   # scripts that failed to load (kit test s_910)
  ROOT    = File.dirname(File.expand_path(__FILE__))
  # version from mod.json, so there is one place to change it
  VERSION = (File.read(File.join(ROOT, "mod.json"))[/"version"\s*:\s*"([^"]+)"/, 1] rescue nil) || "?"
end

# One broken file (data or script) is logged and skipped; the rest still loads
data = %w[er_data er_moves er_text_fixes er_stats].map { |n| File.join(KIFER::ROOT, "data", "#{n}.rb") }
(data + Dir[File.join(KIFER::ROOT, "scripts", "*.rb")].sort).each do |f|
  begin
    load f
  rescue ScriptError, StandardError => e
    KIFER::LOAD_ERRORS << "#{File.basename(f)}: #{e.class}: #{e.message.lines.first.to_s.strip}"
  end
end
KIFER::LOAD_ERRORS.each { |m| KIFER.log("not loaded: #{m}") } if KIFER.respond_to?(:log)
# Healing moves don't heal a bleeding Pokemon (031): every healing move class,
# including the ones later scripts define
KIFER::Statuses.hook_heal_moves if defined?(KIFER::Statuses)
# Wrap all move classes (including 070-075) for per-target Mold Breaker
KIFER::TerrainEnrage.wrap_all_moves if defined?(KIFER::TerrainEnrage) && KIFER::TerrainEnrage.respond_to?(:wrap_all_moves)
KIFER.log("KIF: Elite Redux #{KIFER::VERSION} loaded (#{defined?(KIFER::SPECIES_DATA) ? KIFER::SPECIES_DATA.length : 0} species)") if KIFER.respond_to?(:log)
