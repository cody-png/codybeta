#===============================================================================
# F-FUSION-04 – Fusion builder: the fusing flow (2026-12-01)
#
# Every way the player fuses (party, PC, Bag, DNA Splicers, Super Splicers,
# fusing a caught Pokémon) goes through selectFusion, then pbFuse ->
# PokemonFusionScene#pbFusionScreen. The flow is now:
#   1. Types screen (here): Type 1 and Type 2 from both parents' types.
#      Up/Down: row, Left/Right: type, C: next, X: cancel the fusion,
#      Shift: next page of weaknesses when they don't fit.
#   2. The two-box sprite screen (C-FUSION-02), showing the picked types.
#   3. The ability screen (PIF's, or KIF-ER's).
#   4. The Change moves screen (F-POKE-04's relearner): picks until the
#      fusion knows 4 moves, from both parents' moves, the fusion's level-up
#      moves up to its level, and egg moves when "Egg Moves" is On.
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

    # A C-FUSION-02 preview Pokémon gets the picked types
    def self.dress_ghost(g, body, head)
      pd = pending_for(body, head)
      g.kif_fusion_types = refs(pd[:picks], body) if pd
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
    # Moves: the Change moves screen until the fusion knows 4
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

    def self.choose_moves(fused, other, ss)
      level = calculateFusedPokemonLevel(fused.level, other.level, ss)
      list = move_list(fused, other, level)
      old = fused.moves.map { |m| m.clone }
      fused.moves = []
      loop do
        known = fused.moves.map { |m| m.id }
        left = list - known
        break if known.length >= Pokemon::MAX_MOVES || left.empty?
        learned = false
        pbFadeOutIn {
          screen = MoveRelearnerScreen.new(MoveRelearner_Scene.new)
          learned = screen.pbStartScreen(fused, left)
        }
        break unless learned
      end
      return !fused.moves.empty? || (fused.moves = old; false)
    end

    #---------------------------------------------------------------------------
    # The Types screen
    #---------------------------------------------------------------------------
    class TypesScreen
      # C-FUSION-02 (ZZ_Extras) loads after this folder: looked up when used
      def fs; KIF::FusionScreen; end
      ROWS = 10        # effect lines on one page
      BOX = [32, 40]   # sprite box corner

      attr_reader :row, :picks, :page

      # pokemon / poke2 as selectFusion gets them; the preview shows PIF's
      # first choice there (head pokemon, body poke2)
      def initialize(pokemon, poke2, ss)
        @head, @body, @ss = pokemon, poke2, ss
        @dex = @body.species_data.id_number * NB_POKEMON + @head.species_data.id_number   # a number, as C-FUSION-02 uses
        @level = calculateFusedPokemonLevel(@body.level, @head.level, ss)
        @pool = KIF::FusionBuilder.pool(@head, @body)
        @picks = default_picks
        @row = 0
        @page = 0
      end

      # PIF's typing for this fusion, as picks
      def default_picks
        sd = GameData::Species.get(@dex)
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
        return row == 1 ? list + [nil] : list
      end

      def ghost
        g = fs.ghost(@body, @head, @dex, @level, @ss)
        g.kif_fusion_types = KIF::FusionBuilder.refs(@picks, @body)
        return g
      end

      #-------------------------------------------------------------------------
      def move_row
        @row = 1 - @row
      end

      def cycle(dir)
        list = options(@row)
        i = list.index { |o| o == @picks[@row] || (o && @picks[@row] && o[0].equal?(@picks[@row][0]) && o[1] == @picks[@row][1]) } || 0
        @picks[@row] = list[(i + dir) % list.length]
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
        @ab = fs.sprite_bitmap(@dex, @body, @head)
        fs.place_sprite(@mon, @ab, BOX[0], BOX[1])
        fs.apply_tint(@mon, @dex) if @mon.bitmap
        @types = AnimatedBitmap.new("Graphics/Pictures/types")
        @ov = BitmapSprite.new(512, 384, @vp)
        @ov.z = 2
        draw
      end

      def close
        [@ov, @mon, @box, @bg].each do |s|
          next unless s
          s.bitmap.dispose if s.bitmap && s != @mon && !s.bitmap.disposed? rescue nil
          s.dispose unless s.disposed?
        end
        @ab.dispose if @ab rescue nil
        @types.dispose if @types
        [@vp, @bgvp].each { |v| v.dispose if v && !v.disposed? }
        @ov = @mon = @box = @bg = @ab = @types = @vp = @bgvp = nil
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
        pbDrawTextPositions(o, [[_INTL("Fusion: types"), 12, 2, 0, fs::WHITE, fs::GREY],
                                [_INTL("1/4"), 500, 2, 1, fs::LABEL, fs::GREY]])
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
        # the two type rows
        [_INTL("Type 1"), _INTL("Type 2")].each_with_index do |label, i|
          y = 44 + i * 64
          panel(o, 256, y, 240, 58)
          if @row == i
            o.fill_rect(256, y, 240, 2, fs::TOTAL); o.fill_rect(256, y + 56, 240, 2, fs::TOTAL)
            o.fill_rect(256, y, 2, 58, fs::TOTAL);  o.fill_rect(494, y, 2, 58, fs::TOTAL)
          end
          pbSetSmallFont(o)
          pbDrawTextPositions(o, [[label, 266, y - 2, 0, fs::LABEL, fs::DARK]])
          pbSetSystemFont(o)
          pbDrawTextPositions(o, [["<", 266, y + 22, 0, fs::WHITE, fs::DARK], [">", 360, y + 22, 0, fs::WHITE, fs::DARK]])
          pick = @picks[i]
          if pick
            chip(o, type_of(pick), 286, y + 24)
            pbSetSmallFont(o)
            pbDrawTextPositions(o, [[_INTL("from {1}", pick[0].speciesName), 486, y - 2, 1, fs::LABEL, fs::DARK]])
          else
            pbDrawTextPositions(o, [[_INTL("None"), 294, y + 22, 0, fs::WHITE, fs::DARK]])
          end
        end
        # what it means, a page at a time
        panel(o, 256, 176, 240, 194)
        pbSetSmallFont(o)
        rows = effect_lines.flat_map { |l| wrap(o, l, 222) }
        per = rows.length > ROWS ? ROWS - 1 : ROWS
        @pages = [(rows.length + per - 1) / per, 1].max
        @page = 0 if @page >= @pages
        shown = rows[@page * per, per] || []
        pbDrawTextPositions(o, shown.each_with_index.map { |r, i| [r, 266, 174 + i * 18, 0, fs::WHITE, fs::DARK] })
        if @pages > 1
          more = _INTL("{1}: page {2}/{3}", KIF::Keys.name(Input::ACTION), @page + 1, @pages)
          pbDrawTextPositions(o, [[more, 486, 174 + per * 18, 1, fs::LABEL, fs::DARK]])
        end
      end

      # The picks ([parent, slot] pairs), or nil when the fusion is cancelled
      def run
        open
        loop do
          Graphics.update
          Input.update
          if Input.trigger?(Input::UP) || Input.trigger?(Input::DOWN)
            move_row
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
            return @picks.map { |p| p && p.dup }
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
# Step 1 before PIF's sprite choice, on every fusing path
#-------------------------------------------------------------------------------
alias kif_fb_selectFusion selectFusion unless Object.method_defined?(:kif_fb_selectFusion) || Object.private_method_defined?(:kif_fb_selectFusion)

