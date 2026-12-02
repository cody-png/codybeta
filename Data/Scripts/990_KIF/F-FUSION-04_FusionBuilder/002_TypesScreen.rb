#===============================================================================
# F-FUSION-04 – Fusion builder: the fusing flow (2026-12-01)
#
# Every way the player fuses (party, PC, Bag, DNA Splicers, Super Splicers,
# fusing a caught Pokémon) goes through selectFusion, then pbFuse ->
# PokemonFusionScene#pbFusionScreen. The flow is now:
#   1. Types screen (here, in place of PIF's sprite choice, Cody 2026-12-01):
#      which one is head and which body (the sprite), then Type 1 and Type 2
#      from both parents' types. Up/Down: row, Left/Right: change it,
#      C: next, X: cancel the fusion, Shift: next page of weaknesses.
#   2. The ability screen (PIF's, or KIF-ER's).
#   3. The Change moves screen's look (F-POKE-04's relearner), one pass:
#      tick up to 4 from both parents' moves, the fusion's level-up moves up
#      to its level, and egg moves when "Egg Moves" is On; X keeps them.
# With Widescreen, black bars cover the side margins while these run.
# The pick waits in KIF::FusionBuilder.pending, keyed to the two parent
# objects, until the fusion scene writes it on the fused Pokémon (after PIF
# has copied the parents for unfusing). NPC fusions never ask for an ability
# (isPlayerPokemon false), so they never get it.
#===============================================================================
module KIF
  module FusionBuilder
    @pending = nil   # { :pair => [a, b], :picks => [[obj, slot], [obj, slot] or nil], :ss => bool }
    class << self
      attr_accessor :pending
    end

    def self.offer?(a, b)
      return false unless a.is_a?(Pokemon) && b.is_a?(Pokemon) && !a.equal?(b)
      return false if a.egg? || b.egg?
      return a.species_data.id_number <= NB_POKEMON && b.species_data.id_number <= NB_POKEMON
    end

    # [[type, parent, slot], ...]: head's types, then body's, each type once
    def self.pool(head, body)
      out = []
      [head, body].each do |pk|
        sd = GameData::Species.get(pk.species)
        [[sd.type1, 1], [sd.type2, 2]].each do |t, slot|
          next if t.nil? || out.any? { |x| x[0] == t }
          out << [t, pk, slot]
        end
      end
      return out
    end

    # The same parent: the object itself, or a copy of it (fusing a newly
    # caught Pokémon passes a clone of the party one to selectFusion and the
    # real one to pbFuse)
    def self.same?(a, b)
      return true if a.equal?(b)
      # personalID only: by the time the fusion scene writes the pick the body
      # already has the fused species
      return a.is_a?(Pokemon) && b.is_a?(Pokemon) && a.personalID == b.personalID
    end

    # Pick ([parent, slot] pairs) -> stored refs for a fusion with this body
    def self.refs(picks, body)
      return picks.map { |p| p && [same?(p[0], body) ? :body : :head, p[1]] }
    end

    def self.pending_for(a, b)
      pd = @pending
      return nil unless pd && a && b
      x, y = pd[:pair]
      return pd if (same?(x, a) && same?(y, b)) || (same?(x, b) && same?(y, a))
      return nil
    end

    # The fusion scene, right after the species changed: write the pick. A
    # pick that is just PIF's typing for this fusion is not stored, so the
    # fusion keeps following PIF's rules (evolution, Dominant Fusion Types).
    def self.apply(body, head)
      pd = pending_for(body, head)
      return unless pd
      r = refs(pd[:picks], body)
      t = types_for(body.species_data, r)
      pif = [body.type1, body.type2]   # no pick stored yet
      return if t && !t[2] && [t[0], t[1]] == pif
      body.kif_fusion_types = r
    end

    def self.rating(bst)
      return [[600, "S"], [540, "A"], [480, "B"], [420, "C"], [0, "D"]].find { |l, _| bst >= l }[1]
    end

    # Effectiveness of an attacking type against a typing (1.0 = neutral);
    # t2 nil = one type, t2 == t1 = doubled (counts twice)
    def self.mult(atk, t1, t2)
      a = Effectiveness.calculate_one(atk, t1) / 2.0
      return a if t2.nil?
      return a * (Effectiveness.calculate_one(atk, t2) / 2.0)
    end

    #---------------------------------------------------------------------------
    # Moves: one pass on the Change moves screen, ticking up to 4
    #---------------------------------------------------------------------------
    def self.move_list(fused, other, level)
      ok = proc { |m| defined?(KIF::MoveLearning) ? KIF::MoveLearning.move_ok?(m) : GameData::Move.exists?(m) }
      list = (fused.moves + other.moves).map { |m| m.id }
      fused.getMoveList.each { |lv, m| list << m if lv <= level }
      if defined?(KIF::MoveLearning) && $PokemonSystem.respond_to?(:changemoves_eggmoves) &&
         $PokemonSystem.changemoves_eggmoves.to_i > 0
        list.concat(KIF::MoveLearning.egg_moves_for(fused))
      end
      return list.uniq.select { |m| ok.call(m) }
    end

    # The Change moves screen's look, with ticks: C ticks or unticks a move
    # (up to 4), X asks to keep the ticked ones. Starts with the fusion's
    # current moves (the body's) ticked.
    class MovePickScene < MoveRelearner_Scene
      attr_accessor :ticked

      def pbDrawMoveList
        super
        o = @sprites["overlay"].bitmap
        o.clear_rect(0, 0, Graphics.width, 32)
        pbDrawTextPositions(o, [[_INTL("Pick up to 4 moves ({1}/4)", @ticked.length), 16, 2, 0,
                                 Color.new(168, 184, 184), Color.new(88, 88, 80)]])
        t = @pokemon.respond_to?(:kif_doubled_type) && @pokemon.kif_doubled_type
        if t   # PIF draws one chip when type1 == type2: two for a doubled type
          rect = Rect.new(0, GameData::Type.get(t).id_number * 28, 64, 28)
          o.clear_rect(400, 70, 64, 28)
          o.blt(366, 70, @typebitmap.bitmap, rect)
          o.blt(436, 70, @typebitmap.bitmap, rect)
        end
        top = @sprites["commands"].top_item
        VISIBLEMOVES.times do |i|
          m = @moves[top + i]
          next unless m
          y = 76 + i * 64 + 40
          o.fill_rect(80, y, 20, 20, Color.new(64, 64, 64))
          o.fill_rect(82, y + 2, 16, 16, Color.new(248, 248, 248))
          o.fill_rect(85, y + 5, 10, 10, Color.new(72, 168, 72)) if @ticked.include?(m)
        end
      end
    end

    # The ticked moves, or nil when the player keeps PIF's choice
    def self.pick_moves(fused, list, scene_class = MovePickScene)
      ticked = fused.moves.map { |m| m.id }.select { |m| list.include?(m) }.first(Pokemon::MAX_MOVES)
      list = ticked + (list - ticked)
      ret = nil
      pbFadeOutIn {
        scene = scene_class.new
        scene.ticked = ticked
        scene.pbStartScene(fused, list)
        loop do
          m = scene.pbChooseMove
          if m
            if ticked.include?(m)
              ticked.delete(m)
              pbPlayCursorSE
            elsif ticked.length >= Pokemon::MAX_MOVES
              pbPlayBuzzerSE
            else
              ticked << m
              pbPlayDecisionSE
            end
            scene.pbDrawMoveList
          elsif ticked.empty?
            break if scene.pbConfirm(_INTL("Keep the moves PIF would choose?"))
          elsif scene.pbConfirm(ticked.length == 1 ? _INTL("Keep this move?") : _INTL("Keep these {1} moves?", ticked.length))
            ret = ticked.dup
            break
          end
        end
        scene.pbEndScene
      }
      return ret
    end

    def self.choose_moves(fused, other, ss)
      level = calculateFusedPokemonLevel(fused.level, other.level, ss)
      list = move_list(fused, other, level)
      return false if list.empty?
      picked = pick_moves(fused, list)
      return false unless picked
      fused.moves = picked.map { |m| Pokemon::Move.new(m) }
      return true
    end

    #---------------------------------------------------------------------------
    # Widescreen: black bars over the side margins while the fusing screens
    # (512 px, centred) are up, so the map and menus behind don't show there
    #---------------------------------------------------------------------------
    def self.with_bars
      bars = nil
      if defined?(KIF::Widescreen) && KIF::Widescreen.active? && (pad = KIF::Widescreen.pad_x) > 0
        vp = KIF::Widescreen.full_width { Viewport.new(0, 0, Graphics.width, Graphics.height) }
        vp.z = 999_999
        bars = [vp]
        [0, pad + 512].each do |x|
          s = Sprite.new(vp)
          s.bitmap = Bitmap.new(Graphics.width - 512 - pad, Graphics.height)
          s.bitmap.fill_rect(0, 0, s.bitmap.width, s.bitmap.height, Color.new(0, 0, 0))
          s.x = x
          bars << s
        end
      end
      return yield
    ensure
      if bars
        bars[1..-1].each { |s| s.bitmap.dispose; s.dispose }
        bars[0].dispose
      end
    end

    #---------------------------------------------------------------------------
    # The Types screen (step 1): head/body order (the sprite) and both types
    #---------------------------------------------------------------------------
    class TypesScreen
      # C-FUSION-02 (ZZ_Extras) loads after this folder: looked up when used
      def fs; KIF::FusionScreen; end
      ROWS = 8         # effect lines on one page
      BOX = [32, 40]   # sprite box corner
      ROW_Y = [34, 92, 150]
      ROW_H = 54

      attr_reader :row, :picks, :page, :side

      # pokemon / poke2 as selectFusion gets them. Side 0 is PIF's left
      # fusion (body poke2, head pokemon), side 1 the other order.
      def initialize(pokemon, poke2, ss)
        @pair = [pokemon, poke2]
        @ss = ss
        @level = calculateFusedPokemonLevel(poke2.level, pokemon.level, ss)
        @pool = KIF::FusionBuilder.pool(pokemon, poke2)
        @side = 0
        @picks = default_picks
        @row = 0
        @page = 0
      end

      def body; @side == 0 ? @pair[1] : @pair[0]; end
      def head; @side == 0 ? @pair[0] : @pair[1]; end

      def dex
        return body.species_data.id_number * NB_POKEMON + head.species_data.id_number   # a number, as C-FUSION-02 uses
      end

      # PIF's typing for this fusion, as picks
      def default_picks
        sd = GameData::Species.get(dex)
        find = proc { |t| p = @pool.find { |x| x[0] == t }; p && [p[1], p[2]] }
        a = find.call(sd.type1) || [@pool[0][1], @pool[0][2]]
        b = (sd.type2 && sd.type2 != sd.type1) ? find.call(sd.type2) : nil
        return [a, b]
      end

      def type_of(pick)
        return nil unless pick
        return @pool.find { |x| x[1].equal?(pick[0]) && x[2] == pick[1] }[0]
      end

      def types
        return [type_of(@picks[0]), type_of(@picks[1])]
      end

      def options(row)
        list = @pool.map { |x| [x[1], x[2]] }
        return row == 2 ? list + [nil] : list
      end

      def ghost
        g = fs.ghost(body, head, dex, @level, @ss)
        g.kif_fusion_types = KIF::FusionBuilder.refs(@picks, body)
        return g
      end

      # What selectFusion returns: the body (PIF's callers name it
      # "selectedHead" and pass it to pbFuse as the body) and its sprite
      def result
        b = getBodyID(dex)
        sprite = BattleSpriteLoader.new.obtain_fusion_pif_sprite(getHeadID(dex, b), b) rescue nil
        return [body, sprite]
      end

      #-------------------------------------------------------------------------
      def move_row(dir = 1)
        @row = (@row + dir) % 3
      end

      def cycle(dir)
        if @row == 0
          same = (@picks == default_picks)
          @side = 1 - @side
          @picks = default_picks if same   # untouched types follow PIF's typing of the new order
          refresh_sprite
        else
          slot = @row - 1
          list = options(@row)
          cur = @picks[slot]
          i = list.index { |o| o.nil? ? cur.nil? : (cur && o[0].equal?(cur[0]) && o[1] == cur[1]) } || 0
          @picks[slot] = list[(i + dir) % list.length]
        end
        @page = 0
      end

      # Effect lines: doubled note, weaknesses, resistances, immunities
      def effect_lines
        t1, t2 = types
        lines = []
        lines << _INTL("Doubled: STAB x2 (Adaptability x3), weaknesses and resistances count twice.") if t2 && t2 == t1
        groups = Hash.new { |h, k| h[k] = [] }
        GameData::Type.each do |ty|
          next if ty.pseudo_type
          groups[KIF::FusionBuilder.mult(ty.id, t1, t2).to_f] << ty.name
        end
        [[4.0, _INTL("Weak x4")], [2.0, _INTL("Weak x2")], [0.25, _INTL("Resists x1/4")],
         [0.5, _INTL("Resists x1/2")], [0.0, _INTL("Immune")]].each do |m, l|
          lines << _INTL("{1}: {2}", l, groups[m].join(", ")) if groups[m].any?
        end
        return lines
      end

      #-------------------------------------------------------------------------
      def open
        full = defined?(KIF::Widescreen) ? proc { |&b| KIF::Widescreen.full_width(&b) } : proc { |&b| b.call }
        @bgvp = full.call { Viewport.new(0, 0, Graphics.width, Graphics.height) }
        @bgvp.z = 99999
        @bg = Sprite.new(@bgvp)
        @bg.bitmap = Bitmap.new(Graphics.width, Graphics.height)
        @bg.bitmap.fill_rect(0, 0, Graphics.width, Graphics.height, Color.new(16, 24, 24))   # opaque: the map does not show through
        @vp = Viewport.new(0, 0, Graphics.width, Graphics.height)   # Widescreen centres it
        @vp.z = 100000
        @box = Sprite.new(@vp)
        @box.bitmap = Bitmap.new(fs::BOX_W, fs::BOX_H)
        b = @box.bitmap
        b.fill_rect(4, 0, fs::BOX_W - 8, fs::BOX_H, fs::MENU_BORDER)
        b.fill_rect(0, 4, fs::BOX_W, fs::BOX_H - 8, fs::MENU_BORDER)
        b.fill_rect(2, 2, fs::BOX_W - 4, fs::BOX_H - 4, fs::MENU_BORDER)
        b.fill_rect(4, 4, fs::BOX_W - 8, fs::BOX_H - 8, fs::MENU_FILL)
        @box.x, @box.y = BOX
        @mon = Sprite.new(@vp)
        @mon.z = 1
        @abs = {}
        refresh_sprite
        @types = AnimatedBitmap.new("Graphics/Pictures/types")
        @ov = BitmapSprite.new(512, 384, @vp)
        @ov.z = 2
        draw
      end

      def refresh_sprite
        return unless @mon
        @abs[dex] ||= fs.sprite_bitmap(dex, body, head)
        fs.place_sprite(@mon, @abs[dex], BOX[0], BOX[1])
        fs.apply_tint(@mon, dex) if @mon.bitmap
      end

      def close
        [@ov, @mon, @box, @bg].each do |s|
          next unless s
          s.bitmap.dispose if s.bitmap && s != @mon && !s.bitmap.disposed? rescue nil
          s.dispose unless s.disposed?
        end
        (@abs || {}).each_value { |ab| ab.dispose if ab rescue nil }
        @types.dispose if @types
        [@vp, @bgvp].each { |v| v.dispose if v && !v.disposed? }
        @ov = @mon = @box = @bg = @abs = @types = @vp = @bgvp = nil
      end

      def panel(o, x, y, w, h)
        o.fill_rect(x + 2, y, w - 4, h, fs::PANEL)
        o.fill_rect(x, y + 2, 2, h - 4, fs::PANEL)
        o.fill_rect(x + w - 2, y + 2, 2, h - 4, fs::PANEL)
      end

      def chip(o, type, x, y)
        o.blt(x, y, @types.bitmap, Rect.new(0, GameData::Type.get(type).id_number * 28, 64, 28))
      end

      def wrap(o, s, w)
        out, cur = [], ""
        s.split(" ").each do |word|
          t = cur.empty? ? word : "#{cur} #{word}"
          if o.text_size(t).width > w && !cur.empty?
            out << cur
            cur = word
          else
            cur = t
          end
        end
        out << cur
        return out
      end

      def draw
        o = @ov.bitmap
        o.clear
        t1, t2 = types
        g = ghost
        # title bar
        o.fill_rect(0, 0, 512, 30, fs::HINT_BG)
        pbSetSystemFont(o)
        pbDrawTextPositions(o, [[_INTL("Fusion"), 12, 2, 0, fs::WHITE, fs::GREY],
                                [_INTL("1/3"), 500, 2, 1, fs::LABEL, fs::GREY]])
        # name, level and types under the sprite (nothing inside the box)
        pbDrawTextPositions(o, [[g.speciesName, 120, 204, 2, fs::WHITE, fs::GREY]])
        pbSetSmallFont(o)
        pbDrawTextPositions(o, [[_INTL("Lv. {1}", @level), 120, 226, 2, fs::LABEL, fs::DARK]])
        if t2
          chip(o, t1, 52, 252)
          chip(o, t2, 124, 252)
        else
          chip(o, t1, 88, 252)
        end
        # stats: the Fusion BaseStats setting and every mode, as they will be
        panel(o, 16, 288, 224, 82)
        base = g.respond_to?(:kif_effective_base_stats) ? g.kif_effective_base_stats : g.baseStats
        vals = { :HP => g.totalhp, :ATTACK => g.attack, :DEFENSE => g.defense,
                 :SPECIAL_ATTACK => g.spatk, :SPECIAL_DEFENSE => g.spdef, :SPEED => g.speed }
        text = []
        total = 0
        fs::STATS.each_with_index do |(id, label), i|
          cx = 24 + (i / 3) * 110
          cy = 291 + (i % 3) * 18
          text << [label, cx, cy - 7, 0, fs::LABEL, fs::DARK]
          text << [vals[id].to_s, cx + 68, cy - 7, 1, fs::WHITE, fs::DARK]
          bv = base[id] || 0
          total += bv
          o.fill_rect(cx + 72, cy + 5, 31, 6, fs::BAR_BG)
          o.fill_rect(cx + 72, cy + 5, [[bv * 30 / 150, 30].min, 1].max, 6, fs.bar_color(bv))
        end
        text << [_INTL("Base total {1}   Rating {2}", total, KIF::FusionBuilder.rating(total)), 128, 343, 2, fs::TOTAL, fs::DARK]
        pbDrawTextPositions(o, text)
        # the three rows: head/body (the sprite), Type 1, Type 2
        ROW_Y.each_with_index do |y, i|
          panel(o, 256, y, 240, ROW_H)
          if @row == i
            o.fill_rect(256, y, 240, 2, fs::TOTAL); o.fill_rect(256, y + ROW_H - 2, 240, 2, fs::TOTAL)
            o.fill_rect(256, y, 2, ROW_H, fs::TOTAL); o.fill_rect(494, y, 2, ROW_H, fs::TOTAL)
          end
          pbSetSystemFont(o)
          pbDrawTextPositions(o, [["<", 266, y + 14, 0, fs::WHITE, fs::DARK], [">", 476, y + 14, 0, fs::WHITE, fs::DARK]])
          pbSetSmallFont(o)
          if i == 0
            pbDrawTextPositions(o, [[_INTL("Head: {1}", head.speciesName), 286, y - 2, 0, fs::WHITE, fs::DARK],
                                    [_INTL("Body: {1}", body.speciesName), 286, y + 20, 0, fs::WHITE, fs::DARK]])
            next
          end
          pick = @picks[i - 1]
          label = i == 1 ? _INTL("Type 1") : _INTL("Type 2")
          label = _INTL("{1} from {2}", label, pick[0].speciesName) if pick
          pbDrawTextPositions(o, [[label, 286, y - 4, 0, fs::LABEL, fs::DARK]])
          if pick
            chip(o, type_of(pick), 286, y + 22)
          else
            pbSetSystemFont(o)
            pbDrawTextPositions(o, [[_INTL("None"), 290, y + 18, 0, fs::WHITE, fs::DARK]])
          end
        end
        # what it means, a page at a time
        ey = ROW_Y[2] + ROW_H + 4
        panel(o, 256, ey, 240, 370 - ey)
        pbSetSmallFont(o)
        rows = effect_lines.flat_map { |l| wrap(o, l, 222) }
        per = rows.length > ROWS ? ROWS - 1 : ROWS
        @pages = [(rows.length + per - 1) / per, 1].max
        @page = 0 if @page >= @pages
        shown = rows[@page * per, per] || []
        pbDrawTextPositions(o, shown.each_with_index.map { |r, i| [r, 266, ey - 2 + i * 18, 0, fs::WHITE, fs::DARK] })
        if @pages > 1
          more = _INTL("{1}: page {2}/{3}", KIF::Keys.name(Input::ACTION), @page + 1, @pages)
          pbDrawTextPositions(o, [[more, 486, ey - 2 + per * 18, 1, fs::LABEL, fs::DARK]])
        end
      end

      # [picks ([parent, slot] pairs), [body, sprite]], or nil when the fusion
      # is cancelled
      def run
        open
        loop do
          Graphics.update
          Input.update
          if Input.trigger?(Input::UP) || Input.trigger?(Input::DOWN)
            move_row(Input.trigger?(Input::UP) ? -1 : 1)
            pbPlayCursorSE
            draw
          elsif Input.repeat?(Input::LEFT) || Input.repeat?(Input::RIGHT)
            cycle(Input.repeat?(Input::LEFT) ? -1 : 1)
            pbPlayCursorSE
            draw
          elsif Input.trigger?(Input::ACTION) && @pages.to_i > 1
            @page = (@page + 1) % @pages
            pbPlayCursorSE
            draw
          elsif Input.trigger?(Input::USE)
            pbPlayDecisionSE
            return [@picks.map { |p| p && p.dup }, result]
          elsif Input.trigger?(Input::BACK)
            pbPlayCancelSE
            return nil
          end
        end
      ensure
        close
      end
    end
  end
