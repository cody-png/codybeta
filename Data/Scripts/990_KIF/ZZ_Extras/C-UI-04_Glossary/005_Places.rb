#===============================================================================
# Glossary – places from Data/KIF/glossary.txt (made from the maps when a
# version is released; not by hand):
#   place  map  name  tags  rocks   (terrain tags on it, "rocks" where some can be smashed)
#   closed  maps nobody can get to
#   kind   id   map  extra  note    kinds in GIVES (Pokémon) and SPOTS (items, moves)
#     extra: a level, a price, what a trade asks for, "random" for one of several
#     note: what it waits for or costs; for a shop the badges it takes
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
        out = { :names => {}, :tags => {}, :rocks => {}, :closed => {}, :by => Hash.new { |h, k| h[k] = [] } }
        lines = File.file?(DATA_FILE) ? File.binread(DATA_FILE).force_encoding("UTF-8").scrub("?").split(/\r?\n/) : []
        lines.each do |l|
          next if l.start_with?("#")
          kind, a, b, c, e = l.split("\t")
          case kind
          when "place"
            out[:names][a.to_i] = b
            out[:tags][a.to_i] = c.to_s.split.map(&:to_i)
            out[:rocks][a.to_i] = true if e == "rocks"
          when "closed" then a.to_s.split.each { |m| out[:closed][m.to_i] = true }
          else out[:by][[kind, a]] << [b.to_i, c.to_s, e.to_s]
          end
        end
        KIF.log("Glossary: no places in #{DATA_FILE}") if out[:names].empty?
        out
      end
    end

    # the file is gone or can't be read: no page knows where anything is
    def places_missing?
      return places[:names].empty?
    end

    def open_map?(map)
      return places[:names][map] && !places[:closed][map] ? true : false
    end

    # Some tables are for grass or water their map doesn't have
    def ground_for?(map, type)
      data = GameData::EncounterType.get(type)
      tags = (places[:tags][map] || []).map { |n| GameData::TerrainTag.try_get(n) }.compact
      return places[:rocks][map] ? true : false if type == :RockSmash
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
      rows << row(_INTL("Oak's Lab"), nil, _INTL("One of the first three to pick from.")) if starters.include?(sp)
      GIVES.each do |kind, label|
        list = places[:by][[kind, sp.to_s]]
        random, list = kind_random?(kind) ? list.partition { |map, *_r| !kept?(map) } : [[], list]
        rows << row(_INTL(label), nil, _INTL("Randomized in this save.")) unless random.empty?
        list.each do |map, extra, note|
          text = _INTL(label)
          text += " " + asks_text(extra) if kind == "trade" && !extra.empty?
          text += ", " + _INTL("Lv {1}", extra) if !%w[fossil trade].include?(kind) && !extra.empty?
          text += ": " + GameData::Item.get(extra.to_sym).name if kind == "fossil" && GameData::Item.exists?(extra.to_sym)
          text += ". " + _INTL(note) unless note.empty?
          rows << row(place(map), nil, text)
        end
      end
      return rows.uniq
    end

    # Pinkan Island stays as it is while the Randomizer module is on
    def kept?(map)
      return rand_on? && KIF::Rand.pinkan?(map)
    end

    # what a trade wants, from "type:GRASS level:14"
    def asks_text(asks)
      type = []
      noun = _INTL("any Pokémon")
      more = ""
      asks.split.each do |ask|
        what, x = ask.split(":")
        case what
        when "species" then noun = GameData::Species.get(x.to_sym).name
        when "type" then type << GameData::Type.get(x.to_sym).name
        when "level" then more = _INTL(" at Lv {1} or higher", x)
        when "move" then more = _INTL(" that knows {1}", GameData::Move.get(x.to_sym).name) + more
        when "catch" then more = _INTL(" with a catch rate of {1} or less", x)
        when "first" then noun = _INTL("the first Pokémon in your party")
        end
      end
      noun = _INTL("any {1} type", type.join("/")) unless type.empty?
      return _INTL("for {1}", noun + more)
    end

    # Would the randomizer give something else there? (007_RandItems)
    def item_random?(item, kind, map = nil)
      on = proc { |sw| $game_switches && $game_switches[sw] }
      return false unless on[SWITCH_RANDOM_ITEMS_GENERAL]
      return false if kind != "shop" && kept?(map)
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
        rows << row(_INTL("Kuray Shop"), "$" + money(price ? price[0] : item.price), _INTL("In the pause menu."))
      end
      held = KIF::Modules.active?(KIF::HeldItems::FEATURE) ? KIF::HeldItems.shop_rows.assoc(id) : nil
      rows << row(_INTL("Held Items"), "$" + money(held[1]), _INTL("In the pause menu.")) if held
      n = KIF::Modules.active?("F-ITEM-02_KurayEggs") ? KIF::KurayEggs.definitions.index { |x| x[0] == id } : nil
      if n && n <= 32   # the Hoenn one isn't sold
        text = n == 31 ? _INTL("In the pause menu, after the Elite Four.") : n > 23 && n < 31 ? _INTL("In the pause menu, once you have {1} badges.", n - 22) : n == 23 ? _INTL("In the pause menu, once you have a badge.") : _INTL("In the pause menu.")
        rows << row(_INTL("Kuray Shop"), "$" + money(item.price), text)
      end
      SPOTS.each do |kind, label|
        list = places[:by][[kind, id.to_s]].partition { |map, *_r| map == POKE_MARTS }.flatten(1)
        next if list.empty?
        random, list = list.partition { |map, *_r| item_random?(item, kind, map) }
        rows << row(_INTL(label), nil, _INTL("Randomized in this save.")) unless random.empty?
        list.each { |map, extra, note| rows << (kind == "shop" ? row(place(map), price_text(extra), sold_text(label, note)) : row(place(map), nil, extra == "random" ? _INTL("{1}, one of several at random", _INTL(label)) : _INTL(label))) }
      end
      reward = QUEST_REWARDS.find { |q| q.item == id }
      rows << row(_INTL("Hotel quest reward"), nil, item_random?(item, "given") ? _INTL("Randomized in this save.") : (reward.nb_quests == 1 ? _INTL("After 1 quest. Ask in a hotel.") : _INTL("After {1} quests. Ask in a hotel.", reward.nb_quests))) if reward
      MARTS.each { |city, name| rows << row(_INTL(name), nil, _INTL("Sold in its Poké Mart.")) if get_mart_exclusive_items(city).include?(id) } unless item_random?(item, "shop")
      return rows.uniq + (item.is_machine? ? [] : holder_rows(id))
    end

    def sold_text(label, note)
      return _INTL(label) if note.empty?
      return _INTL(label) + ". " + _INTL(note) if note !~ /\A\d+\z/
      badges = note.to_i
      return badges == 1 ? _INTL("{1} once you have a badge", _INTL(label)) : _INTL("{1} once you have {2} badges", _INTL(label), badges)
    end

    # "600", or "6 Tokens" in a shop that takes something else
    def price_text(price)
      return nil if price.empty?
      return "$" + money(price) if price =~ /\A\d+\z/
      n, coin = price.split(" ", 2)
      return money(n) + " " + _INTL(n == "1" ? coin.chomp("s") : coin)
    end

    # wild Pokémon that can hold it (50 / 5 / 1 in 100, as the game rolls it)
    def holder_rows(id)
      out = []
      entries(:pokemon).each do |e|
        sp = GameData::Species.get(e.id)
        slots = [sp.wild_item_common, sp.wild_item_uncommon, sp.wild_item_rare]
        next unless slots.include?(id)
        pc = slots.uniq == [id] ? 100 : [50, 5, 1].each_with_index.sum { |n, i| slots[i] == id ? n : 0 }
        out << [pc, row(e.name, "#{pc}%", _INTL("Wild ones can hold it."), [e])]
      end
      return out.sort_by.with_index { |(pc, _r), i| [-pc, i] }.map { |x| x[1] }
    end

    def money(n)
      return n.to_i.to_s.reverse.scan(/\d{1,3}/).join(",").reverse
    end

    # the two tutors of rare moves (FusionTutorService): map => teaches the legendary ones
    RARE_TUTORS = { 765 => false, 766 => true }.freeze

    def tutor_rows(move)
      rows = places[:by][["tutor", move.to_s]].map { |map, *_r| row(place(map), nil, _INTL("Move tutor")) }.uniq
      RARE_TUTORS.each do |map, legendary|
        all = FusionTutorService.new(nil)
        all.setShowList(true)
        rows << row(place(map), nil, _INTL("Rare move tutor, for some Pokémon")) if open_map?(map) && all.getCompatibleMoves(legendary).include?(move)
      end
      return rows
    end
  end
end
