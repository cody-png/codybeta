#===============================================================================
# F-POKE-06 (part) – Evolution tree in the Pokédex entry box (port addition,
# laid out like Bulbapedia's Poliwag and Eevee charts)
#
# Option "Dex Evolutions" (Others, global):
#   Credits Box (default) – the text lines of DexEvolutions.rb replace the
#                           sprite/entry credits (unchanged).
#   Entry Box             – Run (ACTION) cycles the Pokédex entry box:
#                           entry text -> evolution chart -> entry text.
#                           For a fusion: entry -> head's line -> body's line.
# The chart shows the whole family from its first stage, with the species
# you're viewing outlined in green. Arrows carry how the evolution happens
# with the item's icon (Rare Candy for levels, Soothe Bell for friendship, the
# stone / held item for item methods).
#   Up to two end branches (Poliwag: Poliwrath / Politoed): left to right.
#   More branches (Eevee): the stages up to the branching one on top, its
#   evolutions in a row below, four per page; Confirm (C) turns the page.
#   Several ways to evolve into the same species are one branch ("or ...").
#===============================================================================
KIF::Options.define(:dexevoview, 0, :global)

KIF::Options.add(:others, :global) {
  EnumOption.new(_INTL("Dex Evolutions"), [_INTL("Credits Box"), _INTL("Entry Box")],
                 proc { $PokemonSystem.dexevoview },
                 proc { |value| $PokemonSystem.dexevoview = value },
                 [_INTL("Run on the Pokédex info page swaps the credits for evolution lines"),
                  _INTL("Run on the Pokédex info page shows an evolution chart in the entry box")])
}

