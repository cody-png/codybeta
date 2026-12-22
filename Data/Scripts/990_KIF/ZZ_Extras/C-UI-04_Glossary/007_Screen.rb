#===============================================================================
# Glossary – the screen, in the KIF Settings look: kinds at the left, names at
# the right, search on top. Left/Right: another kind. Search by keyboard or, on
# a controller, PIF's letter board. ACTION on a name keeps it and goes back to
# the lists for a second one. The mouse selects by pointing.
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
      BOARD_MAX = 13   # letters that fit the box of the letter board
      KIND_COLOR = { :services => Color.new(208, 104, 160), :pokemon => Color.new(232, 96, 88), :abilities => Color.new(150, 112, 210),
                     :moves => Color.new(232, 150, 48), :items => Color.new(80, 160, 96), :types => Color.new(60, 150, 200),
                     :settings => Color.new(120, 130, 146), :trainers => Color.new(214, 200, 84) }.freeze
      MAX_FOUND = 40

      def initialize
        G.open_book
        @kind = 1
        @sel = Hash.new(0)
        @held = []       # names waiting for a second one
        @stack = []      # open pages: [picks, cursor]
        @found = nil     # search results, nil = the lists
        @typed = ""
        @fsel = 0
        @told = []       # kinds the randomizer question was answered for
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
        point if KIF::Mouse.moved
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
        elsif (i = pointed)
          stop_typing
          select_pointed(i)
          if @stack.empty? then open_row(i)
          elsif (r = G.page(@stack[-1][0])[:rows][i]).link.to_a.empty?
            pbPlayCursorSE
            draw
          else follow(r)
          end
        end
        return nil
      end

      def point
        i = pointed
        return if i.nil? || i == (@stack.empty? ? index : @stack[-1][1])
        select_pointed(i)
        pbPlayCursorSE
        draw
      end

      # the number of the row under the pointer, or nil
      def pointed
        over = proc { |y, h| KIF::Mouse.over_rect?(X, y, R - X, h, @vp) }
        return (@hits || []).find { |_i, y, h| over.call(y, h) }.to_a[0] unless @stack.empty?
        h = @found ? FOUND_H : LIST_H
        i = (0...shown_rows).find { |n| over.call(LIST_Y + n * h, h) }
        return i && rows[top + i] ? top + i : nil
      end

      # The rows stay where they are, so they don't run from the pointer
      def select_pointed(i)
        return @stack[-1][1, 2] = [i, @hits[0][0]] unless @stack.empty?
        @still = [rows, top]
        self.index = i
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

      def index; return (@found ? @fsel : @sel[kind]).clamp(0, [rows.length - 1, 0].max); end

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
        @still = nil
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
        join = picks.length == 1 && !@held.empty? && !ALONE.include?(picks[0].kind)
        open_page(join ? (@held + picks).uniq { |e| [e.kind, e.id] } : picks, join)
      end

      # held: the kept names are on this page, so they are used up
      def open_page(picks, held = false)
        return if spoils?(picks)
        @held = [] if held
        pbPlayDecisionSE
        @stack << [picks, 0]
        draw
      end

      # Messages and other screens are drawn at 99999, under this one: it steps
      # aside for them
      def aside
        @vp.visible = false if @vp
        return yield
      ensure
        @vp.visible = true if @vp
      end

      # A randomized save: ask once before a page gives away where Pokémon are,
      # and once for trainers' teams. Several names together show neither.
      def spoils?(picks)
        kind = picks[0].kind
        return false if picks.length > 1 || @told.include?(kind)
        if kind == :pokemon && G.wild_random? && !G.wild_rolled?
          ask = _INTL("This save's wild Pokémon are randomized. This page shows where they are. Open it?")
        elsif kind == :trainers && $game_switches[SWITCH_RANDOM_TRAINERS]
          ask = _INTL("This save's trainers are randomized. This page shows their teams. Open it?")
        else return false
        end
        ok = aside { pbConfirmMessage(ask) }
        @told << kind if ok
        draw
        return !ok
      end

      def keeps?(picks)
        return !picks.to_a.empty? && picks.none? { |e| ALONE.include?(e.kind) } && (@held + picks).length < G::MAX_PICKS
      end

      # Keep a name and pick the next one from the lists
      def keep(picks)
        return pbPlayBuzzerSE unless keeps?(picks)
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
        @more = false
        @fsel = 0
        @blink = 0
        @speed_key = $CanToggle   # its keys (A and Space) are letters now
        pbDisallowSpeedup
        Input.text_input = true if Input.respond_to?(:text_input=)
        Input.gets if Input.respond_to?(:gets)   # drop the key that opened it
        draw
      end

      def stop_typing
        return unless @typing
        @typing = false
        $CanToggle = @speed_key
        Input.text_input = false if Input.respond_to?(:text_input=)
      end

      def typed_key?(button, keys)
        return (KIF::Keys.symbols(button) | keys).any? { |k| (Input.triggerex?(k) rescue false) }
      end

      def type_keys
        @blink = (@blink + 1) % 40
        text = Input.respond_to?(:gets) ? PF.utf8(Input.gets.to_s).gsub(/[[:cntrl:]]/, "") : ""
        if Input.triggerex?(:RETURN) || Input.triggerex?(:KP_ENTER) || Input.triggerex?(:DOWN) ||
           (Input.trigger?(Input::DOWN) && !typed_key?(Input::DOWN, []))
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
        found = G.search(text, MAX_FOUND + 1)
        @more = found.length > MAX_FOUND
        @found = found.first(MAX_FOUND)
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
        pbFadeOutIn { aside { text = PokemonEntry.new(PokemonEntryScene2.new).pbStartScreen(_INTL("Look up what?"), 0, BOARD_MAX, @typed[0, BOARD_MAX], 0) } }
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
        @stack[-1][1, 2] = [i, nil]
        pbPlayCursorSE
        draw
      end

      def follow(r)
        return pbPlayBuzzerSE if !r || !r.link || r.link.empty?
        return open_page(r.link) unless [:open, :dex].include?(r.link[0])
        pbPlayDecisionSE
        if r.link[0] == :dex
          pbFadeOutIn { aside { G.dex_entry(r.link[1]) } }
        else
          pbFadeOutIn { aside { KifSettingsScreen.new(false, *r.link.drop(1)).main } }
          G.open_book   # a changed setting can change an answer, and which settings there are
          @list_rows = nil
          @stack.each { |s| s[2] = nil }
        end
        draw
      end

      #-------------------------------------------------------------------------
      # Drawing
      #-------------------------------------------------------------------------
      # one less when the line about more results is there
      def shown_rows; return @found ? FOUND_ROWS - (@more ? 1 : 0) : ROWS; end

      def top
        t = @still && @still[0].equal?(rows) ? @still[1] : index - shown_rows / 2
        return t.clamp(0, [rows.length - shown_rows, 0].max)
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
          wrap(_INTL("{1} and...", G.title(@held)), SIDE_W - 16, PF::TEXT, 4).each_with_index { |l, i| PF.draw(b, 14, 262 + i * 20, l, PF::TEXT, UI::ACC) }
        elsif now == :pokemon
          # the Pokédex's own numbers (fusions too), and what the marks mean
          @counts ||= [$Trainer.pokedex.seen_count, $Trainer.pokedex.owned_count]
          UI.text(b, 14, 282, 0, 22, _INTL("Pokédex"), UI::ACC)
          seen_mark(b, 14, 308)
          UI.text(b, 34, 304, 0, 22, _INTL("Seen {1}", @counts[0]), UI::DIM)
          caught_mark(b, 14, 330)
          UI.text(b, 34, 326, 0, 22, _INTL("Caught {1}", @counts[1]), UI::DIM)
        end
      end

      # As in the Pokédex list: a Poké Ball is caught, a white dot seen
      def mark(b, species, x, y)
        if $Trainer.owned?(species) then caught_mark(b, x, y)
        elsif $Trainer.seen?(species) then seen_mark(b, x, y)
        end
      end

      def seen_mark(b, x, y); UI.rrect(b, x, y, x + 13, y + 13, 7, UI::TXT); end

      def caught_mark(b, x, y)
        ball = @bitmaps[:caught] ||= picture("Graphics/Pictures/Pokedex/icon_own", 28)
        b.stretch_blt(Rect.new(x, y, 14, 14), ball, ball.rect)
      end

      # the first size x size pixels of a picture
      def picture(file, size)
        pic = AnimatedBitmap.new(file)
        b = Bitmap.new(size, size)
        b.blt(0, 0, pic.bitmap, b.rect)
        pic.dispose
        return b
      end

      def icon(species)
        return @bitmaps[species] ||= begin
          file = GameData::Species.icon_filename(GameData::Species.get(species).id)
          file ? picture(file, 64) : Bitmap.new(64, 64)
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
          UI.text(b, TEXT_X, y, 0, 20, fit(picks[0].name, TEXT_W - 20), on ? UI::TXT : UI::DIM)
          mark(b, picks[0].id, R - 22, y + 3) if kind == :pokemon
        end
        scroll_mark(b, LIST_Y, ROWS * LIST_H, t, ROWS, list.length)
        UI.rbox(b, X, INFO_Y, R, BOTTOM, 6, UI::PANEL)
        e = list[index] && list[index][0]
        if e
          UI.text(b, TEXT_X - 2, INFO_Y + 4, 0, 22, fit(e.name, TEXT_W), UI::TXT)
          pic = e.kind == :pokemon
          b.blt(R - 70, INFO_Y + 6, icon(e.id), Rect.new(0, 0, 64, 64)) if pic
          wrap(G.summary(e), TEXT_W - (pic ? 60 : 0), PF::TEXT, 2).each_with_index { |l, i| PF.draw(b, TEXT_X - 2, INFO_Y + 29 + i * 20, l, PF::TEXT, UI::DIM) }
        end
        keys = hints(list[index], !@held.empty?)
        # long key names leave no room for Kind: the list at the left shows them too
        keys.unshift([:lr, _INTL("Kind")]) if footer_width(keys) + 42 + PF.width(PF::TEXT, _INTL("Kind")) <= W
        UI.footer(b, keys)
      end

      # where PixelUI.footer ends with these keys
      def footer_width(keys)
        return 8 + keys.sum { |k, label| [PF.width(PF::TINY, k) + 8, 16].max + 16 + PF.width(PF::TEXT, label) }
      end

      # what the buttons do with that row or page
      def hints(picks, drops = false, open = true)
        keys = []
        keys << [k(Input::USE), _INTL("Open")] if picks && open
        keys << [k(Input::ACTION), _INTL("Add another")] if keeps?(picks)
        return keys + [[k(Input::SPECIAL), _INTL("Search")], [k(Input::BACK), drops ? _INTL("Drop") : _INTL("Back")]]
      end

      def typing_hints
        done = @typed.strip.empty? ? [] : [_INTL("Results")]
        return done.map { |l| ["Enter", l] } + [["Esc", _INTL("Cancel")]] unless KIF::Keys.pad? || KIF.mobile?
        return [[k(Input::USE), _INTL("Letters")]] + done.map { |l| ["Down", l] } + [[k(Input::BACK), _INTL("Cancel")]]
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
        list[t, shown_rows].to_a.each_with_index do |picks, i|
          y = LIST_Y + i * FOUND_H
          on = t + i == index
          UI.rbox(b, X, y, R, y + 25, 4, on ? UI::SEL : UI::PANEL, on ? UI::SELB : nil)
          many = picks.length > 1
          b.fill_rect(X + 10, y + 7, 4, 12, many ? UI::OWN : KIND_COLOR[picks[0].kind])
          label = many ? _INTL("Together") : picks[0].kind == :services && picks[0].id.is_a?(Array) ? _INTL("Not in this game") : _INTL(G::KIND_NAMES[picks[0].kind])
          room = R - X - 44 - PF.width(PF::TEXT, label)
          if !many && picks[0].kind == :pokemon
            mark(b, picks[0].id, X + 13 + room, y + 6)
            room -= 16
          end
          UI.text(b, X + 22, y, 0, 25, fit(G.title(picks), room), UI::TXT)
          UI.text(b, R - 11, y, 0, 25, label, UI::DIM, PF::TEXT, 1)
        end
        scroll_mark(b, LIST_Y, shown_rows * FOUND_H, t, shown_rows, list.length)
        UI.text(b, TEXT_X, LIST_Y + shown_rows * FOUND_H, 0, 25, _INTL("First {1} shown. Type more to narrow it.", MAX_FOUND), UI::DIM) if @more
        UI.footer(b, @typing ? typing_hints : hints(list[index]))
      end

      # A space and a word. Chinese has no spaces: each character is a word, with the
      # punctuation after it.
      WORD = /(\s*)((?:[\u{2E80}-\u{10FFFF}]|[^\s\u{2E80}-\u{10FFFF}]+)[、。，．！？：；）」』】》]*)/

      # max: the most lines; what doesn't fit ends in "..."
      def wrap(str, width, font, max = nil)
        lines = [""]
        PF.utf8(str).scan(WORD) do |gap, word|
          (PF.width(font, word) > width ? word.chars : [word]).each_with_index do |w, i|
            line = lines[-1].empty? ? w : "#{lines[-1]}#{" " if i == 0 && !gap.empty?}#{w}"
            PF.width(font, line) > width && !lines[-1].empty? ? lines << w : lines[-1] = line
          end
        end
        return lines if max.nil? || lines.length <= max
        return lines[0, max - 1] << fit(lines[max - 1, 2].join(PF.cjk?(lines[max][0]) ? "" : " "), width, font)
      end

      def row_lines(r)
        return r.text.to_s.empty? ? [] : wrap(r.text, TEXT_W, PF::TEXT)
      end

      def row_height(r)
        return 32 + row_lines(r).length * 20
      end

      def draw_page(b)
        picks, at, first = @stack[-1]
        page = G.page(picks)
        list = page[:rows]
        at = @stack[-1][1] = at.clamp(0, list.length - 1)   # a page can get shorter: a module turned Off
        y = PAGE_Y
        titles = wrap(page[:title], R - X - 8, PF::TITLE, 2)
        titles.each { |l| UI.text(b, X + 4, y, 0, 26, fit(l, R - X - 8, PF::TITLE), UI::TXT, PF::TITLE); y += 26 }
        y += 4 unless page[:intro].to_s.empty?
        intro = page[:intro].to_s.empty? ? [] : wrap(page[:intro], R - X - 8, PF::TEXT)
        if intro.length > 4   # all of it if the tallest row still fits below
          tallest = page[:tallest] ||= list.map { |r| row_height(r) }.max
          intro = wrap(page[:intro], R - X - 8, PF::TEXT, [(BOTTOM - y - 6 - tallest) / 20, 4].max)
        end
        intro.each { |l| PF.draw(b, X + 4, y + 2, l, PF::TEXT, UI::DIM); y += 20 }
        y += 6
        first = first_row(list, at, BOTTOM - y) unless first && first <= at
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
        UI.footer(b, hints(picks, false, r && !r.link.to_a.empty?))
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
        room = TEXT_W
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
      when :services then (list = help_rows(e.id)).empty? ? _INTL("Off") : list.map { |r| _INTL(r[:head]) }.join(", ")
      when :trainers then trainer_summary(e.id)
      else ""
      end.to_s
    end

    # from the pause menu or the Pokédex: an error closes the Glossary, not the game
    def self.open
      failed = nil
      pbFadeOutIn do
        begin
          Screen.new.main
        rescue StandardError => e
          failed = e
        end
      end
      return unless failed
      KIF.log("Glossary closed by an error (#{failed.class}: #{failed.message})")
      KIF.log(failed.backtrace.first(3).join(" | ")) if failed.backtrace
      pbMessage(_INTL("The Glossary had an error and closed. Details are in Logs/KIF_log.txt."))
    end
  end
