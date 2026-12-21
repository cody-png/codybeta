#===============================================================================
# Glossary – the screen, in the KIF Settings look: kinds at the left, names at
# the right, search on top. Left/Right: another kind. Search by keyboard or, on
# a controller, PIF's letter board. ACTION on a name keeps it and goes back to
# the lists for a second one.
#===============================================================================
module KIF
  module Glossary
    class Screen
      PF = KIF::PixelFont
      UI = KIF::PixelUI
      G = KIF::Glossary
      W = 512
      H = 384
      SIDE_W = 128
      X = 140                     # the right side: lists and pages
      R = W - 7
      LIST_Y = 40
      LIST_H = 21
      ROWS = 11
      FOUND_H = 28
      FOUND_ROWS = 11
      INFO_Y = 276                # the box under a list
      PAGE_Y = 38
      BOTTOM = H - 32
      TEXT_X = X + 12
      TEXT_W = R - X - 26
      MAX_TYPED = 40
      KIND_COLOR = { :services => Color.new(208, 104, 160), :pokemon => Color.new(232, 96, 88), :abilities => Color.new(150, 112, 210),
                     :moves => Color.new(232, 150, 48), :items => Color.new(80, 160, 96), :types => Color.new(60, 150, 200),
                     :settings => Color.new(120, 130, 146) }.freeze
      SOURCE_COLOR = { :measured => UI::OWN, :data => UI::PILL, :checked => Color.new(64, 130, 160),
                       :text => Color.new(150, 112, 60) }.freeze

      def initialize
        G.open_book
        @kind = 1
        @sel = Hash.new(0)
        @held = []       # names waiting for a second one
        @stack = []      # open pages: [picks, cursor]
        @found = nil     # search results, nil = the lists
        @typed = ""
        @fsel = 0
        @told = false
        @bitmaps = {}
      end

      def main
        @vp = Viewport.new(0, 0, Graphics.width, Graphics.height)
        @vp.z = 100_000
        @back = Sprite.new(@vp)   # plain, so Widescreen's sides are plain too
        @back.bitmap = Bitmap.new(W, H)
        @back.bitmap.fill_rect(0, 0, W, H, UI::BG)
        @sprite = Sprite.new(@vp)
        @sprite.bitmap = Bitmap.new(W, H)
        draw
        KIF::Widescreen.side_fill(@back) if defined?(KIF::Widescreen) && KIF::Widescreen.respond_to?(:side_fill)
        loop do
          Graphics.update
          Input.update
          break if tick == :close
        end
      ensure
        stop_typing
        @bitmaps.each_value { |b| b.dispose if b && !b.disposed? }
        [@sprite, @back].compact.each do |s|
          s.bitmap.dispose if s.bitmap && !s.bitmap.disposed?
          s.dispose
        end
        @vp.dispose if @vp
      end

      def tick
        return click if KIF::Mouse.clicked?
        return type_keys if @typing
        return page_keys unless @stack.empty?
        return list_keys
      end

      # A click acts on what it points at, so it isn't USE too. The wheel is
      # Up and Down already (F-UI-13).
      def click
        m = KIF::Mouse
        m.swallow!
        over = proc { |x, y, w, h| m.over_rect?(x, y, w, h, @vp) }
        if over.call(search_x, 2, W - search_x, 28)
          return nil if @typing
          @stack.clear
          start_typing
        elsif (k = (0...G::KINDS.length).find { |n| over.call(6, 44 + n * 26, SIDE_W, 26) })
          stop_typing
          @stack.clear
          @found = nil
          @kind = k
          pbPlayCursorSE
          draw
        elsif @stack.empty?
          h = @found ? FOUND_H : LIST_H
          i = (0...shown_rows).find { |n| over.call(X, LIST_Y + n * h, R - X, h) }
          return nil unless i && rows[top + i]
          stop_typing
          self.index = top + i
          open_row(index)
        elsif (hit = (@hits || []).find { |_i, y, h| over.call(X, y, R - X, h) })
          list = G.page(@stack[-1][0])[:rows]
          page_to(hit[0], list)
          follow(list[hit[0]]) if list[hit[0]].link
        end
        return nil
      end

      #-------------------------------------------------------------------------
      # Lists and search results
      #-------------------------------------------------------------------------
      def kind; G::KINDS[@kind]; end

      # each row: the names a press opens
      def rows
        return @found if @found
        (@list_rows ||= {})[kind] ||= G.entries(kind).map { |e| [e] }
      end

      def index; @found ? @fsel : @sel[kind]; end

      def index=(i)
        @found ? @fsel = i : @sel[kind] = i
      end

      def move(by, wrap = true)
        n = rows.length
        return if n == 0
        i = index + by
        i = wrap && by.abs == 1 ? i % n : i.clamp(0, n - 1)
        return if i == index
        self.index = i
        pbPlayCursorSE
        draw
      end

      def list_keys
        if Input.trigger?(Input::BACK)
          pbPlayCloseMenuSE
          return leave_list
        elsif Input.trigger?(Input::SPECIAL)
          start_typing
        elsif Input.trigger?(Input::USE) then open_row(index)
        elsif Input.trigger?(Input::ACTION) then keep(rows[index])
        elsif Input.repeat?(Input::UP) then move(-1)
        elsif Input.repeat?(Input::DOWN) then move(1)
        elsif Input.trigger?(Input::JUMPUP) then move(-shown_rows, false)
        elsif Input.trigger?(Input::JUMPDOWN) then move(shown_rows, false)
        elsif !@found && Input.trigger?(Input::LEFT) then turn(-1)
        elsif !@found && Input.trigger?(Input::RIGHT) then turn(1)
        end
        return nil
      end

      def leave_list
        if @found then @found = nil
        elsif !@held.empty? then @held = []
        else return :close
        end
        draw
        return nil
      end

      def turn(by)
        @kind = (@kind + by) % G::KINDS.length
        pbPlayCursorSE
        draw
      end

      def open_row(i)
        picks = rows[i]
        return unless picks
        picks = (@held + picks).uniq { |e| [e.kind, e.id] }.first(G::MAX_PICKS) if picks.length == 1
        @held = []
        open_page(picks)
      end

      def open_page(picks)
        return if spoils?(picks)
        pbPlayDecisionSE
        @stack << [picks, 0]
        draw
      end

      # A randomized save: say so once before a page gives a place away
      # Messages and other screens are drawn at 99999, under this one: it steps
      # aside for them
      def aside
        @vp.visible = false if @vp
        return yield
      ensure
        @vp.visible = true if @vp
      end

      def spoils?(picks)
        return false if @told || !G.wild_random? || picks.none? { |e| e.kind == :pokemon }
        ok = aside { pbConfirmMessage(_INTL("This save is randomized. Show where wild Pokémon are?")) }
        @told = true if ok
        draw
        return !ok
      end

      # Keep a name and pick the next one from the lists
      def keep(picks)
        return pbPlayBuzzerSE if !picks || picks.empty?
        if picks.any? { |e| [:services, :settings].include?(e.kind) } || (@held + picks).length >= G::MAX_PICKS
          return pbPlayBuzzerSE
        end
        pbPlayDecisionSE
        @held = (@held + picks).uniq { |e| [e.kind, e.id] }
        @found = nil
        @stack.clear
        @kind = G::KINDS.index(@held[-1].kind == :pokemon ? :abilities : :pokemon)
        draw
      end

      #-------------------------------------------------------------------------
      # Typing
      #-------------------------------------------------------------------------
      def start_typing
        pbPlayDecisionSE
        @typing = true
        @typed = ""
        @found = []
        @fsel = 0
        @blink = 0
        Input.text_input = true if Input.respond_to?(:text_input=)
        Input.gets if Input.respond_to?(:gets)   # drop the key that opened it
        draw
      end

      def stop_typing
        return unless @typing
        @typing = false
        Input.text_input = false if Input.respond_to?(:text_input=)
      end

      def typed_key?(button, keys)
        return (KIF::Keys.symbols(button) | keys).any? { |k| (Input.triggerex?(k) rescue false) }
      end

      def type_keys
        @blink = (@blink + 1) % 40
        text = Input.respond_to?(:gets) ? PF.utf8(Input.gets.to_s).gsub(/[[:cntrl:]]/, "") : ""
        if Input.triggerex?(:RETURN) || Input.triggerex?(:KP_ENTER) || Input.trigger?(Input::DOWN)
          done_typing
        elsif Input.triggerex?(:ESCAPE)
          done_typing(true)
        elsif Input.trigger?(Input::USE) && !typed_key?(Input::USE, [:RETURN, :KP_ENTER])
          letter_board
        elsif Input.trigger?(Input::BACK) && !typed_key?(Input::BACK, [:ESCAPE])
          done_typing(true)
        elsif Input.repeatex?(:BACKSPACE)
          type(@typed[0...-1]) unless @typed.empty?
        elsif !text.empty? then type((@typed + text)[0, MAX_TYPED])
        elsif @blink == 0 || @blink == 20 then draw
        end
        return nil
      end

      def type(text)
        @typed = text
        @fsel = 0
        @found = G.search(text)
        draw
      end

      def done_typing(cancel = false)
        stop_typing
        @found = nil if cancel || @typed.strip.empty?
        cancel ? pbPlayCancelSE : pbPlayDecisionSE
        draw
      end

      # PIF's letters for a controller (pbEnterText asks for a keyboard when
      # "Text Entry" says so, and there is none here)
      def letter_board
        stop_typing
        text = ""
        pbFadeOutIn { aside { text = PokemonEntry.new(PokemonEntryScene2.new).pbStartScreen(_INTL("Look up what?"), 0, 20, @typed[0, 20], 0) } }
        text.to_s.strip.empty? ? @found = nil : type(text)
        draw
      end

      #-------------------------------------------------------------------------
      # Pages
      #-------------------------------------------------------------------------
      def page_keys
        picks, at = @stack[-1]
        list = G.page(picks)[:rows]
        if Input.trigger?(Input::BACK)
          pbPlayCancelSE
          @stack.pop
          draw
        elsif Input.trigger?(Input::USE) then follow(list[at])
        elsif Input.trigger?(Input::ACTION) then keep(picks)
        elsif Input.trigger?(Input::SPECIAL)
          @stack.clear
          start_typing
        elsif Input.repeat?(Input::UP) then page_to(at - 1, list)
        elsif Input.repeat?(Input::DOWN) then page_to(at + 1, list)
        elsif Input.trigger?(Input::JUMPUP) || Input.trigger?(Input::LEFT) then page_to(at - 5, list)
        elsif Input.trigger?(Input::JUMPDOWN) || Input.trigger?(Input::RIGHT) then page_to(at + 5, list)
        end
        return nil
      end

      def page_to(i, list)
        i = i.clamp(0, [list.length - 1, 0].max)
        return if i == @stack[-1][1]
        @stack[-1][1] = i
        pbPlayCursorSE
        draw
      end

      def follow(r)
        return pbPlayBuzzerSE if !r || !r.link || r.link.empty?
        return open_page(r.link) unless r.link[0] == :open
        pbPlayDecisionSE
        pbFadeOutIn { aside { KifSettingsScreen.new(false, r.link[1]).main } }
        G.open_book   # a changed setting can change an answer
        draw
      end

      #-------------------------------------------------------------------------
      # Drawing
      #-------------------------------------------------------------------------
      def shown_rows; return @found ? FOUND_ROWS : ROWS; end

      def top
        n = rows.length
        k = shown_rows
        return n <= k ? 0 : (index - k / 2).clamp(0, n - k)
      end

      def search_x; return 22 + PF.width(PF::TITLE, _INTL("Glossary")); end

      def draw
        return unless @sprite && !@sprite.disposed?
        b = @sprite.bitmap
        b.fill_rect(0, 0, W, H, UI::BG)
        draw_top(b)
        draw_side(b)
        if !@stack.empty? then draw_page(b)
        elsif @found || @typing then draw_found(b)
        else draw_list(b)
        end
      end

      def draw_top(b)
        b.fill_rect(0, 0, W, 32, UI::PANEL2)
        b.fill_rect(0, 31, W, 1, UI::LINE)
        UI.text(b, 10, 2, 200, 28, _INTL("Glossary"), UI::TXT, PF::TITLE)
        x = search_x
        UI.rbox(b, x, 4, W - 8, 27, 5, UI::DARK, @typing ? UI::SELB : UI::LINE)
        if @typing || @found
          w = UI.text(b, x + 10, 4, 0, 23, fit(@typed, W - x - 34), UI::TXT)
          b.fill_rect(x + 13 + w, 9, 2, 14, UI::SELB) if @typing && @blink.to_i < 20
        else
          UI.text(b, x + 10, 4, 0, 23, _INTL("Search"), UI::DIM)
        end
        UI.key(b, W - 32, 8, KIF::Keys.short(Input::SPECIAL)) unless @typing
      end

      def draw_side(b)
        UI.rbox(b, 6, 38, 6 + SIDE_W, BOTTOM, 6, UI::PANEL)
        page = @stack.empty? ? nil : G.page(@stack[-1][0])
        now = page ? page[:kind] : (@found || @typing ? nil : kind)
        G::KINDS.each_with_index do |k, i|
          y = 44 + i * 26
          UI.rrect(b, 10, y, 2 + SIDE_W, y + 23, 4, UI::SEL) if k == now
          b.fill_rect(16, y + 6, 4, 12, KIND_COLOR[k])
          UI.text(b, 26, y, 100, 23, _INTL(G::KIND_NAMES[k]), k == now ? UI::TXT : UI::DIM)
        end
        if page
          page[:icons].first(2).each_with_index { |sp, i| b.blt(6 + (page[:icons].length > 1 ? i * 62 : 32), 256, icon(sp), Rect.new(0, 0, 64, 64)) }
        elsif !@held.empty?
          wrap(_INTL("{1} and...", G.title(@held)), SIDE_W - 16, PF::TEXT).first(5).each_with_index { |l, i| PF.draw(b, 14, 236 + i * 20, l, PF::TEXT, UI::ACC) }
        end
      end

      def icon(species)
        return @bitmaps[species] ||= begin
          file = GameData::Species.icon_filename(GameData::Species.get(species).id)
          file ? AnimatedBitmap.new(file).bitmap.clone : Bitmap.new(64, 64)
        end
      rescue StandardError
        return @bitmaps[species] = Bitmap.new(64, 64)
      end

      def fit(str, width, font = PF::TEXT)
        return PF.fit(font, str, width)
      end

      def k(button); return KIF::Keys.short(button); end

      def draw_list(b)
        list = rows
        t = top
        list[t, ROWS].to_a.each_with_index do |picks, i|
          y = LIST_Y + i * LIST_H
          on = t + i == index
          UI.rbox(b, X, y, R, y + 20, 4, UI::SEL, UI::SELB) if on
          UI.text(b, TEXT_X, y, 0, 20, fit(picks[0].name, TEXT_W), on ? UI::TXT : UI::DIM)
        end
        scroll_mark(b, LIST_Y, ROWS * LIST_H, t, ROWS, list.length)
        UI.rbox(b, X, INFO_Y, R, BOTTOM, 6, UI::PANEL)
        e = list[index] && list[index][0]
        if e
          UI.text(b, TEXT_X - 2, INFO_Y + 4, 0, 22, fit(e.name, TEXT_W), UI::TXT)
          pic = e.kind == :pokemon
          b.blt(R - 70, INFO_Y + 6, icon(e.id), Rect.new(0, 0, 64, 64)) if pic
          wrap(G.summary(e), TEXT_W - (pic ? 60 : 0), PF::TEXT).first(2).each_with_index { |l, i| PF.draw(b, TEXT_X - 2, INFO_Y + 29 + i * 20, l, PF::TEXT, UI::DIM) }
        end
        UI.footer(b, [[:lr, _INTL("Kind")], [k(Input::USE), _INTL("Open")], [k(Input::ACTION), _INTL("Add another")],
                      [k(Input::SPECIAL), _INTL("Search")], [k(Input::BACK), _INTL("Back")]])
      end

      def scroll_mark(b, y, h, at, shown, total)
        return if total <= shown
        b.fill_rect(R + 2, y, 3, h, UI::PANEL)
        size = [h * shown / total, 16].max
        b.fill_rect(R + 2, y + (h - size) * at / [total - shown, 1].max, 3, size, UI::ACC)
      end

      def draw_found(b)
        list = @found || []
        if @typed.empty?
          UI.text(b, TEXT_X, 42, 0, 24, _INTL("A name, or two or more together:"), UI::DIM)
          UI.text(b, TEXT_X, 64, 0, 24, "Snorlax Thick Fat", UI::TXT)
        elsif list.empty? && G.plain(@typed).length > 1
          UI.text(b, TEXT_X, 42, 0, 24, _INTL("Nothing has that name."), UI::DIM)
        end
        t = top
        list[t, FOUND_ROWS].to_a.each_with_index do |picks, i|
          y = LIST_Y + i * FOUND_H
          on = t + i == index
          UI.rbox(b, X, y, R, y + 25, 4, on ? UI::SEL : UI::PANEL, on ? UI::SELB : nil)
          many = picks.length > 1
          b.fill_rect(X + 10, y + 7, 4, 12, many ? UI::OWN : KIND_COLOR[picks[0].kind])
          label = many ? _INTL("Together") : picks[0].kind == :services && picks[0].id.is_a?(Array) ? _INTL("Not in this game") : _INTL(G::KIND_NAMES[picks[0].kind])
          UI.text(b, X + 22, y, 0, 25, fit(G.title(picks), R - X - 44 - PF.width(PF::TEXT, label)), UI::TXT)
          UI.text(b, R - 11, y, 0, 25, label, UI::DIM, PF::TEXT, 1)
        end
        scroll_mark(b, LIST_Y, FOUND_ROWS * FOUND_H, t, FOUND_ROWS, list.length)
        UI.footer(b, @typing ? [["Enter", _INTL("Results")], ["Esc", _INTL("Cancel")]] :
                               [[:ud, _INTL("Select")], [k(Input::USE), _INTL("Open")], [k(Input::SPECIAL), _INTL("Search")], [k(Input::BACK), _INTL("Back")]])
      end

      def wrap(str, width, font)
        lines = [""]
        str.to_s.split(/\s+/).each do |w|
          line = lines[-1].empty? ? w : "#{lines[-1]} #{w}"
          PF.width(font, line) > width && !lines[-1].empty? ? lines << w : lines[-1] = line
        end
        return lines
      end

      def row_lines(r)
        return r.text.to_s.empty? ? [] : wrap(r.text, TEXT_W, PF::TEXT)
      end

      def row_height(r)
        return 32 + row_lines(r).length * 20
      end

      def draw_page(b)
        picks, at = @stack[-1]
        page = G.page(picks)
        y = PAGE_Y
        titles = wrap(page[:title], R - X - 8, PF::TITLE).first(2)
        titles.each { |l| UI.text(b, X + 4, y, 0, 26, fit(l, R - X - 8, PF::TITLE), UI::TXT, PF::TITLE); y += 26 }
        intro = page[:intro].to_s.empty? ? [] : wrap(page[:intro], R - X - 8, PF::TEXT)
        intro.first(4).each { |l| PF.draw(b, X + 4, y + 2, l, PF::TEXT, UI::DIM); y += 20 }
        y += 6
        list = page[:rows]
        first = first_row(list, at, BOTTOM - y)
        from = y
        @hits = []
        list[first..-1].to_a.each_with_index do |r, i|
          h = row_height(r)
          break if y + h > BOTTOM + 4 && i > 0
          draw_row(b, r, y, h, first + i == at)
          @hits << [first + i, y, h]
          y += h
        end
        scroll_mark(b, from, BOTTOM - from, first, @hits.length, list.length)
        r = list[at]
        keys = []
        keys << [k(Input::USE), _INTL("Open")] if r && r.link && !r.link.empty?
        keys << [k(Input::ACTION), _INTL("Add another")] unless [:services, :settings].include?(page[:kind]) || picks.length >= G::MAX_PICKS
        UI.footer(b, keys + [[k(Input::SPECIAL), _INTL("Search")], [k(Input::BACK), _INTL("Back")]])
      end

      # the first row to draw so that the chosen one is whole
      def first_row(list, at, room)
        room += 4
        first = at
        used = list[at] ? row_height(list[at]) : 0
        below = list[at + 1] ? row_height(list[at + 1]) : 0
        used += below if used + below <= room
        while first > 0 && used + row_height(list[first - 1]) <= room
          first -= 1
          used += row_height(list[first])
        end
        return first
      end

      def draw_row(b, r, y, h, on)
        UI.rbox(b, X, y, R, y + h - 5, 6, on ? UI::SEL : UI::PANEL, on ? UI::SELB : nil)
        right = R - 8
        room = TEXT_W - UI.pill(b, right, y + 6, _INTL(G::SOURCES[r.source]), SOURCE_COLOR[r.source], true) - 8
        x = TEXT_X
        if r.value
          color = r.good.nil? ? UI::TXT : (r.good ? UI::UP : UI::DOWN)
          w = UI.text(b, x, y + 2, 0, 24, r.value, color) + 10
          x += w
          room -= w
        end
        if r.link && !r.link.empty?
          UI.tri(b, x, y + 8, :r, UI::ACC, 5)
          x += 12
          room -= 12
        end
        UI.text(b, x, y + 2, 0, 24, fit(r.head, room), UI::TXT)
        row_lines(r).each_with_index { |l, i| PF.draw(b, TEXT_X, y + 25 + i * 20, l, PF::TEXT, on ? UI::TXT : UI::DIM) }
      end
    end

    # what the box under a list says about a name
    def self.summary(e)
      case e.kind
      when :abilities then GameData::Ability.get(e.id).description
      when :moves then GameData::Move.get(e.id).description
      when :items then GameData::Item.get(e.id).description
      when :settings then setting_line(e.id[1])
      when :pokemon
        sp = GameData::Species.get(e.id)
        [sp.type1, sp.type2].uniq.map { |t| GameData::Type.get(t).name }.join(" / ")
      when :types then _INTL("What it hits and what hits it.")
      when :services then service(e.id)[:rows].map { |r| _INTL(r[:head]) }.join(", ")
      else ""
      end.to_s
    end

    def self.open
      pbFadeOutIn { Screen.new.main }
    end
  end
end

KIF::PauseMenu.add(:kif_glossary, "Glossary", icon: "menuIcons/POKEDEX", order: 48,
  handler: proc { |_scene| pbPlayDecisionSE; KIF::Glossary.open; nil })

#-------------------------------------------------------------------------------
# The Pokédex list: X opens the Glossary (C, Z, D and Back are PIF's; the
# Encounter List mod has Y)
#-------------------------------------------------------------------------------
class PokemonPokedex_Scene
  alias kif_glossary_pbUpdate pbUpdate unless method_defined?(:kif_glossary_pbUpdate)

  def pbUpdate(*args)
    if @sprites && @sprites["pokedex"] && @sprites["pokedex"].active && Input.trigger?(Input::X) &&
       !(@sprites["searchbg"] && @sprites["searchbg"].visible)
      pbPlayDecisionSE
      KIF::Glossary.open
      Input.update   # the key that closed it isn't the list's too
    end
    return kif_glossary_pbUpdate(*args)
  end
end
