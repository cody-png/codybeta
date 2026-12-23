#===============================================================================
# Glossary – trainer teams: Gym Leaders, the Elite Four, the rival and Champion,
# and the story's bosses. The team is built by pbLoadTrainer, as the battle does,
# so the mode, the randomizer, Reversed and level scaling count. What the game
# only picks when the battle starts is said, not shown.
# Kit test 471_glossary_trainers checks every fight against the maps.
#===============================================================================
module KIF
  module Glossary
    # version: a number, or one for each starter the player can pick (variable 7).
    # nil: only the battle makes the team. gym: what variable 152 is there. note: what the row says after the place.
    Fight = Struct.new(:type, :who, :version, :map, :gym, :head, :note)
    STARTER_CHOICE = 7
    RIVAL_NAME = 12
    LEAGUE_MAPS = [315, 316, 317, 318, 328].freeze
    CHAMPION_NOW = "Once you are Champion, find {1} {2}: {3}. The rematch is in Vermillion City's Fighting Arena."
    GOLD_BEATEN = "After you beat Gold on Mt. Silver, find {1} {2}: {3}. The rematch is in Vermillion City's Fighting Arena."

    # name, badge, gym's map, the rematch's version, where to ask for it: map, time
    LEADERS = [
      ["Brock", "Boulder Badge", 386, 1, 490, "by day"], ["Misty", "Cascade Badge", 4, 1, 10, "in the morning"],
      ["Lt. Surge", "Thunder Badge", 24, 1, 154, "by day"], ["Erika", "Rainbow Badge", 542, 2, 300, "by day"],
      ["Koga", "Soul Badge", 479, 1, 260, "in the evening"], ["Sabrina", "Marsh Badge", 152, 1, 237, "at night"],
      ["Blaine", "Volcano Badge", 221, 1, 808, "by day"], ["Giovanni", "Earth Badge", 85, 1, 167, "in the evening"],
      ["Whitney", "Plain Badge", 524, 1, 230, "in the evening"], ["Kurt", "Hive Badge", 337, 1, 491, "in the morning"],
      ["Falkner", "Zephyr Badge", 363, 1, 436, "in the morning"], ["Clair", "Rising Badge", 377, 1, 336, "at night"],
      ["Morty", "Fog Badge", 648, 1, 50, "at night"], ["Pryce", "Glacier Badge", 647, 1, 670, "by day"],
      ["Chuck", "Storm Badge", 562, 1, 108, "in the afternoon"], ["Jasmine", "Mineral Badge", 600, 1, 603, "in the morning"]
    ].freeze

    TRAINERS = begin
      list = LEADERS.each_with_index.map do |(name, badge, map, again, ask, time), i|
        type = "LEADER_#{name.split(' ')[-1]}".to_sym
        gym = i < 8 ? i + 1 : i + 2   # 9 is no gym
        { :id => type, :name => name, :role => "Gym Leader", :words => name == "Lt. Surge" ? ["surge"] : [], :ask => [ask, time, i > 6],
          :fights => [Fight.new(type, name, 0, map, gym, badge), Fight.new(type, name, again, 546, gym, "Rematch")] }
      end
      [["Lorelei", 0], ["Bruno", 0], ["Agatha", 0], ["Lance", 2]].each_with_index do |(name, version), i|
        type = "ELITEFOUR_#{name}".to_sym
        list << { :id => type, :name => name, :role => "Elite Four", :words => [], :fights => [Fight.new(type, name, version, 315 + i, 18 + i, "Elite Four")] }
      end
      rival = [[[0, 1, 2], 77], [[3, 4, 5], 171, "Before the first badge. It can be skipped."], [[6, 7, 8], 1], [[9, 10, 11], 27], [[12, 13, 14], 401], [[15, 16, 17], 472],
               [18, 757], [[21, 22, 23], 171, "On the way to the Pokémon League."]].map { |v, map, note| Fight.new(:RIVAL1, "Blue", v, map, -1, nil, note) }
      list << { :id => :rival, :name => "Blue", :role => "Rival and Champion", :words => ["rival", "blue", "champion"],
                :fights => rival + [Fight.new(:CHAMPION, "Blue", 0, 328, 999, "Champion"), Fight.new(:RIVAL1, "Blue", 24, 778, -1)] }
      boss = list.find { |t| t[:name] == "Giovanni" }
      boss[:role] = "Team Rocket's boss and Gym Leader"
      boss[:fights] = [Fight.new(:ROCKETBOSS, "Giovanni", 0, 457, -1), Fight.new(:ROCKETBOSS, "Giovanni", 4, 757, -1, nil, "A double battle, with your rival at your side."), *boss[:fights],
                       Fight.new(:ROCKETBOSS, "Giovanni", 5, 755, -1, nil, "One of your Pokémon against all three.")]
      rocket = "Team Rocket"
      list += [["Jessie", rocket, :TEAMROCKET_F, 753], ["James", rocket, :TEAMROCKET_M, 753], ["Archer", rocket, :ROCKETEXEC_Archer, 755], ["Ariana", rocket, :ROCKETEXEC_Ariana, 625],
              ["Eusine", "Looking for Suicune", :MYSTICALMAN, 338], ["Cynthia", "Champion of Sinnoh", :CHAMPION_Sinnoh, 782], ["Gold", "Trainer on Mt. Silver", :POKEMONTRAINER_Gold, 784]].map do |name, role, type, map|
        { :id => type, :name => name, :role => role, :words => [], :fights => [Fight.new(type, name, 0, map, -1)] }
      end
      list.find { |t| t[:name] == "Eusine" }[:fights] << Fight.new(:MYSTICALMAN, "Eusine", nil, 237, -1, nil, "Only if you trade with him in Goldenrod Tunnel. He uses the Pokémon you gave him.")
      list
    end.freeze

    # words that mean several of them
    TRAINER_GROUPS = [
      [["elite four", "elite 4", "pokemon league"], proc { |t| t[:role] == "Elite Four" || t[:id] == :rival }],
      [["gym leader", "gym leaders"], proc { |t| t[:ask] }],
      [["kanto leaders", "kanto gym leaders"], proc { |t| t[:ask] && t[:fights].any? { |f| (1..8).cover?(f.gym) } }],
      [["johto leaders", "johto gym leaders"], proc { |t| t[:ask] && t[:fights].any? { |f| (10..17).cover?(f.gym) } }],
      [["team rocket"], proc { |t| t[:role].start_with?("Team Rocket") }]
    ].flat_map { |words, who| words.flat_map { |w| [w, "#{w} team", "#{w} teams"] }.map { |w| [w, TRAINERS.select(&who).map { |t| t[:id] }] } }.freeze

    module_function

    def trainer(id)
      return TRAINERS.find { |t| t[:id] == id }
    end

    # the name this save gave him
    def rival_name
      name = $game_variables && $game_variables[RIVAL_NAME]
      return name.is_a?(String) && !plain(name).empty? ? name : "Blue"
    end

    def trainers_list
      return TRAINERS.map { |t| Entry.new(:trainers, t[:id], t[:id] == :rival ? rival_name : t[:name]) }
    end

    # A trainer's name comes before a help page with that word, never before a
    # Pokémon's or an item's (a rival can be called anything)
    def add_trainer_words(keys, list)
      list.each do |e|
        found = keys[squash(e.name)]
        found.unshift(found.delete(e)) if found.all? { |x| [:services, :trainers].include?(x.kind) }
        trainer(e.id)[:words].each { |w| keys[squash(w)] = keys[squash(w)].to_a | [e] }
      end
      TRAINER_GROUPS.each { |w, ids| keys[squash(w)] = keys[squash(w)].to_a | list.select { |e| ids.include?(e.id) } }
    end

    # the League's rooms are called "Elite 1" and so on
    def fight_place(f)
      return LEAGUE_MAPS.include?(f.map) ? _INTL("Pokémon League") : place(f.map)
    end

    # The line under the list: no team is built for it
    def trainer_summary(id)
      t = trainer(id)
      return _INTL(t[:role]) + ". " + t[:fights].map { |f| fight_place(f) }.uniq.first(3).join(", ")
    end

    def trainers_page(e, out)
      t = trainer(e.id)
      out[:intro] = _INTL(t[:role]) + ". " + _INTL("The team is the one for this save's mode and settings.")
      out[:intro] += " " + _INTL("Levels are scaled. Near the start they also depend on your party.") if KIF::Rand::ER.scaling?
      t[:fights].each { |f| out[:rows].concat(guarded("#{f.type} #{f.version}") { fight_rows(t, f) }) }
      out[:rows] << row(_INTL("League ranks"), nil, _INTL("After you become Champion, the Pokémon League asks for a rank. Then this League team is picked at random from a bigger list: about these levels at Rank 1, all Lv 100 at Rank 5.")) if t[:fights].any? { |f| LEAGUE_MAPS.include?(f.map) } && league_rematch_tiers_supported
    end

    def fight_rows(t, f)
      ask = f.head == "Rematch" ? t[:ask] : nil
      note = ask ? _INTL(ask[2] ? GOLD_BEATEN : CHAMPION_NOW, t[:name], _INTL(ask[1]), place(ask[0])) : [f.head && fight_place(f) + ".", f.note && _INTL(f.note)].compact.join(" ")
      rows = [row(f.head ? _INTL(f.head) : fight_place(f), nil, note)]
      return rows unless f.version
      if KIF::Endgame.on? && KIF::Endgame::MAPS.include?(f.map)
        return rows << row(_INTL("Endgame Challenge"), nil, _INTL("It is On, so the team is another one, at your highest level (60 or more)."))
      end
      randomized = $game_switches[SWITCH_RANDOM_TRAINERS]
      return rows << row(_INTL("Randomized"), nil, _INTL("This save's trainers haven't been shuffled yet.")) if randomized && !($PokemonGlobal.randomTrainersHash.is_a?(Hash) && !$PokemonGlobal.randomTrainersHash.empty?)
      party, starter = trainer_team(f)
      if randomized && f.gym != -1 && $game_switches[SWITCH_RANDOMIZE_GYMS_SEPARATELY] && $game_switches[SWITCH_GYM_RANDOM_EACH_BATTLE]
        return rows << row(_INTL("{1} Pokémon", party.length), level_text(*party.map(&:level).minmax), _INTL("Random, and new ones every battle."))
      end
      rows[0].text = [note, _INTL("This is one of his teams here: it depends on the starter you pick.")].reject(&:empty?).join(" ") if !rival_starter? && by_starter?(f, randomized)
      return rows + party.each_with_index.map { |pk, i| team_row(pk, i == starter) }
    end

    # each version is shuffled on its own
    def by_starter?(f, randomized)
      return false unless f.version.is_a?(Array)
      return randomized || f.version.map { |v| trainer_data(f, v).pokemon }.uniq.length > 1
    end

    def trainer_data(f, version)
      return getTrainersDataMode.try_get(f.type, f.who, version) || GameData::Trainer.try_get(f.type, f.who, version)
    end

    def rival_starter?
      return KIF::RivalStarter.valid?($game_variables[Settings::RIVAL_STARTER_PLACEHOLDER_VARIABLE])
    end

    # one half of each fusion is swapped for the save's species, a random one each battle
    def half_random?
      sw = $game_switches
      return sw[SWITCH_SINGLE_POKEMON_MODE] && sw[SWITCH_SINGLE_POKEMON_MODE_RANDOM] && !sw[SWITCH_SINGLE_POKEMON_MODE_HEAD] && !sw[SWITCH_SINGLE_POKEMON_MODE_BODY]
    end

    # [party, the rival's starter's place in it or nil], the save left as it was
    def trainer_team(f)
      choice = $game_variables[STARTER_CHOICE]
      version = f.version.is_a?(Array) ? f.version[choice.is_a?(Integer) ? choice.clamp(0, 2) : 0] : f.version
      return as_in_battle(f) do
        starter = trainer_data(f, version).pokemon.index { |pk| GameData::Species.get(pk[:species]).species == Settings::RIVAL_STARTER_PLACEHOLDER_SPECIES }
        [pbLoadTrainer(f.type, f.who, version).party, starter]
      end
    end

    # What a battle there reads and writes: the map, the gym, switches, and the
    # randomizer's teams, which are filled in at a trainer's first battle.
    # shortcut: with Gyms randomized on their own, a Leader not fought yet takes 2 to 4 s
    # to roll, once per visit; keep the rolled teams between visits if that is too slow
    def as_in_battle(f)
      sw, var, glob = $game_switches, $game_variables, $PokemonGlobal
      starter = Settings::RIVAL_STARTER_PLACEHOLDER_VARIABLE
      switches = [SWITCH_IS_REMATCH, Settings::OVERRIDE_BATTLE_LEVEL_SWITCH, SWITCH_DONT_RANDOMIZE, SWITCH_FIRST_RIVAL_BATTLE] + (half_random? ? [SWITCH_SINGLE_POKEMON_MODE] : [])
      switches.select! { |s| sw[s] }
      gym, his, map, teams, gym_teams = var[VAR_CURRENT_GYM_TYPE], var[starter], $game_map && $game_map.map_id, glob.randomTrainersHash, glob.randomGymTrainersHash
      begin
        switches.each { |s| sw[s] = false }
        var[VAR_CURRENT_GYM_TYPE] = f.gym
        var[starter] = 1 unless rival_starter?   # its row doesn't name it
        $game_map.map_id = f.map if $game_map
        glob.randomTrainersHash = teams.dup if teams
        glob.randomGymTrainersHash = gym_teams.map { |k, v| [k, v.dup] }.to_h if gym_teams
        return yield
      ensure
        switches.each { |s| sw[s] = true }
        var[VAR_CURRENT_GYM_TYPE] = gym
        var[starter] = his
        $game_map.map_id = map if $game_map
        glob.randomTrainersHash = teams unless glob.randomTrainersHash.equal?(teams)
        glob.randomGymTrainersHash = gym_teams unless glob.randomGymTrainersHash.equal?(gym_teams)
      end
    end

    def team_row(pk, starter)
      level = _INTL("Lv {1}", pk.level)
      return row(_INTL("The rival's starter"), level, _INTL("Known once you have picked yours.")) if starter && !rival_starter?
      sp = GameData::Species.get(pk.species)
      dex = KIF::Rand.dex_of(sp)
      parts = KIF::Rand.fused?(dex) ? KIF::Rand.parts_of(dex).reverse.map { |d| GameData::Species.get(d) } : [sp]   # head, body
      text = []
      text << _INTL("{1} head, {2} body", mon_name(parts[0]), mon_name(parts[1])) + "." if parts.length > 1
      text << _INTL("The rival's starter as it is now; it evolves with the story.") if starter
      half = parts.length > 1 && half_random?
      text << _INTL("One half, a random one each battle, is {1}.", GameData::Species.get($game_variables[VAR_SINGLE_POKEMON_MODE]).name) if half
      if $game_switches[SWITCH_RANDOM_HELD_ITEMS] && KIF::Rand.get(:held_items) != 2
        text << _INTL("Holds a random item, a new one each battle.")
      elsif pk.item
        text << _INTL("Holds {1}.", pk.item.name)
      end
      text << pk.moves.map(&:name).join(", ") + "." unless half || pk.moves.empty?
      link = parts.uniq.select { |s| s.id_number <= NB_POKEMON }.map { |s| Entry.new(:pokemon, s.id, mon_name(s)) }
      return row(sp.name, level, text.join(" "), link)
    end
  end
end
