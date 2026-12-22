#===============================================================================
# Glossary – places from Data/KIF/glossary.txt (made from the maps when a
# version is released; not by hand):
#   place  map  name  tags    (terrain tags on it)      closed  maps nobody can get to
#   kind   id   map  extra  badges (a shop's)    kinds in GIVES (Pokémon) and SPOTS (items, moves)
#===============================================================================
module KIF
  module Glossary
    DATA_FILE = "Data/KIF/glossary.txt"
    GIVES = { "gift" => "Gift", "egg" => "Egg", "trade" => "In-game trade", "battle" => "Set battle",
              "fossil" => "Fossil", "lilypad" => "Under a lily pad" }.freeze
    SPOTS = { "shop" => "Sold here", "found" => "Item on the ground", "given" => "Given by someone" }.freeze
    POKE_MARTS = 357   # one map for every city's
    MARTS = { :PEWTER => "Pewter City", :CERULEAN => "Cerulean City", :VERMILLION => "Vermillion City", :LAVENDER => "Lavender Town",
              :CELADON => "Celadon City", :FUCHSIA => "Fuchsia City", :SAFFRON => "Saffron City", :CINNABAR => "Cinnabar Island",
              :CRIMSON => "Crimson City", :GOLDENROD => "Goldenrod City", :AZALEA => "Azalea Town", :VIOLET => "Violet City",
              :BLACKTHORN => "Blackthorn City", :CHERRYGROVE => "Cherrygrove City", :ECRUTEAK => "Ecruteak City" }.freeze

    module_function

    def places
      return @places ||= begin
        out = { :names => {}, :tags => {}, :closed => {}, :by => Hash.new { |h, k| h[k] = [] } }
        lines = File.file?(DATA_FILE) ? File.binread(DATA_FILE).force_encoding("UTF-8").split(/\r?\n/) : []
        lines.each do |l|
          next if l.start_with?("#")
          kind, a, b, c, e = l.split("\t")
          case kind
          when "place"
            out[:names][a.to_i] = b
            out[:tags][a.to_i] = c.to_s.split.map(&:to_i)
          when "closed" then a.split.each { |m| out[:closed][m.to_i] = true }
          else out[:by][[kind, a]] << [b.to_i, c.to_s, e.to_i]
          end
        end
        out
      end
    end

    # maps PIF's files can't lead to; diving goes through the map's own data
    def open_map?(map)
      return false unless places[:names][map]
      return true unless places[:closed][map]
      @dives ||= begin
        d = {}
        GameData::MapMetadata.each { |m| d[m.dive_map_id] = true if m.dive_map_id && !places[:closed][m.id] }
        d
      end
      return @dives[map] ? true : false
    end

    # Some tables are for grass or water their map doesn't have
    def ground_for?(map, type)
      data = GameData::EncounterType.get(type)
      tags = (places[:tags][map] || []).map { |n| GameData::TerrainTag.try_get(n) }.compact
      return tags.any?(&:can_fish) if [:water, :fishing].include?(data.type)
      return true if data.type != :land
      base = TIMES.inject(type.to_s) { |s, t| s.length > t.length ? s.delete_suffix(t) : s }
      own = { "Land1" => :Grass_alt1, "Land2" => :Grass_alt2, "Land3" => :Grass_alt3, "Land4" => :Grass_alt4, "TallGrass" => :TallGrass }
      return tags.any? { |t| t.id == own[base] } if own[base]
      return true unless base == "Land"
      return tags.any? { |t| t.land_wild_encounters && !own.values.include?(t.id) } || (tags.any?(&:land_wild_encounters) && !own_table?(map, own, tags))
    end

    # alternate grass falls back on the plain table only without one of its own
    def own_table?(map, own, tags)
      types = table(map).types.keys.map(&:to_s)
      return own.select { |_b, id| tags.any? { |t| t.id == id } }.keys.all? { |b| types.any? { |n| n.start_with?(b) } }
    end

    def place(map)
      return _INTL(places[:names][map] || pbGetMapNameFromId(map))
    end

    def gifts_random?
      return $game_switches && $game_switches[SWITCH_RANDOM_WILD] && $game_switches[SWITCH_RANDOM_GIFT_POKEMON]
    end

    def statics_random?
      return $game_switches && $game_switches[SWITCH_RANDOM_WILD] && $game_switches[SWITCH_RANDOM_STATIC_ENCOUNTERS]
    end

    # the three offered at the start of this save's kind of game (obtainStarter)
    def starters
      on = proc { |s| $game_switches && $game_switches[s] }
      return [] if on[SWITCH_LEGENDARY_MODE] || on[SWITCH_RANDOM_STARTERS] || on[SWITCH_MIXED_STARTERS]
      { SWITCH_JOHTO_STARTERS => Settings::JOHTO_STARTERS, SWITCH_KANTO_STARTERS => Settings::KANTO_STARTERS, SWITCH_HOENN_STARTERS => Settings::HOENN_STARTERS,
        SWITCH_SINNOH_STARTERS => Settings::SINNOH_STARTERS, SWITCH_KALOS_STARTERS => Settings::KALOS_STARTERS }.each { |s, list| return list if on[s] }
      return Settings::DEFAULT_STARTERS
    end

    def kind_random?(kind)
      case kind
      when "battle", "lilypad" then statics_random?
      when "trade" then rand_on? && KIF::Rand.pokemon_parts_on? && KIF::Rand.get(:trades) > 0
      when "egg" then false
      else gifts_random?
      end
    end

    def given_rows(sp)
      rows = []
      rows << row(_INTL("Oak's Lab"), nil, _INTL("One of the first three to pick from."), :data) if starters.include?(sp)
      GIVES.each do |kind, label|
        list = places[:by][[kind, sp.to_s]]
        next if list.empty?
        if kind_random?(kind)
          rows << row(_INTL(label), nil, _INTL("Randomized in this save."), :data)
          next
        end
        list.each do |map, extra, _b|
          text = _INTL(label)
          text += ", " + _INTL("Lv {1}", extra) if kind != "fossil" && !extra.empty?
          text += ": " + GameData::Item.get(extra.to_sym).name if kind == "fossil" && GameData::Item.exists?(extra.to_sym)
          rows << row(place(map), nil, text, :data)
        end
      end
      return rows.uniq
    end

    # Would the randomizer give something else there? (007_RandItems)
    def item_random?(item, kind, map = nil)
      on = proc { |sw| $game_switches && $game_switches[sw] }
      return false unless on[SWITCH_RANDOM_ITEMS_GENERAL]
      return false if kind != "shop" && map && Settings::PINKAN_ISLAND_MAPS.include?(map)
      if rand_on?
        return false unless KIF::Rand.item_randomizable?(item)
        return KIF::Rand.item_part_on?(item, kind.to_sym) ? true : false unless kind == "shop"
        return false if item.is_machine? || (KIF::Rand.dget(:shop_basics) == 1 && KIF::Rand.shop_basic?(item))
      else
        return false unless itemCanBeRandomized(item)
      end
      return on[{ "found" => SWITCH_RANDOM_FOUND_ITEMS, "given" => SWITCH_RANDOM_GIVEN_ITEMS, "shop" => SWITCH_RANDOM_SHOP_ITEMS }[kind]] ? true : false
    end

    def item_rows(id)
      item = GameData::Item.get(id)
      rows = []
      if KIF::Modules.active?("F-ITEM-01_KurayShop") && KIF::KurayShop.prepare.include?(id)
        price = KIF::KurayShop.prices[id]
        rows << row(_INTL("Kuray Shop"), "$" + money(price ? price[0] : item.price), _INTL("In the pause menu."), :data)
      end
      n = KIF::Modules.active?("F-ITEM-02_KurayEggs") ? KIF::KurayEggs.definitions.index { |x| x[0] == id } : nil
      if n && n <= 32   # the Hoenn one isn't sold
        text = n == 31 ? _INTL("In the pause menu, after the Elite Four.") : n > 23 && n < 31 ? _INTL("In the pause menu, once you have {1} badges.", n - 22) : n == 23 ? _INTL("In the pause menu, once you have a badge.") : _INTL("In the pause menu.")
        rows << row(_INTL("Kuray Shop"), "$" + money(item.price), text, :data)
      end
      SPOTS.each do |kind, label|
        list = places[:by][[kind, id.to_s]].partition { |map, *_r| map == POKE_MARTS }.flatten(1)
        next if list.empty?
        random, list = list.partition { |map, *_r| item_random?(item, kind, map) }
        rows << row(_INTL(label), nil, _INTL("Randomized in this save."), :data) unless random.empty?
        list.each { |map, price, badges| rows << row(place(map), price_text(price), sold_text(label, badges), :data) }
      end
      reward = QUEST_REWARDS.find { |q| q.item == id }
      rows << row(_INTL("Hotel quest reward"), nil, item_random?(item, "given") ? _INTL("Randomized in this save.") : (reward.nb_quests == 1 ? _INTL("After 1 quest. Ask in a hotel.") : _INTL("After {1} quests. Ask in a hotel.", reward.nb_quests)), :data) if reward
      MARTS.each { |city, name| rows << row(_INTL(name), nil, _INTL("Sold in its Poké Mart."), :data) if get_mart_exclusive_items(city).include?(id) } unless item_random?(item, "shop")
      return rows.uniq + (item.is_machine? ? [] : holder_rows(id))
    end

    def sold_text(label, badges)
      return _INTL(label) if badges == 0
      return badges == 1 ? _INTL("{1} once you have a badge", _INTL(label)) : _INTL("{1} once you have {2} badges", _INTL(label), badges)
    end

    # "600", or "6 Tokens" in a shop that takes something else
    def price_text(price)
      return nil if price.empty?
      return price =~ /\A\d+\z/ ? "$" + money(price) : price
    end

    # wild Pokémon that can hold it (50 / 5 / 1 in 100, as the game rolls it)
    def holder_rows(id)
      out = []
      entries(:pokemon).each do |e|
        sp = GameData::Species.get(e.id)
        slots = [sp.wild_item_common, sp.wild_item_uncommon, sp.wild_item_rare]
        next unless slots.include?(id)
        pc = slots.uniq == [id] ? 100 : [50, 5, 1].each_with_index.sum { |n, i| slots[i] == id ? n : 0 }
        out << [pc, row(e.name, "#{pc}%", _INTL("Wild ones can hold it."), :data, [e])]
      end
      return out.sort_by.with_index { |(pc, _r), i| [-pc, i] }.map { |x| x[1] }
    end

    def money(n)
      return n.to_i.to_s.reverse.scan(/\d{1,3}/).join(",").reverse
    end

    def tutor_rows(move)
      return places[:by][["tutor", move.to_s]].map { |map, _x, _b| row(place(map), nil, _INTL("Move tutor"), :data) }.uniq
    end
  end
end