end

#-------------------------------------------------------------------------------
# The Types screen replaces PIF's sprite choice on every fusing path: it
# returns what PIF's preview returned (the body, then its sprite)
#-------------------------------------------------------------------------------
alias kif_fb_selectFusion selectFusion unless Object.method_defined?(:kif_fb_selectFusion) || Object.private_method_defined?(:kif_fb_selectFusion)

def selectFusion(pokemon, poke2, supersplicers = false)
  fb = KIF::FusionBuilder
  fb.pending = nil
  return kif_fb_selectFusion(pokemon, poke2, supersplicers) unless fb.offer?(pokemon, poke2)
  ret = fb.with_bars { fb::TypesScreen.new(pokemon, poke2, supersplicers).run }
  return -1, nil unless ret
  fb.pending = { :pair => [pokemon, poke2], :picks => ret[0], :ss => supersplicers }
  return ret[1]
end

# The pick lives only for the fusion it was made for
alias kif_fb_pbFuse pbFuse unless Object.method_defined?(:kif_fb_pbFuse) || Object.private_method_defined?(:kif_fb_pbFuse)

def pbFuse(pokemon_body, pokemon_head, *args)
  fb = KIF::FusionBuilder
  return kif_fb_pbFuse(pokemon_body, pokemon_head, *args) unless fb.pending_for(pokemon_body, pokemon_head)
  return fb.with_bars { kif_fb_pbFuse(pokemon_body, pokemon_head, *args) }
