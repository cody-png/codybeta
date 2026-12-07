#===============================================================================
# C-BATTLE-01 – Move effectiveness indicator
# Extras settings → Battles → "Move Effectiveness" (all saves, default On).
#
# Fight menu, for damaging moves only (foe names too long for the box
# scroll like a car radio display, one character every 0.3 s):
#   * a marker on each move button: green ▲ super effective, orange ▼ resisted,
#     grey ✕ no effect, nothing when neutral (pixel art at the game's 2x scale);
#   * the highlighted move's info box adds "Super eff." / "Resisted" /
#     "No effect" (single foe), or one line per foe with the multiplier
#     ("Gyarados x4", "Onix x0") when there are several foes.
# With several foes the marker shows the best result among them.
# Uses the battle's own type calculation (in-battle types, KIF type buffs,
# Scrappy, Ring Target, grounded Flying types, ...). Status moves show nothing.
# A foe disguised by Illusion counts as the Pokémon it copies (its types and
# ability), as Battle Info shows it, until the disguise breaks.
# A foe's ability counts from the start with Battle Info's Foe Info: All
# (default), with As seen once
# the battle has shown it (ability pop-up / message): its immunity
# counts – Levitate (Ground), Flash Fire, Volt/Water Absorb, Lightning Rod,
# Motor Drive, Sap Sipper, Storm Drain, Dry Skin, Soundproof, Bulletproof,
# Wonder Guard – unless the user has Mold Breaker / Teravolt / Turboblaze or
# the ability is suppressed. Air Balloon, Magnet Rise and Telekinesis (all
# announced in battle) make Ground moves show "No effect" too.
#===============================================================================
KIF::Options.define(:cody_effectiveness, 1, :global)

KIF::Options.add(:cody_battles, :global) {
  EnumOption.new(_INTL("Move Effectiveness"), [_INTL("Off"), _INTL("On")],
                 proc { $PokemonSystem.cody_effectiveness },
                 proc { |value| $PokemonSystem.cody_effectiveness = value },
                 [_INTL("The Fight menu doesn't show how effective moves are"),
                  _INTL("The Fight menu shows how effective each move is against the foe")])
}

