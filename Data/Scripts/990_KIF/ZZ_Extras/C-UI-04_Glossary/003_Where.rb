#===============================================================================
# Glossary – where a Pokémon is found: every map's wild table as this save
# plays it (Classic, Remix or a randomized one), then what the maps' events
# give (005_Places).
#===============================================================================
module KIF
  module Glossary
    Spot = Struct.new(:map, :method, :times, :min, :max, :chance, :min_chance)
    TIMES = %w[Morning Day Afternoon Evening Night].freeze
    METHODS = { "Land" => "Grass", "Land1" => "Grass", "Land2" => "Grass", "Land3" => "Grass", "Land4" => "Grass", "TallGrass" => "Tall grass",
                "Cave" => "Cave", "Water" => "Surfing", "OldRod" => "Old Rod", "GoodRod" => "Good Rod",
                "SuperRod" => "Super Rod", "RockSmash" => "Rock Smash", "HeadbuttLow" => "Headbutt",
                "HeadbuttHigh" => "Headbutt", "BugContest" => "Bug Contest" }.freeze

    module_function

    def rand_on?
      return KIF::Modules.active?("C-RAND-01_Randomizer")
    end

    def wild_random?
      return $game_switches && $game_switches[SWITCH_RANDOM_WILD] ? true : false
    end

    # Pokémon that are rolled again and again have no place to list
    def wild_rolled?
      return rand_on? && (KIF::Rand.dynamic? || KIF::Rand.dynamic_route?)
    end

    # The table the game would use on that map (PokemonEncounters#setup)
    def table(map)
      plain = $game_switches[SWITCH_MODERN_MODE] ? GameData::EncounterModern : GameData::Encounter
      # as getEncounterMode, but for that map and not for where the player is
      area = wild_random? && $game_switches[SWITCH_RANDOM_WILD_AREA] && !Settings::PINKAN_ISLAND_MAPS.include?(map)
      mode = area ? GameData::EncounterRandom : plain
      version = $PokemonGlobal.encounter_version
      return mode.get(map, version) || GameData::Encounter.get(map, version)
    end

    def wild_maps
      maps = []
      [GameData::Encounter, GameData::EncounterModern].each { |d| d.each { |e| maps << e.map } }
      return maps.uniq.select { |m| open_map?(m) }
    end

    # Species as met: the randomizer's swap on top, except on Pinkan Island
    def met_species(sp, map)
      sp = GameData::Species.get(sp).species
      return sp if !wild_random? || !$game_switches[SWITCH_WILD_RANDOM_GLOBAL] || Settings::PINKAN_ISLAND_MAPS.include?(map)
      KIF::Rand.ensure_dex if rand_on?
      to = getRandomizedTo(sp)
      return to ? GameData::Species.get(to).species : sp
    end

    def met_level(lv, map)
      return lv unless rand_on? && KIF::Rand::ER.wild_scaling? && !Settings::PINKAN_ISLAND_MAPS.include?(map)
      f = KIF::Rand::ER.level_factor(map)
      cap = KIF::Rand::ER.level_cap(map)
      return lv if (f - 1.0).abs < 0.02 && !(cap && lv > cap)
      lv = (lv * f).round.clamp(1, GameData::GrowthRate.max_level)
      return cap ? [lv, cap].min : lv
    end

    # species => [Spot]; made once per visit to the Glossary
    def wild
      return @wild ||= begin
        by = Hash.new { |h, k| h[k] = {} }
        KIF::Rand.ensure_routes if rand_on? && !wild_rolled?
        (wild_rolled? ? [] : wild_maps).each do |map|
          data = table(map)
          next unless data
          data.types.each do |type, list|
            next if !list || list.empty? || data.step_chances[type] == 0 || !ground_for?(map, type)
            total = list.sum { |e| e[0] }.to_f
            chances = Hash.new(0)
            levels = {}
            list.each do |chance, sp, lo, hi|
              sp = met_species(sp, map)
              lo, hi = met_level(lo, map), met_level(hi || lo, map)
              chances[sp] += chance
              old = levels[sp]
              levels[sp] = old ? [[old[0], lo].min, [old[1], hi].max] : [lo, hi]
            end
            name = type.to_s
            time = TIMES.find { |t| name.length > t.length && name.end_with?(t) }
            method = METHODS[time ? name[0...-time.length] : name]
            next unless method
            chances.each do |sp, c|
              pc = c * 100 / total
              s = by[sp][[map, method]] ||= Spot.new(map, method, [], 999, 0, 0, 100)
              s.times |= [time] if time
              s.min = [s.min, levels[sp][0]].min
              s.max = [s.max, levels[sp][1]].max
              s.chance = [s.chance, pc].max
              s.min_chance = [s.min_chance, pc].min
            end
          end
        end
        by.transform_values(&:values)
      end
    end

    def spot_text(s)
      out = _INTL(s.method)
      out += ", " + s.times.map { |t| _INTL(t).downcase }.join("/") if !s.times.empty? && s.times.length < all_times(s)
      out += ", " + level_text(s.min, s.max)
      pc = [s.min_chance, s.chance].map { |c| c < 1 ? "<1" : c.round.to_s }.uniq.join("-")
      return out + ", " + pc + "%"
    end

    # the times this map's table has for the method, so "every time" isn't listed
    def all_times(s)
      @all_times ||= {}
      return @all_times[[s.map, s.method]] ||= begin
        names = table(s.map).types.keys.map(&:to_s)
        n = names.map { |x| t = TIMES.find { |y| x.length > y.length && x.end_with?(y) }; t if t && METHODS[x[0...-t.length]] == s.method }.compact.uniq.length
        n
      end
    end

    def level_text(lo, hi)
      return lo == hi ? _INTL("Lv {1}", lo) : _INTL("Lv {1}-{2}", lo, hi)
    end

    # Rows for a page: wild, then radar, gifts, trades, eggs and set battles
    def where_rows(sp)
      sp = GameData::Species.get(sp).species
      rows = []
      if wild_rolled?
        rows << row(_INTL("Wild Pokémon"), nil, _INTL("The randomizer rolls new ones as you play."), :data)
      else
        # the same name twice is two parts of one place: the better one is listed
        by_place = (wild[sp] || []).sort_by { |s| [-s.chance, s.map] }.group_by { |s| [place(s.map), s.method, s.times] }
        by_place.values.map(&:first).each { |s| rows << row(place(s.map), nil, spot_text(s), :data) }
      end
      unless wild_random?
        Settings::POKE_RADAR_ENCOUNTERS.each do |map, pc, who, lo, hi|
          rows << row(place(map), nil, _INTL("Poké Radar, {1}, {2}%", level_text(lo, hi || lo), pc), :data) if who == sp && open_map?(map)
        end
        Settings::ROAMING_SPECIES.each { |who, lv, *_r| rows << row(_INTL("Roaming"), nil, _INTL("{1}. Moves between routes.", level_text(lv, lv)), :data) if who == sp }
      end
      return rows + given_rows(sp)
    end
  end
end
