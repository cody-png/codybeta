#===============================================================================
# Glossary – what a page says. page(picks) returns
#   { :title, :kind, :icons => [species], :intro => text, :rows => [Row] }
# Row: head, value ("x1.5" or nil), text, link (picks another
# page opens with, [:open, section, name] for a setting or [:dex, species] for the
# game's own Pokédex entry), good (value's colour).
#===============================================================================
module KIF
  module Glossary
    Row = Struct.new(:head, :value, :text, :link, :good)
    EVO_TEXT = { :AttackGreater => "Lv {1}, Attack above Defense", :DefenseGreater => "Lv {1}, Defense above Attack",
                 :AtkDefEqual => "Lv {1}, Attack equal to Defense", :Ninjask => "Lv {1}",
                 :Shedinja => "Lv {1}, as an extra Pokémon when it becomes Ninjask. Needs a free party slot and a Poké Ball, which is used up.",
                 :Silcoon => "Lv {1}, for half of them", :Cascoon => "Lv {1}, for half of them" }.freeze
    # settings Options only builds at times
    ONLY_WHEN = { "Randomizer" => "Only on a randomized save.", "Click to move" => "Only while Mouse is On.", "Touch controls" => "Only on phones.",
                  "Tap to move" => "Only on phones, while Touch controls is On.", "Mod tools" => "Only while Mod Dev mode is On." }.freeze
    SAME_DAMAGE = "The same with and without it. Only the hit itself is counted, not other effects."
    # moves whose type isn't the one they are listed with, by function code
    OTHER_TYPE = { "090" => "It comes from the user's IVs.", "169" => "It's the user's first type.",
                   "002" => "None in battle. It hits every type the same.", "096" => "It comes from the held Berry." }.freeze

    module_function

    def row(head, value, text, link = nil, good = nil)
      return Row.new(head, value, text, link, good)
    end

    # The mode, the randomizer or the options can have changed since last time
    def open_book
      @wild = nil
      @machines = nil
      @all_times = nil
      @options = nil
      @tutors = {}
      @pages = {}
      Battle.forget
    end

    def page(picks)
      @pages ||= {}
      key = picks.map { |e| [e.kind, e.id] }
      return @pages[key] ||= build(picks)
    end

    def build(picks)
      out = { :title => title(picks), :kind => picks.length == 1 ? picks[0].kind : nil, :intro => nil, :rows => [],
              :icons => picks.select { |e| e.kind == :pokemon }.map(&:id) }
      if picks.length == 1
        send("#{picks[0].kind}_page", picks[0], out)
      else
        together(picks, out)
      end
      out[:rows] << row(_INTL("Nothing found"), nil, "") if out[:rows].empty?
      return out
    end

    # a part that fails says so and leaves the rest of the page
    def guarded(what)
      return yield
    rescue StandardError => e
      KIF.log("Glossary: #{what} failed (#{e.class}: #{e.message} at #{e.backtrace && e.backtrace[0]})")
      return [row(_INTL("Error"), nil, _INTL("This one failed. Details are in Logs/KIF_log.txt."))]
    end

    #---------------------------------------------------------------------------
    # One name
    #---------------------------------------------------------------------------
    # A help page's rows that count now: their module is on, their :if holds
    def help_rows(id)
      return service(id)[:rows].reject do |r|
        (r[:needs] && r[:needs].any? { |f| !KIF::Modules.active?(f) }) || (r[:if] && !r[:if].call) || (r[:setting] && setting_off?(r[:setting]))
      end
    end

    def services_page(e, out)
      help_rows(e.id).each do |r|
        if r[:setting]
          s = entries(:settings).find { |x| x.id[1] == r[:setting] }   # nil while Options hides it
          out[:rows] << row(_INTL(r[:head]), nil, r[:text] ? KIF::Keys.fill(_INTL(r[:text])) : setting_line(r[:setting]), [s].compact)
          next
        end
        item, kind = service_item(r)
        if item && item_random?(GameData::Item.get(item), kind, r[:at] && r[:at][0])
          out[:rows] << row(_INTL(r[:head]), nil, _INTL("Randomized in this save."))
          next
        end
        text = _INTL(r[:text])
        if r[:price]
          KIF::KurayShop.prepare
          price = KIF::KurayShop.prices[r[:price]] || [GameData::Item.get(r[:price]).price]
          text = text.sub("{price}", "$" + money(price[0]))
        end
        out[:rows] << row(_INTL(r[:head]), nil, KIF::Keys.fill(text))
      end
      out[:rows].concat(kuray_shop_rows) if e.id == :kurayshop
      out[:rows].concat(held_shop_rows) if e.id == :heldshop
      out[:rows] << off_row if out[:rows].empty?
    end

    def off_row
      return row(_INTL("Off"), nil, _INTL("Its module is Off. Turn it on in Options > Modules."))
    end

    # {name => [option, its feature or module]}, sub-settings too, as Options has
    # them (PIF's first); made once per visit
    def options
      @options ||= begin
        list = guarded("the settings") { KIF::SettingsScreen.pif_items(false)[0] + KIF::SettingsScreen.collect(true) }.grep(Hash)
        list.flat_map { |x| [x] + x[:children] }.each_with_object({}) { |x, out| out[x[:opt].name.to_s.strip] ||= [x[:opt], x[:key]] }
      end
      return @options
    end

    # its module is Off (a Hidden one still works)
    def setting_off?(name)
      return !KIF::Modules.active?(options[name].to_a[1])
    end

    def held_shop_rows
      return [] unless KIF::Modules.active?(KIF::HeldItems::FEATURE)
      return KIF::HeldItems.shop_rows.map do |id, price, _sell|
        it = GameData::Item.get(id)
        row(it.name, "$" + money(price), "", [Entry.new(:items, it.id, it.name)])
      end
    end

    def kuray_shop_rows
      return [] unless KIF::Modules.active?("F-ITEM-01_KurayShop")
      return KIF::KurayShop.prepare.map do |id|
        it = GameData::Item.get(id)
        row(it.name, "$" + money((KIF::KurayShop.prices[id] || [it.price])[0]), "", [Entry.new(:items, it.id, it.name)])
      end
    end

    # What Options says about a setting: [text, or one for each choice; the
    # choices; the chosen one's number]
    def setting_says(name)
      opt = options[name].to_a[0]
      choices = opt && KIF::SettingsScreen.choices?(opt) ? opt.values.map(&:to_s) : []
      text = KIF::SettingsScreen::DESCRIPTIONS[name]
      text = nil if opt && text.is_a?(Array) && text.length != choices.length
      text = text.reverse if text.is_a?(Array) && opt && opt.instance_variable_get(:@kif_bool_flip)   # written On-first
      text ||= opt.description if opt
      text = setting_text(name) if text.to_s.empty?   # a mod's
      return [text, choices, opt && (opt.get rescue nil)]
    end

    # One line: what On does, or what the choice made now does
    def setting_line(name)
      text, choices, now = setting_says(name)
      if text.is_a?(Array)
        at = choices.map(&:downcase) == %w[off on] || choices == [_INTL("Off"), _INTL("On")] ? 1 : now.to_i
        at = 1 if text[at].to_s.chomp(".") == choices[at]   # "Off." says nothing: what the first choice does
        head = choices[at]
        text = text[at]
      end
      text = ONLY_WHEN[name] if text.to_s.empty?
      text = KIF::Keys.fill(_INTL(text.to_s))
      first = text[/\A.*?(?<!e\.g)[.!?](?=\s|\z)/m] || text
      return (head ? "#{head}: " : "") + first.gsub(/\s+/, " ")
    end

    def settings_page(e, out)
      section, name = e.id
      mod = section == :mods
      text, choices, now = mod ? [setting_text(name), [], nil] : setting_says(name)
      opt, key = mod ? nil : options[name]
      if text.is_a?(Array)
        text.each_with_index { |l, i| out[:rows] << row(choices[i] || e.name, choices[i] && now == i ? _INTL("Now") : nil, KIF::Keys.fill(_INTL(l.to_s))) unless l.to_s.empty? }
      else
        out[:intro] = KIF::Keys.fill(_INTL(text.to_s))
      end
      return out[:rows] << off_row if !mod && setting_off?(name)
      out[:rows] << row(_INTL("Now"), (now.to_i + opt.optstart.to_i).to_s, "") if opt.is_a?(SliderOption) || opt.is_a?(NumberOption)
      cap = name == "Level Cap" ? KIF::LevelCap.cap : nil
      out[:rows] << row(_INTL("Cap now"), _INTL("Lv {1}", cap), "") if cap
      if !KIF::Modules.visible?(key)
        out[:rows] << row(_INTL("Hidden from Options"), nil, _INTL("It still works. To change it, set its module to On in Options > Modules."))
      elsif mod || (opt && !KIF::SettingsScreen.hidden_row?(name))
        sec = KIF::SettingsScreen::SECTIONS.find { |x| x[0] == section }
        out[:rows] << row(_INTL("Open in Settings"), nil, _INTL("Options > {1}", _INTL(sec[1])), [:open, section, name])
      else
        out[:rows] << row(_INTL("Not in Options now"), nil, _INTL(ONLY_WHEN[name] || "It depends on another setting, or another one replaced it."))
      end
    end

    def no_place
      return places_missing? ? _INTL("Place data is missing. Update or reinstall the game.") : _INTL("No known place.")
    end

    def pokemon_page(e, out)
      sp = GameData::Species.get(e.id)
      types = [sp.type1, sp.type2].uniq
      out[:rows] << row(_INTL("Type"), nil, types.map { |t| GameData::Type.get(t).name }.join(" / "), types.map { |t| entry(:types, t) }.compact)
      out[:rows] << row(_INTL("Base stats"), nil, stats_text(sp.base_stats))
      out[:rows].concat(dex_rows(sp))
      found = guarded("where a Pokémon is") { where_rows(e.id) } + evolution_rows(sp)
      found << row(_INTL("Where"), nil, no_place) if found.empty? || places_missing?
      out[:rows].concat(found)
      abilities_of(sp).each do |a, text|
        ab = GameData::Ability.try_get(a)
        next unless ab
        out[:rows] << row(ab.name, nil, _INTL(text), [Entry.new(:abilities, ab.id, ab.name), e])
      end
      [sp.wild_item_common, sp.wild_item_uncommon, sp.wild_item_rare].compact.uniq.each do |i|
        it = GameData::Item.try_get(i)
        out[:rows] << row(it.name, nil, _INTL("Wild ones can hold it."), [Entry.new(:items, it.id, it.name)]) if it
      end
      out[:rows] << row(_INTL("Egg groups"), nil, sp.egg_groups.map { |x| GameData::EggGroup.get(x).name }.join(", "))
    end

    # what the player's Pokédex has of it
    def dex_rows(sp)
      seen = $Trainer.seen?(sp.id)
      state = $Trainer.owned?(sp.id) ? _INTL("Caught.") : seen ? _INTL("Seen, not caught.") : _INTL("Not seen yet.")
      rows = [row(_INTL("Pokédex number"), nil, "#{sp.id_number}. #{state}")]
      rows << row(_INTL("Open Pokédex entry"), nil, _INTL("The game's own page, with its sprites."), [:dex, sp.id]) if seen && $Trainer.has_pokedex
      return rows
    end

    # a [:dex, species] row: the game's own entry, as from the Pokédex list
    def dex_entry(id)
      sp = GameData::Species.get(id)
      PokemonPokedexInfoScreen.new(PokemonPokedexInfo_Scene.new).pbStartScreen([[sp.id_number, sp.name, 0, 0, sp.id_number, 0]], 0, -1)
    end

    def stats_text(s)
      names = [["HP", :HP], ["Atk", :ATTACK], ["Def", :DEFENSE], ["Sp. Atk", :SPECIAL_ATTACK], ["Sp. Def", :SPECIAL_DEFENSE], ["Speed", :SPEED]]
      return names.map { |n, id| "#{_INTL(n)} #{s[id]}" }.join(", ") + ". " + _INTL("Total {1}.", names.sum { |_n, id| s[id] })
    end

    # As the player's own fusion has it: the Fusion settings count
    def fusion_rows(head, body)
      mon = Pokemon.new(GameData::Species.get("B#{body.id_number}H#{head.id_number}".to_sym).id, 50, $Trainer, false)
      t = [mon.type1, mon.type2].uniq
      return [row(_INTL("{1} head, {2} body", mon_name(head), mon_name(body)), nil, "#{t.map { |x| GameData::Type.get(x).name }.join(' / ')}. #{stats_text(mon.kif_effective_base_stats)} " + _INTL("Number {1}.", mon.species_data.id_number), t.map { |x| entry(:types, x) }.compact)]
    end

    def evolution_rows(sp)
      rows = []
      from = sp.get_previous_species
      if from && from != sp.species && (f = GameData::Species.try_get(from))
        how = f.get_evolutions(true).select { |x| x[0] == sp.species }.map { |x| evo_text(x[1], x[2]) }.uniq
        rows << row(_INTL("Evolves from {1}", mon_name(f)), nil, how.empty? ? _INTL("Breed it to get {1}.", mon_name(f)) : how.join(", "), [Entry.new(:pokemon, f.id, mon_name(f))])
      end
      sp.get_evolutions(true).group_by { |x| x[0] }.each do |to, list|
        t = GameData::Species.try_get(to)
        rows << row(_INTL("Evolves into {1}", mon_name(t)), nil, list.map { |x| evo_text(x[1], x[2]) }.uniq.join(", "), [Entry.new(:pokemon, t.id, mon_name(t))]) if t
      end
      return rows
    end

    def evo_text(method, param)
      return _INTL(EVO_TEXT[method], param) if EVO_TEXT[method]
      return KIF::DexEvolutions.method_text(method, param)
    end

    # KIF-ER gives each Pokémon its own abilities: some to pick from, some always on
    def many_abilities?
      return defined?(::KIFER) && KIFER.respond_to?(:choices_of) && KIFER.respond_to?(:species_innates) ? true : false
    end

    # {ability => how the species has it}
    def abilities_of(sp)
      own = many_abilities? ? KIFER.choices_of(sp.species).map { |a| [a, "One of its abilities."] } + KIFER.species_innates(sp.species).map { |a| [a, "One of its innates."] } : []
      own = sp.abilities.map { |a| [a, "One of its abilities."] } + sp.hidden_abilities.map { |a| [a, "Its hidden ability."] } if own.empty?
      return own.reverse.to_h.reject { |a, _t| a.nil? }.to_a.reverse.to_h
    end

    # Elite Redux has a full text beside the short one the game shows
    def ability_text(id)
      if many_abilities? && KIFER.respond_to?(:ability_full_text) && (a = KIFER::ABILITY_TEXT[id])
        er = a[:pif] == false || (defined?(KIFER::ERVersions) && KIFER::ERVersions.on?)
        full = KIFER.ability_full_text(id).to_s.gsub(/\s+/, " ").strip if er
        return full unless full.to_s.empty?
      end
      return GameData::Ability.get(id).description
    end

    # what a name's own page starts with
    def own_text(e)
      case e.kind
      when :abilities then ability_text(e.id)
      when :moves then GameData::Move.get(e.id).description
      when :items then GameData::Item.get(e.id).description
      else _INTL("Open its own page.")
      end
    end

    def abilities_page(e, out)
      ab = GameData::Ability.get(e.id)
      out[:intro] = ability_text(e.id)
      help_rows(:ability_facts).each { |r| out[:rows] << row(_INTL("In this game"), nil, _INTL(r[:text])) if r[:head].upcase.to_sym == ab.id }
      out[:rows].concat(battle_rows(nil, nil, ab.id, nil))
      have = entries(:pokemon).map do |p|
        text = abilities_of(GameData::Species.get(p.id))[ab.id]
        [p, _INTL(text)] if text
      end.compact
      out[:rows].concat(have.map { |p, t| row(p.name, nil, t, [e, p]) })
      out[:rows] << row(_INTL("Pokémon"), nil, _INTL("None has it.")) if have.empty?
    end

    def moves_page(e, out)
      m = GameData::Move.get(e.id)
      out[:intro] = m.description
      out[:rows] << row(_INTL("Type"), nil, "#{GameData::Type.get(m.type).name}, #{[_INTL('Physical'), _INTL('Special'), _INTL('Status')][m.category]}", [entry(:types, m.type)].compact)
      power = m.base_damage > 1 ? _INTL("Power {1}", m.base_damage) : (m.base_damage == 1 ? _INTL("Power varies") : _INTL("No power"))
      out[:rows] << row(_INTL("Numbers"), nil, [power, m.accuracy == 0 ? _INTL("never misses") : _INTL("accuracy {1}", m.accuracy), _INTL("PP {1}", m.total_pp)].join(", "))
      more = move_notes(m)
      out[:rows] << row(_INTL("Good to know"), nil, more.join(" ")) unless more.empty?
      machines_for(m.id).each { |it| out[:rows] << row(it.name, nil, machine_text(it.id), [Entry.new(:items, it.id, it.name)]) }
      out[:rows].concat(tutor_rows(m.id))
      list = KIF::TMSearch.learners(m.id).map { |sp| GameData::Species.get(GameData::Species.get(sp).species) }.uniq { |s| mon_name(s) }
      list, never = list.partition { |s| !learn_ways(s, m.id).empty? }
      list.each { |s| out[:rows] << row(mon_name(s), nil, learn_text(s, m.id), [Entry.new(:pokemon, s.id, mon_name(s))]) }
      out[:rows] << row(_INTL("{1} Pokémon", never.length), nil, _INTL("Could learn it, but no known place teaches it.")) unless never.empty?
    end

    # what abilities and items look at, and the attacking stat if it isn't its category's
    MOVE_FLAGS = { "a" => "Makes contact.", "i" => "Biting move.", "j" => "Punching move.", "k" => "Sound move.", "l" => "Powder move.",
                   "m" => "Pulse move.", "n" => "Ball or bomb move.", "o" => "Dance move.", "h" => "Crits more often." }.freeze
    STAT_RULES = { :USE_HIGHEST_OFFENSE => "Uses the higher of its user's Attack and Sp. Atk, and is physical or special to match.",
                   :USE_HIGHEST_DAMAGE => "Physical or special, whichever does more to the target." }.freeze

    # Elite Redux has lists of its own beside the moves' flags
    ER_LISTS = { "i" => :BITE_MOVES, "j" => :PUNCH_MOVES, "k" => :SOUND_MOVES }.freeze

    def move_flag?(m, flag)
      return false if m.id == :STRUGGLE   # it has the contact flag, but makes none
      list = ER_LISTS[flag]
      return true if list && defined?(::KIFER) && ::KIFER.const_defined?(list) && ::KIFER.const_get(list).include?(m.id)
      return m.flags.to_s.include?(flag)
    end

    def move_notes(m)
      rule = defined?(::KIFER::DamageRules) && ::KIFER::DamageRules.rule(m)
      out = [STAT_RULES[rule]] + MOVE_FLAGS.select { |f, _t| move_flag?(m, f) }.values
      out = out.compact.map { |t| _INTL(t) }
      out << _INTL("Priority {1}.", m.priority > 0 ? "+#{m.priority}" : m.priority) if m.priority != 0
      return out
    end

    # where a TM is, the first places
    def machine_text(id)
      list = item_rows(id).first(3).map { |r| [r.head, r.value, r.text].compact.reject(&:empty?).join(", ").chomp(".") }
      return list.empty? ? no_place : list.join(". ") + "."
    end

    def machines_for(move)
      @machines ||= begin
        by = Hash.new { |h, k| h[k] = [] }
        GameData::Item.each { |i| by[i.move] << i if i.is_machine? }
        by
      end
      return @machines.fetch(move, [])
    end

    def learn_text(sp, move)
      ways = learn_ways(sp, move)
      return ways.empty? ? _INTL("Could learn it, but no known place teaches it.") : _INTL("Learns it {1}.", ways.join(", "))
    end

    def learn_ways(sp, move)
      levels = sp.moves.select { |_lv, m| m == move }.map { |lv, _m| lv }.uniq
      ways = levels.include?(0) ? [_INTL("on evolving")] : []
      levels = (levels - [0]).map(&:to_s)
      ways << _INTL("at Lv {1}", levels.length > 1 ? _INTL("{1} and {2}", levels[0...-1].join(", "), levels[-1]) : levels[0]) unless levels.empty?
      if sp.tutor_moves.include?(move)
        tm = !machines_for(move).empty?
        tutor = places_missing? || !((@tutors ||= {})[move] ||= tutor_rows(move)).empty?
        ways << (tm ? (tutor ? _INTL("by TM or tutor") : _INTL("by TM")) : _INTL("from a tutor")) if tm || tutor
      end
      ways << _INTL("as an Egg move") if sp.egg_moves.include?(move)
      return ways
    end

    def items_page(e, out)
      it = GameData::Item.get(e.id)
      out[:intro] = it.description
      if it.is_machine? && it.move && GameData::Move.exists?(it.move)
        m = GameData::Move.get(it.move)
        out[:rows] << row(m.name, nil, _INTL("The move it teaches."), [Entry.new(:moves, m.id, m.name)])
      else
        out[:rows].concat(battle_rows(nil, nil, nil, it.id))
      end
      spots = item_rows(it.id)
      out[:rows].concat(spots)
      out[:rows] << row(_INTL("Where"), nil, no_place) if spots.empty? || places_missing?
      out[:rows] << row(_INTL("Item number"), nil, it.id_number.to_s)
    end

    def types_page(e, out)
      out[:rows].concat(guarded("a type chart") do
        type_rows(_INTL("Damage to"), type_ids.map { |t| [t, Battle.matchup(e.id, nil, [t])] }.reject { |_t, n| n == 1 }) +
          type_rows(_INTL("Damage from"), type_ids.map { |t| [t, Battle.matchup(t, nil, [e.id])] }.reject { |_t, n| n == 1 })
      end)
    end

    # [[type, multiplier]] as a row for each multiplier
    def type_rows(head, list)
      return list.group_by { |_t, n| n }.sort_by { |n, _l| -n }.map { |n, l| row(head, times(n), l.map { |t, _n| GameData::Type.get(t).name }.join(", ")) }
    end

    # "x0" where it stands before a word: "None Damage taken" doesn't read
    def times(n)
      return n == 0 ? "x0" : Battle.times(n)
    end

    #---------------------------------------------------------------------------
    # Two names or more
    #---------------------------------------------------------------------------
    def together(picks, out)
      by = KINDS.map { |k| [k, picks.select { |e| e.kind == k }] }.to_h
      mons, types, abs, items, moves = by[:pokemon], by[:types], by[:abilities], by[:items], by[:moves]
      species = nil
      who = mons.map(&:name)[0]
      if mons.length >= 2
        a, b = mons.first(2).map { |m| GameData::Species.get(m.id) }
        fused = [[a, b], [b, a]].uniq.map { |head, body| [head, body, GameData::Species.get("B#{body.id_number}H#{head.id_number}".to_sym)] }
        fused.each { |head, body, _f| out[:rows].concat(guarded("a fusion") { fusion_rows(head, body) }) }
        [[a, b], [b, a]].each do |from, to|
          list = from.get_evolutions(true).select { |x| x[0] == to.species }
          next if list.empty?
          out[:rows] << row(_INTL("Evolution"), nil, _INTL("{1} into {2}: {3}", mon_name(from), mon_name(to), list.map { |x| evo_text(x[1], x[2]) }.uniq.join(", ")))
        end
        species = fused[0][2].id
        who = _INTL("{1} head, {2} body", mon_name(a), mon_name(b))
        out[:rows] << row(_INTL("Only two fuse"), nil, _INTL("The first two were used.")) if mons.length > 2
      elsif mons.length == 1
        species = mons[0].id
      end
      out[:rows] << row(_INTL("Two types at most"), nil, _INTL("The first two were used.")) if types.length > 2
      out[:rows] << row(_INTL("Answers below"), nil, _INTL("For {1}.", who)) if mons.length > 1 && picks.any? { |e| [:types, :abilities, :items, :moves].include?(e.kind) }
      # next to an ability or item a Pokémon keeps its own types; a move is used against them
      if species && !types.empty? && !(abs.empty? && items.empty?)
        out[:rows] << row(types.map(&:name).uniq.join(", "), nil, _INTL("Not used: {1} has its own types.", mons.length > 1 ? _INTL("the fusion") : who))
      end
      worn = types.map(&:id).first(2)
      own = species ? [] : worn   # with a Pokémon, its own types count
      ability = abs[0] && abs[0].id
      item = items[0] && items[0].id
      if abs.length > 1 && many_abilities?
        ability = abs.map(&:id)
      elsif abs.length > 1
        out[:rows] << row(_INTL("One ability"), nil, _INTL("A Pokémon has one ability, so these can't add up on it."))
        abs.uniq.each { |x| out[:rows].concat(titled(x.name, battle_rows(species, own, x.id, item))) }
        ability = nil
      end
      out[:rows].concat(no_bonus_rows(species, own, abs.uniq)) if moves.empty?
      out[:rows] << row(_INTL("One held item"), nil, _INTL("A Pokémon holds one item. {1} was used.", items[0].name)) if items.length > 1
      if species && abs.length > 0 && (abs.length == 1 || many_abilities?)
        sps = mons.uniq.first(2).map { |m| [m.name, abilities_of(GameData::Species.get(m.id))] }
        abs.uniq.each do |a|
          out[:rows] << row(_INTL("Can it have {1}?", a.name), nil, sps.map { |n, own| "#{n}: #{_INTL(own[a.id] || 'Not one of its abilities.')}" }.join(" "))
        end
      end
      out[:rows].concat(retype_rows(abs.map(&:id), species, worn, species ? (mons.length > 1 ? _INTL("the fusion") : who) : types.map(&:name).first(2).join("/"))) if ability.is_a?(Array)
      moves.each { |m| out[:rows].concat(move_rows(m, species, who, mons, types, ability, item)) }
      if (ability || item) && moves.empty? && (abs.length < 2 || many_abilities?)
        out[:rows].concat(in_all_rows(species, own, ability, item) + battle_rows(species, own, ability, item))
      elsif abs.empty? && items.empty? && moves.empty?
        out[:rows].concat(chart_rows(species, worn, types)) unless types.empty?
      end
      out[:rows] << row(_INTL("Together"), nil, _INTL("There is nothing to work out for these names together.")) if out[:rows].empty?
      picks.uniq.each { |e| out[:rows] << (e.id.is_a?(Array) && e.kind == :services ? row(e.name, nil, _INTL("Not in this game.")) : row(e.name, nil, own_text(e), [e])) }
    end

    # "does Draconize stack with a Dragon type": says so where it adds nothing
    def no_bonus_rows(species, types, abs)
      return [] if abs.empty? || (!species && types.empty?)
      return guarded("a same-type bonus") do
        abs.flat_map do |a|
          Battle.given_by_type(species, types, a.id).map do |t|
            name = GameData::Type.get(t).name
            row(_INTL("No extra {1} bonus", name), nil, _INTL("{1} gives {2} moves a same-type bonus only if its Pokémon isn't {2} type. This one is, so it has the bonus already.", a.name, name))
          end
        end
      end
    end

    # "x0.64" of two abilities: what each does alone, so it shows how they add up
    def each_alone(list, species, types, ability, item)
      ids = [ability].flatten.compact.uniq
      return list if ids.length < 2 || list.empty?
      same = proc { |f, fs| fs.find { |y| y[0] == f[0] && y[1] == f[1] && y[3] == f[3] && y[2] } }
      # the quick look is enough unless a row has a condition
      alone = [true, false].each do |quick|
        found = ids.map { |a| [GameData::Ability.get(a).name, Battle.facts(species, types, a, item, quick)] }
        break found if !quick || list.all? { |f| !f[2] || found.all? { |_n, fs| same.call(f, fs) } }
      end
      return list.map do |f|
        next f unless f[2]
        found = alone.map { |n, fs| (x = same.call(f, fs)) && "#{n} #{x[2].to_s.downcase}" }
        next f if found.include?(nil)
        f[0, 3] + [[f[3], _INTL("Alone: {1}.", found.join(", "))].compact.join(" ")] + f.drop(4)
      end
    end

    def titled(name, rows)
      return rows.map { |r| r = r.dup; r.head = "#{name}: #{r.head}"; r }
    end

    # Elite Redux's Color Change picks the holder's type before each hit, which the comparison doesn't do
    def same_damage(ability)
      er = [ability].flatten.include?(:COLORCHANGE) && defined?(::KIFER::ERVersions) && ::KIFER::ERVersions.on?
      return er ? _INTL("It can't be worked out here: the type changes before each hit.") : _INTL(SAME_DAMAGE)
    end

    # facts of 004_Battle as rows
    def battle_rows(species, types, ability, item)
      return guarded("a battle answer") do
        list = each_alone(Battle.facts(species, types, ability, item), species, types, ability, item).map { |f| fact_row(f) }
        # alone, its description is on the page already
        alone = !species && (types || []).empty? && [ability, item].flatten.compact.length < 2
        list << row(_INTL("Damage"), nil, same_damage(ability)) if list.empty? && !alone
        list
      end
    end

    # "x3 In all: Fairy hits, its own type's bonus included." or "Moonblast, ..."
    def in_all_rows(species, types, ability, item, id = nil)
      return [] if !species && (types || []).empty?
      return guarded("a battle answer") do
        Battle.in_all(species, types, ability, item, id).map do |t, kind, n|
          name = GameData::Type.get(t).name
          hits = id ? GameData::Move.get(id).name : kind ? _INTL("{1} {2} hits", name, _INTL(kind).downcase) : _INTL("{1} hits", name)
          row(_INTL("In all"), times(n), _INTL("{1}, its own type's bonus included.", hits), nil, n >= 1)
        end
      end
    end

    # Two abilities that both change a move's type, on one Pokémon: what the moves
    # become, and how that does on the picked type or Pokémon (foe)
    def retype_rows(ids, species, types, foe)
      return guarded("a move's new type") do
        ids = ids.uniq
        next [] if ids.count { |a| !Battle.retyped([a]).empty? } < 2
        # by the one that comes first: it can be the only one that counts
        found = ids.map { |a| [a, Battle.retyped([a] + (ids - [a]), species, types)] }
        found = found.first(1) if found.map { |_a, r| r.map { |(flags, new), (from, _n)| [flags, Array(new).sort, from] }.sort }.uniq.length == 1
        found.flat_map do |a, result|
          first = found.length > 1 ? _INTL("With {1} first.", GameData::Ability.get(a).name) : nil
          result.flat_map do |(flags, new), (from, n)|
            what = moves_of(from, new, flags == "k")
            out = [row(_INTL("Type"), nil, [first, _INTL("{1} become {2}.", what, Battle.type_names(new))].compact.join(" "))]
            out << row(_INTL("Against {1}", foe), times(n), [first, what + ".", _INTL("Abilities and items not counted.")].compact.join(" ")) unless foe.to_s.empty?
            out
          end
        end
      end
    end

    # "Normal moves", "All moves except Fire"
    def moves_of(types, new, sound)
      left = type_ids - types - [new]
      return sound ? _INTL("All sound moves") : _INTL("All moves") if left.empty?
      return sound ? _INTL("All sound moves except {1}", names_of(left)) : _INTL("All moves except {1}", names_of(left)) if types.length > 9
      return sound ? _INTL("{1} sound moves", names_of(types)) : _INTL("{1} moves", names_of(types))
    end

    def names_of(types)
      return types.map { |t| GameData::Type.get(t).name }.join(", ")
    end

    def fact_row(f)
      cond, head, value, text, good = f
      text = [cond && cond[0].upcase + cond[1..-1] + ".", text].compact.join(" ")
      return row(head, value == _INTL("None") ? times(0) : value, text, nil, good)
    end

    def move_rows(m, species, who, mons, types, ability, item)
      rows = []
      data = GameData::Move.get(m.id)
      mons.each do |p|
        sp = GameData::Species.get(p.id)
        can = KIF::TMSearch.learners(m.id).include?(sp.species)
        rows << row(p.name, nil, can ? learn_text(sp, m.id) : _INTL("Can't learn it."))
      end
      picked = types.map(&:id).first(2)
      source = OTHER_TYPE[data.function_code]
      source = nil if data.function_code == "169" && (ability || item) && (species || !picked.empty?)   # its user is known
      if ability || item
        rows.concat(guarded("a move's answer") do
          list = Battle.move_facts(species, species ? [] : picked, ability, item, m.id).map { |f| fact_row(f) }
          list << row(_INTL("{1}: damage", m.name), nil, same_damage(ability)) if list.empty? && !source && data.category != 2
          list << row(m.name, nil, _INTL("It does no damage, so there is no number to compare.")) if list.empty? && data.category == 2
          list = in_all_rows(species, species ? [] : picked, ability, item, m.id) + list unless source || data.category == 2
          list
        end)
      elsif !source && (species || !picked.empty?)
        rows.concat(guarded("a matchup") do
          foe = !types.empty? ? types.map(&:name).first(2).join("/") : mons.length > 1 ? _INTL("the fusion") : who
          if data.category == 2
            immune = Battle.immune?(m.id, species, picked)
            next [] if immune.nil?
            n = immune ? 0 : nil
            text = immune ? _INTL("It has no effect.") : _INTL("It isn't immune to {1}.", m.name)
          else
            n = Battle.matchup(data.type, species, picked, m.id)
            text = _INTL("{1} type.", GameData::Type.get(data.type).name)
            text += " " + _INTL("It does its set damage.") if n.nil?
          end
          text += " " + _INTL("Abilities and items not counted.")
          text = "#{who}. #{text}" if types.empty? && mons.length > 1
          [row(_INTL("Against {1}", foe), n && times(n), text)]
        end)
      end
      rows << row(_INTL("Type"), nil, [_INTL(source), (ability || item) && data.function_code != "002" ? _INTL("Boosts to a single type aren't shown.") : nil].compact.join(" "), [data.function_code == "090" ? entry(:services, :hiddenpower) : nil].compact) if source
      return rows
    end

    # types next to a Pokémon, or two types on one Pokémon
    def chart_rows(species, worn, types)
      return guarded("a type chart") do
        if species
          worn.uniq.map { |t| row(_INTL("Hit by {1}", GameData::Type.get(t).name), times(Battle.matchup(t, species, nil)), _INTL("Abilities and items not counted.")) }
        else
          type_rows(_INTL("Damage taken"), type_ids.map { |t| [t, Battle.matchup(t, nil, worn)] })
        end
      end
    end
  end
end