module KIF
  module MoveEffect
    OUTLINE = Color.new(48, 48, 48)
    # result => [marker rows, marker colour, text, text base, text shadow]
    STYLE = {
      :super  => [["...o...", "..o#o..", ".o###o.", "o#####o", "ooooooo"],
                  Color.new(72, 184, 72), "Super eff.", Color.new(64, 176, 64), Color.new(160, 216, 160)],
      :resist => [["ooooooo", "o#####o", ".o###o.", "..o#o..", "...o..."],
                  Color.new(232, 128, 40), "Resisted", Color.new(224, 120, 24), Color.new(240, 200, 150)],
      :none   => [["oo...oo", "o#o.o#o", ".o#o#o.", "..o#o..", ".o#o#o.", "o#o.o#o", "oo...oo"],
                  Color.new(150, 150, 150), "No effect", Color.new(120, 120, 120), Color.new(200, 200, 200)]
    }
    RANK = { :none => 0, :resist => 1, :normal => 2, :super => 3 }

    def self.on?
      return $PokemonSystem && $PokemonSystem.cody_effectiveness.to_i == 1
    end

    def self.foes(battler)
      ret = []
      battler.eachOpposing { |b| ret << b } if battler
      return ret
    end

    # Type multiplier value (Effectiveness::NORMAL_EFFECTIVE = neutral), or nil
    def self.value(move, user, target)
      return nil if !move || !user || !target || move.statusMove?
      target = KIF::BattleInfo.face(target)   # a disguised foe: the Pokémon it copies
      boost = move.instance_variable_get(:@powerBoost)
      type = move.pbCalcType(user)
      move.instance_variable_set(:@powerBoost, boost)
      val = move.pbCalcTypeMod(type, user, target)
      immune = val && known_immunity?(move, type, user, target, val)
      val = ::Effectiveness::INEFFECTIVE if immune
      return val
    rescue => e
      KIF.log("Effectiveness check failed: #{e.message}")
      return nil
    end

    # Ability => move type it makes the holder immune to
    TYPE_IMMUNE = { :FLASHFIRE => :FIRE, :LIGHTNINGROD => :ELECTRIC, :MOTORDRIVE => :ELECTRIC,
                    :VOLTABSORB => :ELECTRIC, :SAPSIPPER => :GRASS, :STORMDRAIN => :WATER,
                    :WATERABSORB => :WATER, :DRYSKIN => :WATER }

    # Does the player know this battler's current ability? With Battle Info's
    # Foe Info: All (KIF::BattleInfo.show_all?) always, as Battle Info lists
    # it; with As seen once the battle has shown it. The main ability: mods
    # (KIF-ER's innates) add theirs by wrapping this. hasActiveAbility? last:
    # KIF-ER notes the innate it matches for the next pop-up
    def self.revealed?(battle, target, ability)
      if KIF::BattleInfo.show_all?
        return target.ability_id == ability && target.hasActiveAbility?(ability)
      end
      known = battle.instance_variable_get(:@cody_known_abilities)
      return false unless known && target.pokemon
      return known[target.pokemon.object_id] == ability && target.hasActiveAbility?(ability)
    end

    def self.known_immunity?(move, type, user, target, val)
      battle = target.battle
      return false if ::Effectiveness.ineffective?(val)
      # Ground moves vs floating foes (announced effects, or revealed Levitate)
      if type == :GROUND && !move.hitsFlyingTargets? && target.airborne?
        return true if target.hasActiveItem?(:AIRBALLOON)
        return true if target.effects[PBEffects::MagnetRise] > 0
        return true if target.effects[PBEffects::Telekinesis] > 0
        return true if revealed?(battle, target, :LEVITATE) && !user.hasMoldBreaker?
      end
      return false if user.hasMoldBreaker?
      ab = target.ability_id
      return false unless ab && revealed?(battle, target, ab)
      return true if TYPE_IMMUNE[ab] == type
      return true if ab == :SOUNDPROOF && move.soundMove?
      return true if ab == :BULLETPROOF && move.bombMove?
      return true if ab == :WONDERGUARD && !::Effectiveness.super_effective?(val)
      return false
    end

    def self.result(val)
      return nil if val.nil?
      return :none if ::Effectiveness.ineffective?(val)
      return :resist if ::Effectiveness.not_very_effective?(val)
      return :super if ::Effectiveness.super_effective?(val)
      return :normal
    end

    def self.multiplier_text(val)
      m = val.to_f / ::Effectiveness::NORMAL_EFFECTIVE
      return "x0" if m == 0
      return "x1/#{(1 / m).round}" if m < 1
      return "x#{m.round}"
    end

    LINE_WIDTH   = 88    # px available for a foe line (the box's white area is 92 px)
    SCROLL_HOLD  = 1.0   # s shown at the start and at the end of a scroll
    SCROLL_STEP  = 0.3   # s per character step

    def self.now
      return Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end

    # First character shown for a name that is `over` characters too long,
    # `t` seconds after the menu opened: hold, step one character at a time,
    # hold at the end, start again.
    def self.scroll_offset(over, t)
      return 0 if over <= 0
      cycle = SCROLL_HOLD * 2 + over * SCROLL_STEP
      t = t % cycle
      return 0 if t < SCROLL_HOLD
      return [((t - SCROLL_HOLD) / SCROLL_STEP).floor + 1, over].min
    end

    def self.draw_marker(bitmap, x, y, res)
      st = STYLE[res]
      return unless st
      st[0].each_with_index do |row, ry|
        row.each_char.with_index do |ch, rx|
          next if ch == "."
          bitmap.fill_rect(x + rx * 2, y + ry * 2, 2, 2, (ch == "o") ? OUTLINE : st[1])
        end
      end
    end
  end
