#===============================================================================
# QoL Extras - entry point
#   Loads scripts/*.rb in name order. Safe to load again (F12 soft reset runs
#   every script again): constants are set once, every hook re-applies its def
#   behind a guarded alias.
#===============================================================================
module QolExtras
  ROOT    = File.dirname(File.expand_path(__FILE__)) unless defined?(ROOT)
  VERSION = ((File.read(File.join(ROOT, "mod.json"))[/"version"\s*:\s*"([^"]+)"/, 1] rescue nil) || "?") unless defined?(VERSION)

  def self.log(msg)
    KIF.log("[QoL Extras] #{msg}") if defined?(KIF) && KIF.respond_to?(:log)
  end
end

# One broken file is logged and skipped; the rest of the mod still loads
Dir[File.join(QolExtras::ROOT, "scripts", "*.rb")].sort.each do |f|
  begin
    load f
  rescue ScriptError, StandardError => e
    QolExtras.log("#{File.basename(f)} not loaded: #{e.class}: #{e.message.lines.first.to_s.strip}")
  end
end
QolExtras.log("QoL Extras #{QolExtras::VERSION} loaded")
