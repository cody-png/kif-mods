#===============================================================================
# KIF: Elite Redux - the one screen for abilities and innates
#   KIFER::AbilityScreen.open(pkmn, mode) -> :saved, :same (Done, no change)
#   or nil (left without saving)
#     :full     Summary (your own Pokemon, out of battle) and after fusing
#     :capsule  Ability / Secret Capsule: only the ability can change
#     :view     in battle or someone else's Pokemon: read only
#   Right: the choices and the innates. Left: the highlighted one's full text,
#   then "With this set" (083_Ability_Combo) for what is ticked right now.
#   Everything is read from a copy of the Pokemon; Done writes only the parts
#   that were changed. Its own viewport, so it works over any screen.
#===============================================================================
module KIFER
  class AbilityScreen
    PANEL_X0, PANEL_Y0, PANEL_X1, PANEL_Y1 = 246, 62, 504, 380
    BOTTOM = PANEL_Y1 - 40                  # the list ends above "more below"
    ROW_H = { :head => 24, :sub => 21 }.freeze   # other rows: 28
    WRAP_W = 224
    TEXT_TOP = 108
    SET_BOTTOM = 338   # a line's letters reach a few pixels under it; the hints start at 345

    WHITE  = Color.new(248, 248, 248)
    DARK   = Color.new(64, 64, 72)
    MARK   = Color.new(80, 80, 88)
    LOCKED = Color.new(152, 160, 168)
    GREEN  = Color.new(72, 168, 88)
    ORANGE = Color.new(248, 120, 32)

    DIGITS = [%w[.#. ##. .#. .#. ###], %w[### ..# ### #.. ###]].freeze   # mark 1, mark 2

    attr_reader :items, :sel, :page, :marks, :slots, :want, :hit, :mode

    def self.open(pkmn, mode = :full)
      return nil if !pkmn || pkmn.egg?
      screen = new(pkmn, mode)
      return screen.empty? ? nil : screen.run
    rescue StandardError => e
      KIFER.log("Ability screen failed: #{e.class}: #{e.message}\n  #{(e.backtrace || []).first(8).join("\n  ")}")
      return nil
    end

    def initialize(pkmn, mode = :full)
      @pkmn = pkmn
      @mode = mode
      @copy = fresh_copy
      read_abilities
      read_innates
      build_items
      # the cursor starts on the ability in use
      @sel = @items.index { |r| r[0] == :ability && r[1] == @marks[0] } || next_row(-1, 1) || 0
      @scroll = 0
      @page = 0
      @hit = []
    end

    def empty?
      return @items.none? { |r| [:ability, :tick, :fixed].include?(r[0]) }
    end

    #---------------------------------------------------------------------------
    # Reading (never from the Pokemon itself: asking for innates rolls a pick)
    #---------------------------------------------------------------------------
    # (clone, not Marshal: KIF's mod protection counts Marshal.load against a
    # mod. Reading only ever assigns on the copy.)
    def fresh_copy
      return @pkmn.clone
    end

    def read_abilities
      @list = KIFER.choice_list(@copy)
      @dual = !@list.empty? && KIFER.dual?(@copy)
      @forced = !@list.empty? && KIFER.forced?(@copy)
      @set_id = @forced ? @copy.ability_id : nil
      @start = []
      if !@list.empty?
        @start << (@forced ? :set : KIFER.choice_index(@copy))
        @start << KIFER.choice2_index(@copy) if @dual
      end
      @marks = @start.dup
    end

    def read_innates
      @slots = nil      # ticked pool slots; nil: the innates can't be changed
      @fixed = []
      pool = innate_pool
      shown = pool && shown_pool(pool)
      if shown && @mode != :capsule
        @pool = pool
        @shown = shown
        @want = [3, pool.length].min
        @start_slots = ticked_slots
        @slots = @start_slots.dup
      else
        @fixed = fresh_copy.innates
      end
    end

    # A fusion's 6 (a triple fusion's 9), when 3 of them are picked
    def innate_pool
      return nil if !KIFER.picks_innates?(@copy) || KIFER.dual?(@copy)
      pool = KIFER.fusion_pool(*KIFER.parts(@copy))
      return pool.empty? ? nil : pool
    end

    def head_innates
      return KIFER.species_innates(@copy.get_head_species.id).length
    end

    # What each pool place gives this Pokemon (another mod's kit can swap a
    # Mega half's innates); nil: the kit fixes them, so there is nothing to pick
    def shown_pool(pool)
      return pool unless KIFER.kit_for(fresh_copy)
      return nil if KIFER.triple?(@copy)
      n = head_innates
      halves = [(0...n).to_a, (n...pool.length).to_a]
      got = halves.map do |places|
        next [] if places.empty?
        c = fresh_copy
        c.instance_variable_set(:@kifer_picked, pool.values_at(*places))
        c.instance_variable_set(:@kifer_picked_at, places)
        KIFER.pokemon_innates(c)
      end
      return nil if got[0].length + got[1].length != pool.length
      return nil if got[0] == got[1] && pool[0...n] != pool[n..-1]
      return got[0] + got[1]
    end

    # The stored places while they still hold the picks, else matched by name
    def ticked_slots
      c = fresh_copy
      c.innates   # rolls a pick on the copy if none is stored
      return (KIFER.picked_at(c) || []).compact.uniq
    end

    #---------------------------------------------------------------------------
    # The list
    #---------------------------------------------------------------------------
    def build_items
      @items = []
      parts = KIFER.parts(@copy)
      names = parts.length > 1 ? parts.map { |sp| GameData::Species.get(sp).name.upcase } : nil
      if names && names.length == 2
        names = [_INTL("{1} ({2})", names[0], _INTL("head")), _INTL("{1} ({2})", names[1], _INTL("body"))]
      end
      if !@list.empty?
        title = if @mode == :view then _INTL("ABILITY")
                elsif !@dual then _INTL("ABILITY - pick 1")
                elsif @mode == :capsule then _INTL("ABILITY 1 - pick 1")
                else _INTL("ABILITY - pick 2")
                end
        @items << [:head, title]
        @items << [:ability, :set] if @forced
        starts = part_starts(parts) { |sp| KIFER.choices_of(sp) }
        @list.length.times do |i|
          group(names, i, starts)
          @items << [:ability, i]
        end
      end
      if @slots
        @items << [:head, @mode == :view ? _INTL("INNATES") : _INTL("INNATES - pick {1}", @want), :count]
        starts = part_starts(parts) { |sp| KIFER.species_innates(sp) }
        @pool.length.times do |k|
          group(names, k, starts)
          @items << [:tick, k]
        end
      elsif !@fixed.empty?
        locked = @mode == :capsule && innate_pool
        @items << [:head, locked ? _INTL("INNATES - locked") : _INTL("INNATES - always on")]
        # a dual fusion's innates are its head's, then its body's
        grouped = names && KIFER.dual?(@copy) &&
                  @fixed.length == KIFER.fusion_pool(@copy.get_head_species.id, @copy.get_body_species.id).length
        starts = part_starts(parts) { |sp| KIFER.species_innates(sp) }
        @fixed.each_with_index do |id, k|
          group(names, k, starts) if grouped
          @items << [:fixed, id]
        end
      end
      @items << [:done] if @mode != :view
    end

    # where each part's entries start in the list (nil: it has none)
    def part_starts(parts)
      at = 0
      return parts.map do |sp|
        n = yield(sp).length
        at += n
        n > 0 ? at - n : nil
      end
    end

    # the "SPECIES (head)" / "SPECIES (body)" line before a part's first entry
    # (a triple fusion's: just "SPECIES")
    def group(names, i, starts)
      return unless names && (part = starts.index(i))
      @items << [:sub, names[part]]
    end

    def selectable?(i)
      return ![:head, :sub].include?(@items[i][0])
    end

    def next_row(from, step)
      i = from
      @items.length.times do
        i = (i + step) % @items.length
        return i if selectable?(i)
      end
      return nil
    end

    def ability_at(key)
      return nil if key.nil?
      return key == :set ? @set_id : @list[key]
    end

    def row_ability(row)
      case row[0]
      when :ability then return ability_at(row[1])
      when :tick    then return @shown[row[1]]
      when :fixed   then return row[1]
      end
      return nil
    end

    def chosen_ids
      return @marks.map { |k| ability_at(k) }.compact
    end

    def innate_ids
      return @slots ? @slots.sort.map { |k| @shown[k] } : @fixed
    end

    #---------------------------------------------------------------------------
    # Input
    #---------------------------------------------------------------------------
    def run
      @done = nil
      make_sprites
      keep_visible
      draw
      loop do
        Graphics.update
        Input.update
        mouse
        if Input.trigger?(Input::BACK)
          pbPlayCloseMenuSE
          return nil
        elsif Input.trigger?(Input::UP)
          move(-1)
        elsif Input.trigger?(Input::DOWN)
          move(1)
        elsif Input.trigger?(Input::LEFT)
          turn(-1)
        elsif Input.trigger?(Input::RIGHT)
          turn(1)
        elsif Input.trigger?(Input::USE)
          use
          return @done if @done
        end
      end
    ensure
      dispose
      Input.update   # as pbMessage: the closing key isn't the caller's too
    end

    def move(step)
      @sel = next_row(@sel, step) || @sel
      @page = 0
      pbPlayCursorSE
      keep_visible
      draw
    end

    # description pages, then the "With this set" pages
    def turn(step)
      return false if !row_ability(@items[@sel])
      old = @page
      @page = [@page + step, 0].max
      draw
      return false if @page == old
      pbPlayCursorSE
      return true
    end

    def use
      row = @items[@sel]
      case row[0]
      when :ability then pick_ability(row[1])
      when :tick    then tick(row[1])
      when :done    then finish
      end
      draw unless @done
    end

    def tick(k)
      return pbPlayBuzzerSE if @mode == :view
      if @slots.include?(k)
        pbPlayCursorSE
        @slots.delete(k)
      else
        pbPlayDecisionSE
        @slots << k
      end
    end

    def pick_ability(k)
      return pbPlayBuzzerSE if @mode == :view
      if @mode == :capsule
        # Ability 2 stays put; a choice the game doesn't have can't be taken
        return pbPlayBuzzerSE unless k == @start[0] || (k != @start[1] && KIFER.coded?(@list[k]))
        @marks[0] = k
      elsif !@dual
        @marks[0] = k
      elsif (at = @marks.index(k))
        @marks[at] = nil
      else
        # a set ability is only ever Ability 1: what holds 1 moves to a free 2
        @marks.reverse! if k == :set && !@marks[1]
        at = k == :set ? (@marks[0] ? nil : 0) : @marks.index(nil)
        if !at
          pbPlayBuzzerSE
          return say(_INTL("Untick one first."))
        end
        @marks[at] = k
      end
      pbPlayDecisionSE
    end

    def finish
      missing = []
      missing << _INTL("Pick 2 abilities.") if @marks.include?(nil)
      missing << _INTL("Pick {1} innates.", @want) if @slots && @slots.length != @want
      if !missing.empty?
        pbPlayBuzzerSE
        return say(missing.join(" "))
      end
      pbPlayDecisionSE
      @done = save ? :saved : :same
    end

    # Writes what was changed and nothing else; true if anything was written
    def save
      wrote = false
      if @slots && @slots.sort != @start_slots.sort
        places = @slots.sort
        @pkmn.kifer_pick = places.map { |k| @pool[k] }
        @pkmn.instance_variable_set(:@kifer_picked_at, places)   # each pick's half
        KIFER.refresh_hp(@pkmn)
        wrote = true
      end
      a, b = @marks
      was = @start[0]
      changed = @marks != @start
      changed = false if @mode == :capsule && ability_at(a) == ability_at(was)
      return wrote unless changed
      # a set ability stays while Ability 2 takes the choice hidden under it:
      # move that hidden choice aside, or Ability 2 would be refused
      if a == :set && b == KIFER.choice_index(@pkmn)
        spare = (0...@list.length).find { |i| i != b }
        @pkmn.instance_variable_set(:@kifer_choice, spare)
        @pkmn.instance_variable_set(:@kifer_choice_id, @list[spare])
        @pkmn.instance_variable_set(:@kifer_choice_fused, @pkmn.isFusion? ? true : false)
      end
      KIFER.store_choice2(@pkmn, b) if @dual
      KIFER.set_choice(@pkmn, a) if a != was      # also clears a set ability
      KIFER.store_choice2(@pkmn, b) if @dual      # set_choice swaps when it meets Ability 2
      KIFER.refresh_hp(@pkmn)
      return true
    end

    # KIF's mouse (and taps): point at a row, click the left side for its next page
    def mouse
      return unless defined?(KIF::Mouse) && KIF::Mouse.respond_to?(:over_rect?) &&
                    KIF::Mouse.on && (KIF::Mouse.moved || KIF::Mouse.left)
      row = @hit.find { |_i, x, y, w, h| KIF::Mouse.over_rect?(x, y, w, h, @viewport) }
      if row
        return if row[0] == @sel
        @sel = row[0]
        @page = 0
        draw
      elsif KIF::Mouse.left
        KIF::Mouse.swallow!   # a click beside the rows doesn't pick
        turn(1) || turn(-@page) if KIF::Mouse.over_rect?(0, 60, PANEL_X0 - 4, 324, @viewport)
      end
    end

    # A message above this screen
    def say(text)
      window = pbCreateMessageWindow(@viewport)
      window.z = 10
      # some message frames are see-through: nothing of the list under it
      overlay.fill_rect(window.x, window.y, window.width, window.height, DARK) if @overlay
      pbMessageDisplay(window, text)
      pbDisposeMessageWindow(window)
      Input.update
    end

    #---------------------------------------------------------------------------
    # Drawing
    #---------------------------------------------------------------------------
    def make_sprites
      @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
      @viewport.z = 99999   # the Summary, party and fusion screens' own; made later, so on top
      @back_bitmap = Bitmap.new(Graphics.width, Graphics.height)
      @back_bitmap.fill_rect(0, 0, Graphics.width, Graphics.height, Color.new(0, 0, 0))
      src = KIFER::Gfx.summary("bg_abil_detail")   # cached: copied, never disposed here
      own = src ? nil : Bitmap.new(KIFER::SummaryUI::FALLBACK["bg_abil_detail"])
      src ||= own
      @back_bitmap.blt(0, 0, src, Rect.new(0, 0, src.width, src.height))
      own.dispose if own
      @back = Sprite.new(@viewport)
      @back.bitmap = @back_bitmap
      @overlay = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
      @overlay.z = 1
    end

    def dispose
      @overlay.dispose if @overlay
      @back.dispose if @back
      @back_bitmap.dispose if @back_bitmap
      @viewport.dispose if @viewport
      @overlay = @back = @back_bitmap = @viewport = nil
    end

    def overlay
      return @overlay.bitmap
    end

    def row_h(i)
      return ROW_H[@items[i][0]] || 28
    end

    # scrolls so the cursor row and the headings above it are on screen
    def keep_visible
      return if @items[@sel][0] == :done
      top = @sel
      top -= 1 while top > 0 && !selectable?(top - 1)
      @scroll = top if top < @scroll
      @scroll += 1 while (@scroll..@sel).sum { |i| row_h(i) } > BOTTOM - PANEL_Y0 - 4
    end

    def draw
      o = overlay
      o.clear
      pbSetSystemFont(o)
      pbDrawTextPositions(o, [[_INTL("ABILITIES"), 26, 10, 0, WHITE, Color.new(104, 104, 104)]])
      draw_list(o)
      draw_left(o)
      pbSetSystemFont(o)
    end

    def text(o, str, x, y, base = PokemonSummary_Scene::PANEL_TEXT, shade = PokemonSummary_Scene::PANEL_TEXT_SHADE)
      pbDrawTextPositions(o, [[str, x, y, 0, base, shade]])
    end

    # Text centred in a box with KIF's pixel font (KIF::PixelFont, the KIF
    # Settings screen's text: crisp, and placed by its real height); older KIF:
    # the engine's text. font: :title / :row / :text; align 0 left, 1 right, 2 centre
    def px(b, x, y, w, h, str, base, shade, font, align = 0)
      str = str.to_s
      if defined?(KIF::PixelFont) && KIF::PixelFont.respond_to?(:draw) && KIF::PixelFont.const_defined?(:TEXT)
        f = { :title => KIF::PixelFont::TITLE, :row => KIF::PixelFont::ROW }[font] || KIF::PixelFont::TEXT
        sw = KIF::PixelFont.width(f, str)
        tx = align == 1 ? x + w - sw : (align == 2 ? x + (w - sw) / 2 : x)
        # centre the capitals (glyph "A"), not the font's line height
        cap = KIF::PixelFont.glyph(KIF::PixelFont.data(f), "A") rescue nil
        ty = cap ? y + (h - cap[4]) / 2 - cap[2] : y + (h - KIF::PixelFont.height(f)) / 2
        [[2, 0], [0, 2], [2, 2]].each { |dx, dy| KIF::PixelFont.draw(b, tx + dx, ty + dy, str, f, shade) }
        KIF::PixelFont.draw(b, tx, ty, str, f, base)
        return
      end
      font == :row ? pbSetNarrowFont(b) : (font == :title ? pbSetSystemFont(b) : pbSetSmallFont(b))
      ax = align == 1 ? x + w : (align == 2 ? x + w / 2 : x)
      pbDrawTextPositions(b, [[str, ax, y + (h - 26) / 2, align, base, shade]])
      pbSetSystemFont(b)
    end

    def frame(o, x, y, w, h)
      o.fill_rect(x, y, w, 3, ORANGE)
      o.fill_rect(x, y + h - 3, w, 3, ORANGE)
      o.fill_rect(x, y, 3, h, ORANGE)
      o.fill_rect(x + w - 3, y, 3, h, ORANGE)
    end

    def draw_list(o)
      x0, y0, x1, y1 = PANEL_X0, PANEL_Y0, PANEL_X1, PANEL_Y1
      o.fill_rect(x0 - 2, y0 - 2, x1 - x0 + 5, y1 - y0 + 5, DARK)
      o.fill_rect(x0, y0, x1 - x0 + 1, y1 - y0 + 1, Color.new(224, 232, 232))
      purple = PokemonSummary_Scene::INNATES_PURPLE
      lilac = PokemonSummary_Scene::INNATES_PURPLE_SHADE
      @hit = []
      y = y0 + 4
      below = false
      @items.each_with_index do |row, i|
        next if i < @scroll || row[0] == :done
        h = row_h(i)
        # a heading only together with the first row under it
        last = (i...@items.length).find { |j| ![:head, :sub].include?(@items[j][0]) } || i
        if y + (i..last).sum { |j| row_h(j) } > BOTTOM
          below = true
          break
        end
        case row[0]
        when :head
          o.fill_rect(x0, y, x1 - x0 + 1, 22, Color.new(112, 72, 200))
          str = row[1]
          str += "   (#{@slots.length}/#{@want})" if row[2] == :count
          px(o, x0 + 8, y, x1 - x0 - 16, 22, str, WHITE, Color.new(72, 40, 136), :text)
        when :sub
          px(o, x0 + 8, y, x1 - x0 - 16, 20, row[1], purple, lilac, :text)
        else
          frame(o, x0 + 3, y, x1 - x0 - 5, 28) if i == @sel
          draw_mark(o, row, x0 + 12, y + 7)
          id = row_ability(row)
          name = KIFER.ability_name(id)
          name = _INTL("{1} (set)", name) if row == [:ability, :set]
          coded = KIFER.coded?(id)
          px(o, x0 + 34, y + 3, x1 - x0 - 42, 22, name,
             coded ? PokemonSummary_Scene::PANEL_TEXT : PokemonSummary_Scene::INNATES_GREY,
             coded ? PokemonSummary_Scene::PANEL_TEXT_SHADE : PokemonSummary_Scene::INNATES_GREY_SHADE, :row)
          @hit << [i, x0 + 3, y, x1 - x0 - 5, 28]
        end
        y += h
      end
      if below
        px(o, x0 + 8, BOTTOM - 2, x1 - x0 - 16, 12, _INTL("more below"),
           PokemonSummary_Scene::INNATES_GREY, PokemonSummary_Scene::INNATES_GREY_SHADE, :text, 2)
      end
      draw_done(o) if @items.last && @items.last[0] == :done
    end

    # round marks: abilities (a dual fusion's say 1 or 2); boxes: innates
    def draw_mark(o, row, bx, by)
      if row[0] == :ability
        o.fill_rect(bx + 3, by, 9, 15, MARK)
        o.fill_rect(bx, by + 3, 15, 9, MARK)
        o.fill_rect(bx + 1, by + 1, 13, 13, MARK)
        o.fill_rect(bx + 4, by + 2, 7, 11, WHITE)
        o.fill_rect(bx + 2, by + 4, 11, 7, WHITE)
        at = @marks.index(row[1])
        return unless at
        locked = @mode == :view || (@mode == :capsule && at == 1)
        colour = locked ? LOCKED : GREEN
        if @dual
          o.fill_rect(bx + 4, by + 2, 7, 11, colour)
          o.fill_rect(bx + 2, by + 4, 11, 7, colour)
          DIGITS[at].each_with_index do |line, dy|
            3.times { |dx| o.fill_rect(bx + 4 + dx * 2, by + 2 + dy * 2, 2, 2, WHITE) if line[dx] == "#" }
          end
        else
          o.fill_rect(bx + 5, by + 5, 5, 5, colour)
        end
      else
        locked = row[0] == :fixed || @mode == :view
        o.fill_rect(bx, by, 15, 15, locked ? LOCKED : MARK)
        o.fill_rect(bx + 2, by + 2, 11, 11, WHITE)
        on = row[0] == :fixed || @slots.include?(row[1])
        o.fill_rect(bx + 3, by + 3, 9, 9, locked ? LOCKED : GREEN) if on
      end
    end

    # green with the right number ticked, grey under, red over
    def draw_done(o)
      x0, x1, dy = PANEL_X0, PANEL_X1, PANEL_Y1 - 28
      over = @slots && @slots.length > @want
      full = !@marks.include?(nil) && (!@slots || @slots.length == @want)
      o.fill_rect(x0 + 60, dy, x1 - x0 - 119, 26, DARK)
      o.fill_rect(x0 + 62, dy + 2, x1 - x0 - 123, 22,
                  over ? Color.new(208, 64, 56) : (full ? GREEN : Color.new(176, 184, 192)))
      frame(o, x0 + 57, dy - 3, x1 - x0 - 113, 32) if @items[@sel][0] == :done
      px(o, x0 + 62, dy + 2, x1 - x0 - 123, 22, _INTL("Done"), WHITE,
         over ? Color.new(120, 32, 24) : (full ? Color.new(40, 96, 48) : Color.new(120, 128, 136)), :text, 2)
      @hit << [@items.length - 1, x0 + 57, dy - 3, x1 - x0 - 113, 32]
    end

    def draw_left(o)
      row = @items[@sel]
      id = row_ability(row)
      more = nil
      if id
        pbSetSystemFont(o)
        text(o, KIFER.ability_name(id), 8, 68)
        pbSetNarrowFont(o)
        per = KIFER::SummaryUI::LINES_PER_TEXT_PAGE
        desc = KIFER::SummaryUI.wrap(o, KIFER.ability_full_text(id), WRAP_W).each_slice(per).to_a
        desc = [[]] if desc.empty?
        if @page < desc.length
          desc[@page].each_with_index { |l, i| text(o, l, 8, TEXT_TOP + i * 26) }
          more = @page + 1 < desc.length ? _INTL("< >: more") : _INTL("< >: With this set")
        else
          pages = set_pages(o, id)
          @page = [@page, desc.length + pages.length - 1].min
          draw_set_page(o, pages[@page - desc.length])
          more = @page + 1 < desc.length + pages.length ? _INTL("< >: more") : _INTL("< >: Description")
        end
      else
        draw_summary(o)
      end
      keys = if @mode == :view || row[0] == :fixed then []
             elsif row[0] == :ability then [_INTL("C: pick")]
             elsif row[0] == :tick then [_INTL("C: tick")]
             else [_INTL("C: save")]
             end
      keys << _INTL("X: back")
      grey = PokemonSummary_Scene::INNATES_GREY
      shade = PokemonSummary_Scene::INNATES_GREY_SHADE
      px(o, 8, 345, 230, 18, more, grey, shade, :text) if more
      px(o, 8, 363, 230, 18, keys.join("   "), grey, shade, :text)
    end

    # on Done: what is ticked
    def draw_summary(o)
      pbSetSystemFont(o)
      text(o, _INTL("Your set"), 8, 68)
      pbSetNarrowFont(o)
      (chosen_ids + innate_ids).first(9).each_with_index do |id, i|
        text(o, KIFER.ability_name(id), 8, TEXT_TOP + i * 26)
      end
    end

    # [[kind, line, y]] per page of KIFER::Combo's [heading, text] pairs
    def set_pages(o, id)
      top = TEXT_TOP + 20
      pages = [[]]
      y = top
      pbSetSmallFont(o)
      KIFER::Combo.lines(@pkmn, chosen_ids, innate_ids, id).each do |head, body|
        lines = [[:head, head]] + KIFER::SummaryUI.wrap(o, body, WRAP_W).map { |l| [:body, l] }
        # a block that fits on one page isn't split over two
        tall = 21 + (lines.length - 1) * 18
        if y + tall > SET_BOTTOM && tall <= SET_BOTTOM - top && !pages.last.empty?
          pages << []
          y = top
        end
        lines.each do |kind, line|
          h = kind == :head ? 21 : 18
          # a heading stays with its first line
          if y + (kind == :head ? h + 18 : h) > SET_BOTTOM && !pages.last.empty?
            pages << []
            y = top
          end
          pages.last << [kind, line, y]
          y += h
        end
        y += 3
      end
      return pages
    end

    def draw_set_page(o, page)
      px(o, 8, TEXT_TOP, 226, 18, _INTL("WITH THIS SET"), PokemonSummary_Scene::INNATES_PURPLE,
         PokemonSummary_Scene::INNATES_PURPLE_SHADE, :text)
      page.each do |kind, line, y|
        if kind == :head
          pbSetNarrowFont(o)
          text(o, line, 8, y)
        else
          pbSetSmallFont(o)
          text(o, line, 8, y, PokemonSummary_Scene::INNATES_GREY, PokemonSummary_Scene::INNATES_GREY_SHADE)
        end
      end
    end
  end
end
