#===============================================================================
# KIF: Elite Redux – Summary screen: ABILITIES tab (approved mock-up, 2026-10-13)
#   Six tabs: Info, Memo, Skills, ABILITIES (new, purple), Moves, Pokédex.
#   * The tab strip is drawn into each page's background, so the mod uses
#     6-tab copies of PIF's backgrounds, drawn at run time from PIF's own
#     pictures (012_Graphics). PIF's own files are untouched; while the mod is
#     on, the Summary's background sprite shows the mod's copy instead.
#   * Abilities page: ability + 3 innates, like the Moves page lists moves.
#     Dual-ability fusions (010): 2 abilities + all 6 innates in one-line rows.
#     C opens the ability screen (015): read every description and, for your
#     own Pokemon out of battle, change the ability and a fusion's innates.
#   * pbScene: the copy that runs is 053_PIF_Hoenn's contest version; the mod
#     runs its own copy of it with the extra page (guarded below).
#   With Innates Off everything is PIF's.
#===============================================================================
module KIFER
  module SummaryUI
    GFX_DIR = "KIF-ER/Summary"   # name prefix of the drawn pictures (no files)
    # PIF / KIF background -> the mod's 6-tab copy
    MAP = {
      "graphics/pictures/summary/bg_1"          => "bg_1",
      "graphics/pictures/summary/bg_2"          => "bg_2",
      "graphics/pictures/summary/bg_3"          => "bg_3",
      "graphics/pictures/kif/summary_bg_3"      => "kif_bg_3",
      "graphics/pictures/summary/bg_4"          => "bg_5",
      "graphics/pictures/summary/bg_5"          => "bg_6",
      "graphics/pictures/summary/bg_movedetail" => "bg_movedetail"
    }
    VPAGE_OF = { 1 => 1, 2 => 2, 3 => 3, 4 => 5, 5 => 6 }   # PIF page -> tab
    PAGE_OF  = { 1 => 1, 2 => 2, 3 => 3, 5 => 4, 6 => 5 }   # tab -> PIF page
    ROW_YS   = [98, 162, 226, 290]
    LINES_PER_TEXT_PAGE = 9
    SCENE_CRC = 1562955877   # 053_PIF_Hoenn/.../014_Summary.rb (LF) when the copy was made

    # PIF's own picture to show if a drawn one can't be made
    FALLBACK = {
      "bg_4"           => "Graphics/Pictures/Summary/bg_4",
      "bg_abil_detail" => "Graphics/Pictures/Summary/bg_movedetail"
    }

    def self.gfx(name)
      return GFX_DIR + "/" + name
    end

    # Name of the drawn picture for a PIF path or a gfx() name, or nil
    def self.name_of(file)
      key = file.to_s.tr("\\", "/").downcase.sub(/\.png\z/, "")
      return MAP[key] if MAP[key]
      pre = GFX_DIR.downcase + "/"
      return key.start_with?(pre) ? file.to_s[pre.length..-1] : nil
    end

    # The drawn 6-tab Bitmap for `file`, or nil
    def self.picture(file)
      n = name_of(file)
      return n ? KIFER::Gfx.summary(n) : nil
    end

    def self.fallback(file)
      n = name_of(file)
      return file if !n || MAP.key?(file.to_s.tr("\\", "/").downcase.sub(/\.png\z/, ""))
      return FALLBACK[n] || MAP.key(n) || file
    end

    # Words -> lines that fit `width` (bitmap's current font); "\n" = new paragraph
    def self.wrap(bitmap, text, width)
      out = []
      text.to_s.split("\n").each do |para|
        if para.strip.empty?
          out << ""
          next
        end
        line = ""
        para.split(" ").each do |word|
          t = line.empty? ? word : line + " " + word
          if bitmap.text_size(t).width <= width
            line = t
          else
            out << line unless line.empty?
            line = word
          end
        end
        out << line unless line.empty?
      end
      out.pop while out.last == ""
      return out
    end
  end
end