ensure
  KIF::FusionBuilder.pending = nil
end

class PokemonFusionScene
  module KIFFusionBuilderScene
    # Called right after the species changed, only for the player's fusions
    def pbChooseAbility(*args)
      KIF::FusionBuilder.apply(@pokemon1, @pokemon2)
      return super
    end

    # Widescreen: PIF makes the message box Graphics.width wide inside the
    # centred 512 px viewport, so it ran past the screen's right edge
    def pbStartScreen(*args)
      ret = super
      w = @sprites && @sprites["msgwindow"]
      w.width = 512 if w && Graphics.width > 512 && w.respond_to?(:width=)
      return ret
    end
  end
  prepend KIFFusionBuilderScene
end

# Step 4: the Change moves screen instead of PIF's move choice
alias kif_fb_setFusionMoves setFusionMoves unless Object.method_defined?(:kif_fb_setFusionMoves) || Object.private_method_defined?(:kif_fb_setFusionMoves)

def setFusionMoves(fusedPoke, poke2, *args)
  pd = KIF::FusionBuilder.pending_for(fusedPoke, poke2)
  return kif_fb_setFusionMoves(fusedPoke, poke2, *args) unless pd
  clearUIForMoves if @sprites   # inside the fusion scene (self), as PIF calls it
  KIF::FusionBuilder.er_ability_first(fusedPoke)
  return if KIF::FusionBuilder.choose_moves(fusedPoke, poke2, pd[:ss])
  kif_fb_setFusionMoves(fusedPoke, poke2, *args)   # backed out with no move: PIF's choice