end

KIF::PauseMenu.add(:kif_glossary, "Glossary", icon: "menuIcons/POKEDEX", order: 48,
  handler: proc { |_scene| pbPlayDecisionSE; KIF::Glossary.open; nil })

#-------------------------------------------------------------------------------
# The Pokédex list: Input::X opens the Glossary (A or Space, Y on a controller;
# the Encounter List mod has Input::Y)
#-------------------------------------------------------------------------------
class PokemonPokedex_Scene
  alias kif_glossary_pbUpdate pbUpdate unless method_defined?(:kif_glossary_pbUpdate)

  def pbUpdate(*args)
    if @sprites && @sprites["pokedex"] && @sprites["pokedex"].active && Input.trigger?(Input::X) &&
       !(@sprites["searchbg"] && @sprites["searchbg"].visible)
      pbPlayDecisionSE
      Input.update   # the same key changes the game speed at the next Graphics.update
      KIF::Glossary.open
      Input.update   # the key that closed it isn't the list's too
    end
    return kif_glossary_pbUpdate(*args)
  end

  alias kif_glossary_pbRefresh pbRefresh unless method_defined?(:kif_glossary_pbRefresh)

  # The search panel clears this bitmap, so the hint is only on the list
  def pbRefresh(*args)
    ret = kif_glossary_pbRefresh(*args)
    b = @sprites["overlay"].bitmap
    w = KIF::PixelUI.key(b, 8, 6, KIF::Keys.short(Input::X))
    KIF::PixelUI.text(b, 13 + w, 2, 0, 22, _INTL("Glossary"), KIF::PixelUI::TXT, KIF::PixelFont::TEXT, 0, true)
    return ret
  end
end