class PokemonSummary_Scene
  INNATES_PURPLE       = Color.new(96, 64, 152)
  INNATES_PURPLE_SHADE = Color.new(200, 184, 232)
  INNATES_GREY         = Color.new(120, 128, 136)
  INNATES_GREY_SHADE   = Color.new(208, 216, 224)
  PANEL_TEXT           = Color.new(64, 64, 64)
  PANEL_TEXT_SHADE     = Color.new(176, 176, 176)

  alias kifer_pbStartScene pbStartScene unless method_defined?(:kifer_pbStartScene)
  def pbStartScene(*args, &block)
    @kifer_tab = KIFER.enabled?
    @kifer_vpage = 1
    kifer_pbStartScene(*args, &block)
  end

  def kifer_tab?
    return @kifer_tab ? true : false
  end

  # Make the background sprite show the 6-tab copies (once per scene)
  def kifer_hook_background
    return if !kifer_tab? || @kifer_bg_hooked
    bg = @sprites && @sprites["background"]
    return unless bg
    bg.define_singleton_method(:setBitmap) do |file, *rest|
      if !respond_to?(:setBitmapDirectly)
        super(file, *rest)
      elsif (bmp = KIFER::SummaryUI.picture(file))
        setBitmapDirectly(KIFER::Gfx::Picture.new(bmp))
      else
        super(KIFER::SummaryUI.fallback(file), *rest)
      end
    end
    @kifer_bg_hooked = true
  rescue StandardError => e
    KIFER.log("Summary background hook failed: #{e.class}: #{e.message}")
  end

  alias kifer_drawPage drawPage unless method_defined?(:kifer_drawPage)
  def drawPage(page)
    kifer_hook_background
    if kifer_tab? && @kifer_vpage == 4 && !@pokemon.egg?
      kifer_draw_abilities_page
      return
    end
    kifer_drawPage(page)
  end

  #-----------------------------------------------------------------------------
  # Page drawing
  #-----------------------------------------------------------------------------
  def kifer_rows
    rows = []
    list = KIFER.choice_list(@pokemon)
    idx = KIFER.choice_index(@pokemon)
    if idx && KIFER.forced?(@pokemon)
      rows << [:ability, @pokemon.ability_id, idx, 0]   # capsule / script ability: n = 0, no "x of y"
    elsif idx
      rows << [:ability, list[idx], idx, list.length]
    elsif @pokemon.ability_id
      rows << [:ability, @pokemon.ability_id, 0, 0]     # no ER choices (Telemauv): PIF's own
    end
    idx2 = KIFER.respond_to?(:choice2_index) ? KIFER.choice2_index(@pokemon) : nil
    rows << [:ability2, list[idx2], idx2, list.length] if idx2
    inn = @pokemon.innates
    inn.each_with_index { |id, i| rows << [:innate, id, i, inn.length] }
    return rows
  end

  def kifer_draw_rows(overlay)
    rows = kifer_rows
    return kifer_draw_rows_compact(overlay, rows) if rows.length > KIFER::SummaryUI::ROW_YS.length
    labels = []
    names = []
    rows.each_with_index do |(kind, id, i, n), r|
      y = KIFER::SummaryUI::ROW_YS[r]
      break unless y
      label = (kind == :ability) ? _INTL("Ability  {1} of {2}", i + 1, n) : _INTL("Innate  {1} of {2}", i + 1, n)
      label = _INTL("Ability") if kind == :ability && n == 0
      coded = KIFER.coded?(id)
      label += _INTL("  (soon)") unless coded
      labels << [label, 256, y - 2, 0, INNATES_PURPLE, INNATES_PURPLE_SHADE]
      names << [KIFER.ability_name(id), 256, y + 22, 0,
                coded ? PANEL_TEXT : INNATES_GREY, coded ? PANEL_TEXT_SHADE : INNATES_GREY_SHADE]
    end
    pbSetSmallFont(overlay)
    pbDrawTextPositions(overlay, labels)
    pbSetSystemFont(overlay)
    pbDrawTextPositions(overlay, names)
    return rows
  end

  # Dual abilities (layout A, 2026-10-13): up to 8 one-line rows,
  # a line under the abilities
  COMPACT_TOP = 96
  COMPACT_H   = 32

  def kifer_draw_rows_compact(overlay, rows)
    panel = Color.new(224, 232, 232)
    line  = Color.new(200, 208, 216)
    dark  = Color.new(64, 64, 64)
    overlay.fill_rect(244, COMPACT_TOP, 242, COMPACT_H * 8 + 2, panel)
    labels = []
    names = []
    n_ab = rows.count { |r| r[0] != :innate }
    rows.first(8).each_with_index do |(kind, id, i, _n), r|
      y = COMPACT_TOP + r * COMPACT_H
      if r > 0
        if r == n_ab
          overlay.fill_rect(244, y - 1, 242, 2, dark)
        else
          overlay.fill_rect(244, y, 242, 1, line)
        end
      end
      label = case kind
              when :ability  then _INTL("Ability 1")
              when :ability2 then _INTL("Ability 2")
              else _INTL("Innate {1}", i + 1)
              end
      coded = KIFER.coded?(id)
      labels << [label, 250, y + 2, 0, INNATES_PURPLE, INNATES_PURPLE_SHADE]
      names << [KIFER.ability_name(id), 346, y, 0,
                coded ? PANEL_TEXT : INNATES_GREY, coded ? PANEL_TEXT_SHADE : INNATES_GREY_SHADE]
    end
    pbSetSmallFont(overlay)
    pbDrawTextPositions(overlay, labels)
    pbSetNarrowFont(overlay)
    pbDrawTextPositions(overlay, names)
    pbSetSystemFont(overlay)
    return rows
  end

  def kifer_draw_abilities_page
    cp = @contestpage
    @contestpage = false
    begin
      kifer_drawPage(3)        # Info panel, sprite, item... (and Skills, cleared below)
    ensure
      @contestpage = cp
    end
    @page = 3
    kifer_hook_background
    @sprites["background"].setBitmap(KIFER::SummaryUI.gfx("bg_4"))
    overlay = @sprites["overlay"].bitmap
    clear = Color.new(0, 0, 0, 0)   # fill_rect, not clear_rect: JoiPlay's engine has no clear_rect (Loopy)
    overlay.fill_rect(0, 0, 220, 50, clear)
    overlay.fill_rect(210, 56, 302, 328, clear)
    base = Color.new(248, 248, 248)
    shadow = Color.new(104, 104, 104)
    pbSetSystemFont(overlay)
    pbDrawTextPositions(overlay, [[_INTL("ABILITIES"), 26, 10, 0, base, shadow]])
    kifer_draw_rows(overlay)
  end

  # C on the Abilities page: 015's screen, read only in battle or for someone
  # else's Pokemon
  def kifer_ability_detail
    KIFER::AbilityScreen.open(@pokemon, @is_player && !@inbattle ? :full : :view)
  end

  #-----------------------------------------------------------------------------
  # pbScene with six tabs (copy of 053_PIF_Hoenn/.../014_Summary.rb pbScene)
  #-----------------------------------------------------------------------------
  alias kifer_pbScene pbScene unless method_defined?(:kifer_pbScene)
  def pbScene
    return kifer_pbScene unless kifer_tab?
    @kifer_vpage = KIFER::SummaryUI::VPAGE_OF[@page] || 1
    @pokemon.play_cry
    loop do
      Graphics.update
      Input.update
      pbUpdate
      dorefresh = false
      v = @kifer_vpage
      if Input.trigger?(Input::ACTION)
        pbSEStop
        @pokemon.play_cry
      elsif Input.trigger?(Input::BACK)
        pbPlayCloseMenuSE
        break
      elsif Input.trigger?(Input::USE)
        if v == 4 && !@pokemon.egg?
          pbPlayDecisionSE
          kifer_ability_detail
          dorefresh = true
        elsif v == 5
          pbPlayDecisionSE
          pbMoveSelection
          dorefresh = true
        elsif v == 6
          pbPlayDecisionSE
          pbRibbonSelection
          dorefresh = true
        elsif !@inbattle
          pbPlayDecisionSE
          dorefresh = pbOptions
        end
      elsif defined?(Input::SPECIAL) && Input.trigger?(Input::SPECIAL)
        if (v == 3 || v == 5) && defined?(ContestSettings) &&
           $game_switches[ContestSettings::CONTEST_INFO_IN_SUMMARY_SWITCH]
          @contestpage = !@contestpage
          pbPlayDecisionSE
          dorefresh = true
        end
      elsif Input.trigger?(Input::UP) && @partyindex > 0
        oldindex = @partyindex
        pbGoToPrevious
        if @partyindex != oldindex
          pbChangePokemon
          @ribbonOffset = 0
          dorefresh = true
        end
      elsif Input.trigger?(Input::DOWN) && @partyindex < @party.length - 1
        oldindex = @partyindex
        pbGoToNext
        if @partyindex != oldindex
          pbChangePokemon
          @ribbonOffset = 0
          dorefresh = true
        end
      elsif Input.trigger?(Input::LEFT) && !@pokemon.egg?
        if v > 1
          @kifer_vpage = v - 1
          pbSEPlay("GUI summary change page")
          @ribbonOffset = 0
          dorefresh = true
        end
      elsif Input.trigger?(Input::RIGHT) && !@pokemon.egg?
        if v < 6
          @kifer_vpage = v + 1
          pbSEPlay("GUI summary change page")
          @ribbonOffset = 0
          dorefresh = true
        end
      end
      kifer_show_vpage if dorefresh
    end
    return @partyindex
  end

  def kifer_show_vpage
    disposeContestStats if respond_to?(:disposeContestStats)
    if @kifer_vpage == 4 && !@pokemon.egg?
      begin
        kifer_draw_abilities_page
        return
      rescue StandardError => e   # an engine without something the page needs (Loopy: JoiPlay crash): log it, show Skills
        KIFER.log("Abilities page failed: #{e.class}: #{e.message}\n  #{(e.backtrace || []).first(8).join("\n  ")}")
        @kifer_vpage = 3
      end
    end
    @kifer_vpage = 1 if @kifer_vpage == 4   # an egg has no Abilities page
    @page = KIFER::SummaryUI::PAGE_OF[@kifer_vpage] || 1
    drawPage(@page)
    # the Pokédex tab opens the Pokédex and drops back to Moves
    @kifer_vpage = KIFER::SummaryUI::VPAGE_OF[@page] || 1
  end
end

# The pbScene copied above is 053_PIF_Hoenn's: note it in the log if that
# file changes (same file with other line endings is not a change)
begin
  f = "Data/Scripts/053_PIF_Hoenn/Contests/Pokemon Contests/014_Summary.rb"
  if File.exist?(f)
    data = File.binread(f).gsub("\r\n", "\n")
    if Zlib.crc32(data) != KIFER::SummaryUI::SCENE_CRC
      KIFER.log("053_PIF_Hoenn's Summary pbScene changed since the Abilities tab was made - re-check 007_SummaryTab.rb")
    end
  end
rescue StandardError
end