end

module KIF
  module FusionBuilder
    @er_done = nil
    class << self
      attr_accessor :er_done
    end

    # KIF-ER takes the ability row off PIF's screen and opens its own ability
    # screen once the whole fusion is over (after the moves). In the builder
    # the ability comes before the moves: open it here, and skip it once
    # when KIF-ER's hook gets to it.
    def self.er_ability_first(fused)
      return false unless defined?(KIFER) && KIFER.respond_to?(:fusion_row_hidden) &&
                          KIFER.respond_to?(:fusion_ability_picker) && KIFER.fusion_row_hidden
      sc = KIFER.singleton_class
      unless sc.method_defined?(:kif_fb_fusion_ability_picker)
        sc.send(:alias_method, :kif_fb_fusion_ability_picker, :fusion_ability_picker)
        KIFER.define_singleton_method(:fusion_ability_picker) do |f, *a|
          if KIF::FusionBuilder.er_done && KIF::FusionBuilder.er_done.equal?(f)
            KIF::FusionBuilder.er_done = nil
            return nil
          end
          kif_fb_fusion_ability_picker(f, *a)
        end
      end
      @er_done = nil
      KIFER.fusion_ability_picker(fused)
      @er_done = fused
      return true
    rescue StandardError => e
      KIF.log("Fusion builder: KIF-ER ability screen first failed: #{e.class}: #{e.message}")
      return false
    end
  end
end