def selectFusion(pokemon, poke2, supersplicers = false)
  fb = KIF::FusionBuilder
  fb.pending = nil
  return kif_fb_selectFusion(pokemon, poke2, supersplicers) unless fb.offer?(pokemon, poke2)
  picks = fb::TypesScreen.new(pokemon, poke2, supersplicers).run
  return -1, nil unless picks
  fb.pending = { :pair => [pokemon, poke2], :picks => picks, :ss => supersplicers }
  ret = kif_fb_selectFusion(pokemon, poke2, supersplicers)
  fb.pending = nil unless ret.is_a?(Array) && ret[0].is_a?(Pokemon)
  return ret
end

# The pick lives only for the fusion it was made for
alias kif_fb_pbFuse pbFuse unless Object.method_defined?(:kif_fb_pbFuse) || Object.private_method_defined?(:kif_fb_pbFuse)

def pbFuse(pokemon_body, pokemon_head, *args)
  return kif_fb_pbFuse(pokemon_body, pokemon_head, *args)
ensure
  KIF::FusionBuilder.pending = nil
end

# PIF's own preview (Fusion Screen Off, or C-FUSION-02's fallback) draws the
# species' types: draw the picked ones instead
class FusionPreviewScreen
  module KIFFusionBuilderPreview
    def drawPokemonType(pokemon_id, viewport, x_pos = 192, y_pos = 264)
      fb = KIF::FusionBuilder
      pd = @poke1 && @poke2 && fb.pending_for(@poke1, @poke2)
      sd = pd && (GameData::Species.get(pokemon_id) rescue nil)
      return super unless sd.is_a?(GameData::FusedSpecies)
      body = (sd.body_pokemon.id_number == @poke1.species_data.id_number) ? @poke1 : @poke2
      t = fb.types_for(sd, fb.refs(pd[:picks], body))
      return super unless t
      viewport.z = 1000001
      overlay = BitmapSprite.new(Graphics.width, Graphics.height, viewport).bitmap
      typebitmap = AnimatedBitmap.new("Graphics/Pictures/types")
      list = (t[1] != t[0] || t[2]) ? [t[0], t[1]] : [t[0]]
      x = (list.length == 1) ? x_pos + 33 : x_pos
      list.each_with_index do |ty, i|
        overlay.blt(x + i * 66, y_pos, typebitmap.bitmap, Rect.new(0, GameData::Type.get(ty).id_number * 28, 64, 28))
      end
      typebitmap.dispose
      return viewport
    end
  end
  prepend KIFFusionBuilderPreview
end

class PokemonFusionScene
  module KIFFusionBuilderScene
    # Called right after the species changed, only for the player's fusions
    def pbChooseAbility(*args)
      KIF::FusionBuilder.apply(@pokemon1, @pokemon2)
      return super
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