end

class FightMenuDisplay
  alias cody_eff_refreshButtonNames refreshButtonNames unless method_defined?(:cody_eff_refreshButtonNames)
  alias cody_eff_refreshMoveData refreshMoveData unless method_defined?(:cody_eff_refreshMoveData)

  def refreshButtonNames
    cody_eff_refreshButtonNames   # PIF's errors stay PIF's
    cody_eff_markers
  end

  def cody_eff_markers
    return unless USE_GRAPHICS && KIF::MoveEffect.on? && @battler && @buttons
    foes = KIF::MoveEffect.foes(@battler)
    return if foes.empty?
    moves = @battler.moves
    @buttons.each_with_index do |button, i|
      next if !@visibility["button_#{i}"] || !moves[i]
      results = foes.map { |f| KIF::MoveEffect.result(KIF::MoveEffect.value(moves[i], @battler, f)) }.compact
      next if results.empty?
      best = results.max_by { |r| KIF::MoveEffect::RANK[r] }
      next if best == :normal
      KIF::MoveEffect.draw_marker(@pokemon_name_overlay.bitmap,
                                     button.x - self.x + 166, button.y - self.y + 12, best)
    end
  rescue => e
    KIF.log("Effectiveness markers failed: #{e.message}")
  end

  def refreshMoveData(move)
    @typeIcon.y = self.y + 20 if USE_GRAPHICS && @typeIcon
    cody_eff_refreshMoveData(move)   # PIF's errors stay PIF's
    @cody_lines = nil
    cody_eff_move_info(move)
  end

  def cody_eff_move_info(move)
    # the three-foe layout hid the icon directly; PIF only sets @visibility when a move is shown
    @typeIcon.visible = true if @typeIcon && !@typeIcon.disposed? && @visible && @visibility && @visibility["typeIcon"]
    return unless USE_GRAPHICS && move && KIF::MoveEffect.on? && @battler
    foes = KIF::MoveEffect.foes(@battler)
    return if foes.empty? || move.statusMove?
    bmp = @infoOverlay.bitmap
    if foes.length == 1
      res = KIF::MoveEffect.result(KIF::MoveEffect.value(move, @battler, foes[0]))
      st = KIF::MoveEffect::STYLE[res]
      return unless st
      pbSetSmallFont(bmp)
      pbDrawTextPositions(bmp, [[_INTL(st[2]), 448, 66, 2, st[3], st[4]]])
      pbSetNarrowFont(bmp)
    else
      # Several foes: PP and type icon move up, one line per foe. Names too
      # long for the box scroll like a car radio display.
      @typeIcon.y = self.y + 6
      @cody_pp = nil
      if move.total_pp > 0
        # PIF's low-PP colours, as with one foe (yellow / orange / red)
        f = [(4.0 * move.pp / move.total_pp).ceil, 3].min
        base, shadow = FightMenuDisplay::PP_COLORS[f * 2], FightMenuDisplay::PP_COLORS[f * 2 + 1]
        base, shadow = shadow, base if darkModeArt?("Graphics/Pictures/Battle/overlay_fight")
        @cody_pp = [_INTL("PP: {1}/{2}", move.pp, move.total_pp), 448, 26, 2, base, shadow]
      end
      pbSetSmallFont(bmp)
      @cody_lines = []
      # one line per foe; foes with the same name and result share a line
      # (three Ekans used to show three overlapping "Ekans x1/2" lines)
      entries = []
      foes.each do |f|
        val = KIF::MoveEffect.value(move, @battler, f)
        mult = KIF::MoveEffect.multiplier_text(val || ::Effectiveness::NORMAL_EFFECTIVE)
        name = f.name.to_s
        next if entries.any? { |e| e[0] == name && e[1] == mult }
        entries << [name, mult, val]
      end
      entries = entries.first(3)
      if entries.length > 2
        # three lines don't fit under the type icon: the move's type is
        # already the button's colour, so the icon makes room
        @typeIcon.visible = false
        @visibility["typeIcon"] = false if @visibility
        @cody_pp[2] = 6 if @cody_pp
        y = 23
        step = 17
      else
        y = 44
        step = 16
      end
      entries.each do |name, mult, val|
        res = KIF::MoveEffect.result(val) || :normal
        st = KIF::MoveEffect::STYLE[res]
        base = st ? st[3] : FightMenuDisplay::TEXT_BASE_COLOR
        shadow = st ? st[4] : FightMenuDisplay::TEXT_SHADOW_COLOR
        fit = name.length
        fit -= 1 while fit > 1 && bmp.text_size("#{name[0, fit]} #{mult}").width > KIF::MoveEffect::LINE_WIDTH
        @cody_lines << { :name => name, :fit => fit, :mult => mult, :y => y, :base => base, :shadow => shadow }
        y += step
      end
      pbSetNarrowFont(bmp)
      @cody_marquee_t0 = KIF::MoveEffect.now
      @cody_marquee_key = nil
      cody_eff_draw_lines(true)
    end
  rescue => e
    KIF.log("Effectiveness text failed: #{e.message}")
  end

  def cody_eff_draw_lines(force = false)
    return unless @cody_lines && @infoOverlay && !@infoOverlay.disposed?
    t = KIF::MoveEffect.now - (@cody_marquee_t0 || 0)
    offs = @cody_lines.map { |l| KIF::MoveEffect.scroll_offset(l[:name].length - l[:fit], t) }
    return if !force && offs == @cody_marquee_key
    @cody_marquee_key = offs
    bmp = @infoOverlay.bitmap
    bmp.clear
    lines = []
    lines << @cody_pp if @cody_pp
    @cody_lines.each_with_index do |l, i|
      lines << ["#{l[:name][offs[i], l[:fit]]} #{l[:mult]}", 448, l[:y], 2, l[:base], l[:shadow]]
    end
    pbSetSmallFont(bmp)
    pbDrawTextPositions(bmp, lines)
    pbSetNarrowFont(bmp)
  end

  alias cody_eff_update update unless method_defined?(:cody_eff_update)

  def update
    cody_eff_update
    begin
      return unless @cody_lines && @cody_lines.any? { |l| l[:fit] < l[:name].length }
      cody_eff_draw_lines
    rescue => e
      KIF.log("Effectiveness scroll failed: #{e.message}")
      @cody_lines = nil
    end
  end