module KIF
  module DexTree
    BOX_X = 36
    BOX_Y = 242
    BOX_W = 440
    BOX_H = 124
    GREEN = [32, 168, 64]
    PER_PAGE = 4

    @state = 0    # 0 entry text, 1 chart (head line), 2 body line (fusions)
    @page = 0
    class << self
      attr_accessor :state, :page
    end

    def self.entry_mode?
      return $PokemonSystem && $PokemonSystem.dexevoview.to_i == 1
    end

    def self.showing?
      return entry_mode? && @state > 0
    end

    #---------------------------------------------------------------------------
    # Family data
    #---------------------------------------------------------------------------
    def self.root_of(species)
      sp = species
      10.times do
        prev = GameData::Species.get(sp).get_previous_species
        break if prev.nil? || prev == sp
        sp = prev
      end
      return sp
    end

    # { :sp => Symbol, :kids => [[node, method, param], ...] }
    # Same species listed more than once (several ways to evolve into it) is
    # one branch; the other ways are kept in :alts and shown as "or ...".
    def self.tree(species, depth = 0, seen = [])
      data = GameData::Species.get(species)
      node = { :sp => data.species, :kids => [] }
      return node if depth > 3 || seen.include?(data.species)
      seen += [data.species]
      data.get_evolutions(true).each do |evo|
        target = (GameData::Species.get(evo[0]).species rescue nil)
        next if target.nil? || seen.include?(target)
        if (same = node[:kids].find { |k| k[0][:sp] == target })
          (same[3] ||= []) << [evo[1], evo[2]]
          next
        end
        node[:kids] << [tree(target, depth + 1, seen), evo[1], evo[2]]
      end
      return node
    end

    # Label of a branch, with its other methods as "or ...". Returns
    # [lines, icons]: one icon per way that has one (Machoke: Rare Candy for
    # "Lv 40" and the Linking Cord for "or Linking Cord").
    def self.branch_label(kid_entry)
      lines, icon = method_label(kid_entry[1], kid_entry[2])
      icons = [icon]
      alts = kid_entry[3]
      if alts && !alts.empty?
        alt_lines, alt_icon = method_label(alts[0][0], alts[0][1])
        lines = [lines.join(" "), _INTL("or {1}", alt_lines.join(" "))]
        icons << alt_icon
      end
      icons = icons.compact.uniq
      return [lines, icons]
    end

    ICON_STEP = 26   # one item icon (24) + a 2 px gap

    def self.leaves(node)
      return 1 if node[:kids].empty?
      return node[:kids].sum { |k| leaves(k[0]) }
    end

    def self.depth(node)
      return 1 if node[:kids].empty?
      return 1 + node[:kids].map { |k| depth(k[0]) }.max
    end

    # Every method is read from the game's own evolution data (PIF 6.8.2
    # 010_Data/001_Hardcoded data/007_Evolution.rb), never from outside lists.
    WHEN = { "Day" => "day", "Night" => "night", "Morning" => "morning",
             "Afternoon" => "afternoon", "Evening" => "evening", "Male" => "♂", "Female" => "♀",
             "NoWeather" => "no weather", "Sun" => "sun", "Rain" => "rain", "Snow" => "snow",
             "Sandstorm" => "sandstorm", "Cycling" => "cycling", "Surfing" => "surfing",
             "Diving" => "diving", "Darkness" => "darkness", "DarkInParty" => "Dark ally" }

    def self.when_word(method)
      WHEN.keys.sort_by { |k| -k.length }.each { |k| return WHEN[k] if method.to_s.end_with?(k) }
      return nil
    end

    def self.iname(item)
      return KIF::DexEvolutions.item_name(item)
    end

    # "Thunder Stone" -> ["Thunder", "Stone"] (split at the middle space)
    def self.two_lines(text)
      words = text.split(" ")
      return [text] if words.length < 2
      best = (1...words.length).min_by { |i| (words[0...i].join(" ").length - words[i..-1].join(" ").length).abs }
      return [words[0...best].join(" "), words[best..-1].join(" ")]
    end

    def self.type_name(t)
      return GameData::Type.get(t).name
    rescue
      return t.to_s
    end

    def self.sp_name(sp)
      return GameData::Species.get(sp).name
    rescue
      return sp.to_s
    end

    # [[up to 2 short lines], item icon or nil] for an evolution method
    def self.method_label(method, param)
      m = method.to_s
      w = when_word(method)
      case method
      when :AttackGreater then return [[_INTL("Lv {1}", param), _INTL("Atk > Def")], :RARECANDY]
      when :DefenseGreater then return [[_INTL("Lv {1}", param), _INTL("Def > Atk")], :RARECANDY]
      when :AtkDefEqual then return [[_INTL("Lv {1}", param), _INTL("Atk = Def")], :RARECANDY]
      when :Silcoon, :Cascoon then return [[_INTL("Lv {1}", param), _INTL("random")], :RARECANDY]
      when :Ninjask then return [[_INTL("Lv {1}", param)], :RARECANDY]
      when :Shedinja then return [[_INTL("Lv {1}", param), _INTL("spare slot")], :RARECANDY]
      when :HappinessMoveType then return [[type_name(param)], :SOOTHEBELL]
      when :HappinessMove then return [[KIF::DexEvolutions.move_name(param)], :SOOTHEBELL]
      when :HappinessHoldItem, :ItemHappiness then return [[iname(param), _INTL("Friendship")], param]
      when :HoldItemHappiness then return [[_INTL("Hold {1}", iname(param)), _INTL("Friendship")], param]
      when :Beauty then return [[_INTL("Beauty {1}", param)], nil]
      when :HasMove then return [[_INTL("Knows"), KIF::DexEvolutions.move_name(param)], nil]
      when :HasMoveType then return [[_INTL("{1} move", type_name(param))], nil]
      when :HasInParty then return [[_INTL("With"), sp_name(param)], nil]
      when :Location then return [[_INTL("Location")], nil]
      when :Region then return [[_INTL("Region")], nil]
      when :TradeItem then return [[_INTL("Trade"), iname(param)], param]
      when :TradeSpecies then return [[_INTL("Trade for"), sp_name(param)], nil]
      end
      if m.start_with?("Level")
        return [[_INTL("Lv {1}", param), w].compact, :RARECANDY]
      elsif m.start_with?("Happiness") || method == :MaxHappiness
        return [[w].compact, :SOOTHEBELL]
      elsif m.start_with?("Trade")
        return [[_INTL("Trade"), w].compact, nil]
      elsif m.start_with?("Item")
        # the item is spelled out: "Moon Stone"
        return [(w ? [iname(param), w] : two_lines(iname(param))), param]
      elsif m.include?("HoldItem")
        return [(w ? [_INTL("Hold {1}", iname(param)), w] : [_INTL("Hold"), iname(param)]), param]
      end
      return [[KIF::DexEvolutions.method_text(method, param)], nil]
    end

    #---------------------------------------------------------------------------
    # Layout: returns [commands, page count]. Commands:
    #   [:icon, species, x, y, size]   [:item, item, x, y, size]
    #   [:text, string, x, y, align]   [:arrow, x1, y1, x2, y2]
    #   [:rect, x, y, w, h]            (green outline)
    # width: proc { |string| pixel width in the small font }
    #---------------------------------------------------------------------------
    def self.layout(root, current, page, width)
      if leaves(root) <= 2 && depth(root) <= 3
        return [horizontal(root, current, width), 1]
      end
      return vertical(root, current, page, width)
    end

    def self.fit(text, max, width)
      return text if width.call(text) <= max
      t = text.dup
      t = t[0...-1] while t.length > 1 && width.call(t + "..") > max
      return t + ".."
    end

    def self.node_cmds(cmds, sp, x, y, size, node_w, current, width)
      cmds << [:icon, sp, x + (node_w - size) / 2, y, size]
      name = fit(GameData::Species.get(sp).name, node_w, width)
      cmds << [:text, name, x + node_w / 2, y + size - 2, 2]
      cmds << [:rect, x - 2, y - 1, node_w + 4, size + 18] if sp == current
    end

    def self.horizontal(root, current, width)
      cmds = []
      cols = depth(root)
      node_w = 100
      if cols == 1
        node_cmds(cmds, root[:sp], BOX_X + (BOX_W - node_w) / 2, BOX_Y + 12, 48, node_w, current, width)
        cmds << [:text, _INTL("Does not evolve"), BOX_X + BOX_W / 2, BOX_Y + 88, 2]
        return cmds
      end
      gap = (BOX_W - cols * node_w) / (cols - 1)
      two_rows = leaves(root) == 2
      size = two_rows ? 44 : 48
      row_y = two_rows ? [BOX_Y, BOX_Y + 62] : [BOX_Y + 29]
      place = lambda do |node, col, first_leaf|
        rows = (first_leaf...(first_leaf + leaves(node))).to_a
        y = rows.map { |r| row_y[r] }.sum / rows.length
        x = BOX_X + col * (node_w + gap)
        node_cmds(cmds, node[:sp], x, y, size, node_w, current, width)
        leaf = first_leaf
        node[:kids].each do |entry|
          kid = entry[0]
          kn = leaves(kid)
          krows = (leaf...(leaf + kn)).to_a
          ky = krows.map { |r| row_y[r] }.sum / krows.length
          x1 = x + node_w / 2 + size / 2 + 2
          y1 = y + size / 2
          x2 = x + node_w + gap + node_w / 2 - size / 2 - 4
          y2 = ky + size / 2
          cmds << [:arrow, x1, y1, x2, y2]
          lines, icons = branch_label(entry)
          diag = (y1 != y2)
          limit = diag ? gap + node_w - 24 - icons.length * ICON_STEP : x2 - x1 + 20
          lines = lines.map { |l| fit(l, limit, width) }
          mx = (x1 + x2) / 2
          my = (y1 + y2) / 2
          if y1 == y2 && !two_rows
            ix = mx - (icons.length * ICON_STEP - 2) / 2
            icons.each_with_index { |ic, i| cmds << [:item, ic, ix + i * ICON_STEP, my - 26, 24] }
            # the second line sits on the row of the species names: keep it in
            # the free space between the two names
            left_name  = fit(GameData::Species.get(node[:sp]).name, node_w, width)
            right_name = fit(GameData::Species.get(kid[:sp]).name, node_w, width)
            band_l = x + node_w / 2 + width.call(left_name) / 2 + 4
            band_r = x + node_w + gap + node_w / 2 - width.call(right_name) / 2 - 4
            lines.each_with_index do |l, i|
              if i == 0
                cmds << [:text, l, mx, my + 2, 2]
              else
                cmds << [:text, fit(l, band_r - band_l, width), (band_l + band_r) / 2, my + 2 + i * 18, 2]
              end
            end
          else
            # diagonal (or two-row): icon and text side by side, outside the line
            up = y2 < y1
            straight = (y1 == y2)
            isz = straight ? 20 : 24   # two-row straight arrows: label just above the line
            tw = lines.map { |l| width.call(l) }.max || 0
            rowh = [icons.empty? ? 0 : isz, lines.length * 18].max
            # branches: the label sits in the free band above (upper branch) or
            # below (lower branch) the arrows, ending where the child's column
            # starts (the parent's column is free there: the parent sits mid-way)
            top = straight ? my - 2 - rowh : (up ? BOX_Y : BOX_Y + BOX_H - rowh)
            top = [[top, BOX_Y].max, BOX_Y + BOX_H - rowh].min
            bw = icons.length * (isz + 2) + tw
            lx = straight ? mx - bw / 2 : x + node_w + gap - 4 - bw
            icons.each do |ic|
              cmds << [:item, ic, lx, top + (rowh - isz) / 2, isz]
              lx += isz + 2
            end
            lines.each_with_index { |l, i| cmds << [:text, l, lx, top + (rowh - lines.length * 18) / 2 + i * 18, 0] }
          end
          place.call(kid, col + 1, leaf)
          leaf += kn
        end
      end
      place.call(root, 0, 0)
      return cmds
    end

    def self.vertical(root, current, page, width)
      cmds = []
      # the stages before the first branching stage form a chain on top
      chain = [[root, nil]]
      while chain[-1][0][:kids].length == 1
        chain << [chain[-1][0][:kids][0][0], chain[-1][0][:kids][0]]
      end
      branch = chain[-1][0]
      kids = branch[:kids]
      pages = [(kids.length + PER_PAGE - 1) / PER_PAGE, 1].max
      page = page % pages
      rsize = 32
      parts = []
      chain.each do |node, entry|
        if entry
          lines, _icons = branch_label(entry)
          parts << [:text, fit(lines.join(" "), 90, width) + " >"]
        end
        parts << [:node, node[:sp], GameData::Species.get(node[:sp]).name]
      end
      widths = parts.map { |p| p[0] == :text ? width.call(p[1]) + 6 : rsize + 4 + width.call(p[2]) + 6 }
      x = BOX_X + [(BOX_W - widths.sum) / 2, 0].max
      parts.each_with_index do |p, i|
        if p[0] == :text
          cmds << [:text, p[1], x, BOX_Y + 6, 0]
        else
          nw = width.call(p[2])
          cmds << [:icon, p[1], x, BOX_Y, rsize]
          cmds << [:text, p[2], x + rsize + 4, BOX_Y + 6, 0]
          cmds << [:rect, x - 2, BOX_Y - 1, rsize + 8 + nw, rsize + 2] if p[1] == current
        end
        x += widths[i]
      end
      slot = BOX_W / PER_PAGE
      size = 36
      shown = kids[page * PER_PAGE, PER_PAGE]
      offset = (PER_PAGE - shown.length) * slot / 2   # centre a short last row
      shown.each_with_index do |entry, i|
        kid = entry[0]
        sx = BOX_X + offset + i * slot
        lines, icons = branch_label(entry)
        iw = icons.length * 22
        lines = lines.first(2).map { |l| fit(l, slot - [iw + 2, 4].max, width) }
        tw = lines.map { |l| width.call(l) }.max || 0
        lx = sx + (slot - (tw + iw)) / 2
        ty = BOX_Y + 33 + (lines.length == 1 ? 9 : 0)
        icons.each do |ic|
          cmds << [:item, ic, lx, BOX_Y + 41, 20]
          lx += 22
        end
        lines.each_with_index { |l, j| cmds << [:text, l, lx, ty + j * 18, 0] }
        node_cmds(cmds, kid[:sp], sx + 2, BOX_Y + 70, size, slot - 4, current, width)
      end
      return [cmds, pages]
    end

    #---------------------------------------------------------------------------
    # Which family to show for the current state
    #---------------------------------------------------------------------------
    def self.subject(species_data)
      if species_data.is_a?(GameData::FusedSpecies) && species_data.head_pokemon && species_data.body_pokemon
        part = (@state == 2) ? species_data.body_pokemon : species_data.head_pokemon
        return [part.species, (@state == 2) ? _INTL("Body") : _INTL("Head")]
      end
      return [species_data.species, nil]
    end

    def self.fusion?(species_data)
      return species_data.is_a?(GameData::FusedSpecies) && species_data.head_pokemon && species_data.body_pokemon
    end

    # Run: entry -> chart (-> body chart for fusions) -> entry
    def self.advance(species_data)
      @page = 0
      if @state == 0
        @state = 1
      elsif @state == 1 && fusion?(species_data)
        @state = 2
      else
        @state = 0
      end
    end

    #---------------------------------------------------------------------------
    # Drawing
    #---------------------------------------------------------------------------
    @bitmaps = {}

    def self.bitmap(path)
      return nil unless path
      return @bitmaps[path] if @bitmaps[path] && !@bitmaps[path].disposed?
      @bitmaps[path] = KIF::UnreadableSprites.read(path)   # SDLError gets past rescue nil
      return @bitmaps[path]
    end

    # icons are only cached while the Pokédex entry is open
    def self.clear_bitmaps
      @bitmaps.each_value { |b| b.dispose if b && !b.disposed? }
      @bitmaps = {}
    end

    def self.draw_line(bmp, x1, y1, x2, y2, color)
      steps = [(x2 - x1).abs, (y2 - y1).abs, 1].max
      (0..steps).each do |i|
        x = x1 + (x2 - x1) * i / steps
        y = y1 + (y2 - y1) * i / steps
        bmp.fill_rect(x, y, 2, 2, color)
      end
    end

    def self.draw_arrow(bmp, x1, y1, x2, y2, color)
      draw_line(bmp, x1, y1, x2, y2, color)
      len = Math.sqrt((x2 - x1) ** 2 + (y2 - y1) ** 2)
      return if len <= 0
      ux = (x2 - x1) / len
      uy = (y2 - y1) / len
      [[-0.5, 1], [0.5, 1]].each do |side, _|
        hx = x2 - (ux * 8) + (-uy * 5 * (side < 0 ? -1 : 1))
        hy = y2 - (uy * 8) + (ux * 5 * (side < 0 ? -1 : 1))
        draw_line(bmp, x2, y2, hx.round, hy.round, color)
      end
    end

    def self.draw(bmp, species_data, current, base, shadow)
      sp, part_label = subject(species_data)
      root = tree(root_of(sp))
      pbSetSmallFont(bmp)
      width = proc { |t| bmp.text_size(t).width }
      cmds, pages = layout(root, sp, @page, width)
      @pages = pages
      green = Color.new(*GREEN)
      line = Color.new(base.red, base.green, base.blue)
      texts = []
      cmds.each do |c|
        case c[0]
        when :icon
          src = bitmap(GameData::Species.icon_filename(c[1]))
          # icons are 64x64 frames with empty margins: use the middle 48x48
          bmp.stretch_blt(Rect.new(c[2], c[3], c[4], c[4]), src, Rect.new(8, 8, 48, 48)) if src
        when :item
          src = bitmap(GameData::Item.icon_filename(c[1]))
          bmp.stretch_blt(Rect.new(c[2], c[3], c[4], c[4]), src, Rect.new(0, 0, src.width, src.height)) if src
        when :arrow
          draw_arrow(bmp, c[1], c[2], c[3], c[4], line)
        when :rect
          x, y, w, h = c[1], c[2], c[3], c[4]
          bmp.fill_rect(x, y, w, 2, green)
          bmp.fill_rect(x, y + h - 2, w, 2, green)
          bmp.fill_rect(x, y, 2, h, green)
          bmp.fill_rect(x + w - 2, y, 2, h, green)
        when :text
          texts << [c[1], c[2], c[3], c[4], base, shadow]
        end
      end
      pbDrawTextPositions(bmp, texts)
      pbSetSystemFont(bmp)
      return [part_label, pages]
    end

    def self.pages
      return @pages || 1
    end
  end
end

class PokemonPokedexInfo_Scene
  alias kif_tree_drawEntryText drawEntryText unless method_defined?(:kif_tree_drawEntryText)
  alias kif_tree_changeEntryPage changeEntryPage unless method_defined?(:kif_tree_changeEntryPage)
  alias kif_tree_pbEndScene pbEndScene unless method_defined?(:kif_tree_pbEndScene)

  def pbEndScene(*args)
    kif_tree_pbEndScene(*args)
  ensure
    KIF::DexTree.clear_bitmaps
    KIF::DexTree.state = 0   # the next entry opens on its text
    KIF::DexTree.page = 0
  end

  # The chart replaces the entry text (and its page number)
  def drawEntryText(overlay, species_data, *args)
    if KIF::DexTree.showing? && !@brief
      begin
        base = Color.new(88, 88, 80)
        shadow = Color.new(168, 184, 184)
        base, shadow = shadow, base if isDarkMode
        @kif_tree_info = KIF::DexTree.draw(overlay, species_data, nil, base, shadow)
      rescue => e
        KIF.log("Dex evolution chart failed: #{e.message}")
        KIF::DexTree.state = 0
        return kif_tree_drawEntryText(overlay, species_data, *args)
      end
      return
    end
    @kif_tree_info = nil
    return kif_tree_drawEntryText(overlay, species_data, *args)
  end

  # Confirm turns the chart's pages while it is shown
  def changeEntryPage(*args)
    if KIF::DexTree.showing? && !@brief
      return if KIF::DexTree.pages <= 1
      pbSEPlay("GUI sel cursor")
      KIF::DexTree.page = (KIF::DexTree.page + 1) % KIF::DexTree.pages
      reloadDexEntry
      return
    end
    return kif_tree_changeEntryPage(*args)
  end

  attr_reader :kif_tree_info
end