end

#-------------------------------------------------------------------------------
# EBDX's fight menu (FightWindowEBDX: its own move buttons and no info box;
# PirateLady 2026-10-25: nothing showed). The same markers at the right end of
# each button's name (both its halves: highlighted and not), and the text in
# EBDX's own hint strip above the highlighted button (EBDX's type hint, off in
# KIF): "Super eff." etc. with one foe, one "Name xN" line per foe with
# several, stacked upwards. Same results as PIF's scene (in-battle types,
# abilities, Illusion).
#-------------------------------------------------------------------------------
if defined?(::FightWindowEBDX)
  class ::FightWindowEBDX
    alias cody_eff_ebdx_generateButtons generateButtons unless method_defined?(:cody_eff_ebdx_generateButtons) || private_method_defined?(:cody_eff_ebdx_generateButtons)
    alias cody_eff_ebdx_update update unless method_defined?(:cody_eff_ebdx_update) || private_method_defined?(:cody_eff_ebdx_update)

    EFF_MARK_X  = 170   # marker's left edge in each 198 px half (the name sits at 99)
    EFF_MARK_CY = 19    # the name's centre line in both halves
    EFF_BACK    = Color.new(0, 0, 0, 150)   # 660/007's fight bar colour

    def generateButtons
      cody_eff_ebdx_generateButtons
      @cody_eff_key = nil
      return unless KIF::MoveEffect.on? && @battler
      @showTypeAdvantage = false   # KIF's hint replaces EBDX's (singles only, move.type)
      cody_eff_ebdx_markers
    end

    def cody_eff_ebdx_markers
      foes = KIF::MoveEffect.foes(@battler)
      return if foes.empty? || !@button
      @nummoves.times do |i|
        btn = @button["#{i}"]
        move = @battler.moves[i]
        next unless btn && btn.bitmap && move
        results = foes.map { |f| KIF::MoveEffect.result(KIF::MoveEffect.value(move, @battler, f)) }.compact
        best = results.max_by { |r| KIF::MoveEffect::RANK[r] }
        next if best.nil? || best == :normal
        y = EFF_MARK_CY - KIF::MoveEffect::STYLE[best][0].length   # rows are 2 px
        [0, 198].each { |x0| KIF::MoveEffect.draw_marker(btn.bitmap, x0 + EFF_MARK_X, y, best) }
      end
    rescue => e
      KIF.log("Effectiveness markers (EBDX) failed: #{e.message}")
    end

    # [[text, colour], ...] for the highlighted move, as PIF's info box words it
    def cody_eff_ebdx_lines(move)
      return [] if !move || move.statusMove?
      foes = KIF::MoveEffect.foes(@battler)
      return [] if foes.empty?
      if foes.length == 1
        st = KIF::MoveEffect::STYLE[KIF::MoveEffect.result(KIF::MoveEffect.value(move, @battler, foes[0]))]
        return st ? [[_INTL(st[2]), st[1]]] : []
      end
      lines = []
      foes.each do |f|
        val = KIF::MoveEffect.value(move, @battler, f)
        text = "#{f.name} #{KIF::MoveEffect.multiplier_text(val || ::Effectiveness::NORMAL_EFFECTIVE)}"
        next if lines.any? { |l| l[0] == text }   # the same foe twice shares a line
        st = KIF::MoveEffect::STYLE[KIF::MoveEffect.result(val)]
        lines << [text, st ? st[1] : Color.white]
      end
      return lines.first(3)
    end

    def update
      cody_eff_ebdx_update
      cody_eff_ebdx_hint
    end

    def cody_eff_ebdx_hint
      return unless KIF::MoveEffect.on? && @battler && @typeInd && !@typeInd.disposed?
      btn = @button && @button["#{@index}"]
      return unless btn
      if @cody_eff_key != @index
        @cody_eff_key = @index
        lines = cody_eff_ebdx_lines(@battler.moves[@index])
        bmp = @typeInd.bitmap
        bmp.clear
        pbSetSmallFont(bmp)
        lines.each_with_index do |(text, colour), i|
          # on EBDX's translucent black (its fight bar's), so the lines stay
          # readable over the battle boxes they can reach in doubles
          w = [bmp.text_size(text).width + 10, 192].min
          bmp.fill_rect((192 - w) / 2, 24 * i + 4, w, 18, EFF_BACK)
          pbDrawOutlineText(bmp, 0, 24 * i + 5, 192, 24, text, colour, KIF::MoveEffect::OUTLINE, 1)
        end
        n = [lines.length, 1].max
        @typeInd.src_rect.set(0, 0, 192, 24 * n)
        @typeInd.oy = 16 + 24 * (n - 1)   # the last line where EBDX's own hint sits
        @cody_eff_count = lines.length
      end
      @typeInd.visible = @cody_eff_count.to_i > 0
      @typeInd.x = btn.x
      # a lower-row move: above its column's top button (EBDX's spot, the
      # raised button's top edge, would cover that button's name)
      top = @y && @y[@index % 2]
      @typeInd.y = top ? [btn.y, top].min : btn.y
    rescue => e
      KIF.log("Effectiveness hint (EBDX) failed: #{e.message}")
      @cody_eff_key = @index
      @cody_eff_count = 0
    end
  end
end

# (the record of abilities the battle has revealed lives in C-BATTLE-03
# Battle Info, which has no module, so it works with Graphical Changes Off)
