#===============================================================================
# Glossary – what a page says. page(picks) returns
#   { :title, :kind, :icons => [species], :intro => text, :rows => [Row] }
# Row: head, value ("x1.5" or nil), text, source (SOURCES), link (picks another
# page opens with, or [:open, section] for a setting), good (value's colour).
#===============================================================================
module KIF
  module Glossary
    Row = Struct.new(:head, :value, :text, :source, :link, :good)
    SOURCES = { :measured => "Measured", :data => "Game data", :checked => "Checked", :text => "Game text", :unknown => "Not known" }.freeze
    EVO_TEXT = { :AttackGreater => "Lv {1}, Attack above Defense", :DefenseGreater => "Lv {1}, Defense above Attack",
                 :AtkDefEqual => "Lv {1}, Attack equal to Defense" }.freeze

    module_function

    def row(head, value, text, source, link = nil, good = nil)
      return Row.new(head, value, text, source, link, good)
    end

    # The mode, the randomizer or the options can have changed since last time
    def open_book
      @wild = nil
      @all_times = nil
      @pages = {}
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
      out[:rows] << row(_INTL("Nothing found"), nil, _INTL("The game's data has nothing on this."), :unknown) if out[:rows].empty?
      return out
    end

    # a part that fails says so and leaves the rest of the page
    def guarded(what)
      return yield
    rescue StandardError => e
      KIF.log("Glossary: #{what} failed (#{e.class}: #{e.message} at #{e.backtrace && e.backtrace[0]})")
      return [row(_INTL("Not worked out"), nil, _INTL("The game couldn't answer this one."), :unknown)]
    end

    #---------------------------------------------------------------------------
    # One name
    #---------------------------------------------------------------------------
    def services_page(e, out)
      service(e.id)[:rows].each do |r|
        if r[:setting]
          s = entries(:settings).find { |x| x.id[1] == r[:setting] }
          out[:rows] << row(r[:head], nil, setting_line(r[:setting]), :text, [s]) if s
          next
        end
        next if r[:needs] && r[:needs].any? { |f| !KIF::Modules.active?(f) }
        text = _INTL(r[:text])
        if r[:price]
          KIF::KurayShop.prepare
          price = KIF::KurayShop.prices[r[:price]] || [GameData::Item.get(r[:price]).price]
          text = text.sub("{price}", "$" + money(price[0]))
        end
        text = text.sub("{ACTION}", KIF::Keys.name(Input::ACTION))
        out[:rows] << row(_INTL(r[:head]), nil, text, :checked)
      end
    end

    def setting_line(name)
      t = KIF::SettingsScreen::DESCRIPTIONS[name]
      t = (t.is_a?(Array) ? t[-1] : t).to_s
      first = t[/\A.*?[.!?](?=\s|\z)/m] || t
      return first.gsub(/\s+/, " ")
    end

    def settings_page(e, out)
      section, name = e.id
      sec = KIF::SettingsScreen::SECTIONS.find { |x| x[0] == section }
      text = KIF::SettingsScreen::DESCRIPTIONS[name]
      it = guarded("a setting") { KIF::SettingsScreen.collect(true) + KIF::SettingsScreen.pif_items(false)[0] }.find { |x| x.is_a?(Hash) && x[:name] == name }
      opt = it && it[:opt]
      text ||= opt.description if opt
      text = text.reverse if text.is_a?(Array) && opt && opt.instance_variable_get(:@kif_bool_flip)   # written On-first
      if text.is_a?(Array)
        names = opt && KIF::SettingsScreen.choices?(opt) && opt.values.length == text.length ? opt.values : []
        now = opt ? (opt.get rescue nil) : nil
        text.each_with_index { |l, i| out[:rows] << row(names[i] || e.name, !names.empty? && now == i ? _INTL("Now") : nil, KIF::Keys.fill(l.to_s), :text) unless l.to_s.empty? }
      else
        out[:intro] = KIF::Keys.fill(text.to_s)
      end
      out[:rows] << row(_INTL("Open in Settings"), nil, _INTL("Options > {1}", _INTL(sec[1])), :data, [:open, section])
    end

    def pokemon_page(e, out)
      sp = GameData::Species.get(e.id)
      types = [sp.type1, sp.type2].uniq
      out[:rows] << row(_INTL("Type"), nil, types.map { |t| GameData::Type.get(t).name }.join(" / "), :data, types.map { |t| entry(:types, t) }.compact)
      out[:rows].concat(guarded("where a Pokémon is") { where_rows(e.id) })
      out[:rows].concat(evolution_rows(sp))
      if out[:rows].length == 1
        out[:rows] << row(_INTL("Where"), nil, _INTL("Not found in the wild, as a gift or in a trade."), :data)
      end
      abilities_of(sp).each do |a, text|
        ab = GameData::Ability.try_get(a)
        next unless ab
        out[:rows] << row(ab.name, nil, _INTL(text), :data, [Entry.new(:abilities, ab.id, ab.name), e])
      end
      [sp.wild_item_common, sp.wild_item_uncommon, sp.wild_item_rare].compact.uniq.each do |i|
        it = GameData::Item.try_get(i)
        out[:rows] << row(it.name, nil, _INTL("Wild ones can hold it."), :data, [Entry.new(:items, it.id, it.name)]) if it
      end
    end

    def evolution_rows(sp)
      rows = []
      from = sp.get_previous_species
      if from && from != sp.species && (f = GameData::Species.try_get(from))
        how = f.get_evolutions(true).select { |x| x[0] == sp.species }.map { |x| evo_text(x[1], x[2]) }.uniq
        rows << row(_INTL("Evolves from {1}", f.name), nil, how.empty? ? _INTL("Breed it to get {1}.", f.name) : how.join(", "), :data, [Entry.new(:pokemon, f.id, f.name)])
      end
      sp.get_evolutions(true).group_by { |x| x[0] }.each do |to, list|
        t = GameData::Species.try_get(to)
        rows << row(_INTL("Evolves into {1}", t.name), nil, list.map { |x| evo_text(x[1], x[2]) }.uniq.join(", "), :data, [Entry.new(:pokemon, t.id, t.name)]) if t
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

    def abilities_page(e, out)
      ab = GameData::Ability.get(e.id)
      out[:intro] = ab.description
      out[:rows].concat(battle_rows(nil, nil, ab.id, nil))
      have = entries(:pokemon).map do |p|
        text = abilities_of(GameData::Species.get(p.id))[ab.id]
        [p, _INTL(text)] if text
      end.compact
      out[:rows].concat(have.map { |p, t| row(p.name, nil, t, :data, [e, p]) })
      out[:rows] << row(_INTL("Pokémon"), nil, _INTL("None has it in this game's data."), :data) if have.empty?
    end

    def moves_page(e, out)
      m = GameData::Move.get(e.id)
      out[:intro] = m.description
      out[:rows] << row(_INTL("Type"), nil, "#{GameData::Type.get(m.type).name}, #{[_INTL('Physical'), _INTL('Special'), _INTL('Status')][m.category]}", :data, [entry(:types, m.type)].compact)
      power = m.base_damage > 1 ? m.base_damage : (m.base_damage == 1 ? _INTL("varies") : _INTL("none"))
      out[:rows] << row(_INTL("Numbers"), nil, _INTL("Power {1}, accuracy {2}, PP {3}", power, m.accuracy == 0 ? _INTL("never misses") : m.accuracy, m.total_pp), :data)
      machines_for(m.id).each { |it| out[:rows] << row(it.name, nil, _INTL("Teaches it."), :data, [Entry.new(:items, it.id, it.name)]) }
      out[:rows].concat(tutor_rows(m.id))
      KIF::TMSearch.learners(m.id).each do |sp|
        s = GameData::Species.get(sp)
        out[:rows] << row(s.name, nil, learn_text(s, m.id), :data, [Entry.new(:pokemon, s.id, s.name)])
      end
    end

    def machines_for(move)
      out = []
      GameData::Item.each { |i| out << i if i.is_machine? && i.move == move }
      return out
    end

    def learn_text(sp, move)
      ways = sp.moves.select { |lv, m| m == move }.map { |lv, _m| lv == 0 ? _INTL("on evolving") : _INTL("at Lv {1}", lv) }.uniq
      ways << (machines_for(move).empty? ? _INTL("from a tutor") : _INTL("by TM or tutor")) if sp.tutor_moves.include?(move)
      ways << _INTL("as an Egg move") if sp.egg_moves.include?(move)
      return ways.empty? ? _INTL("Learns it.") : _INTL("Learns it {1}.", ways.join(", "))
    end

    def items_page(e, out)
      it = GameData::Item.get(e.id)
      out[:intro] = it.description
      if it.is_machine? && it.move && GameData::Move.exists?(it.move)
        m = GameData::Move.get(it.move)
        out[:rows] << row(m.name, nil, _INTL("The move it teaches."), :data, [Entry.new(:moves, m.id, m.name)])
      else
        found = battle_rows(nil, nil, nil, it.id)
        out[:rows].concat(found) unless found.length == 1 && found[0].source == :unknown
      end
      spots = item_rows(it.id)
      out[:rows].concat(spots)
      out[:rows] << row(_INTL("Where"), nil, _INTL("Not found on the ground, as a gift, in a shop or on a wild Pokémon. Quest and random rewards aren't listed."), :data) if spots.empty?
    end

    def types_page(e, out)
      groups = lambda do |head, mods|
        [[4.0, "x4"], [2.0, "x2"], [0.5, "x0.5"], [0.25, "x0.25"], [0.0, "None"]].each do |n, label|
          list = mods.select { |_t, v| v == n }.map { |t, _v| GameData::Type.get(t).name }
          out[:rows] << row(head, _INTL(label), list.join(", "), :measured, nil, nil) unless list.empty?
        end
      end
      guarded("a type chart") do
        groups.call(_INTL("Its moves against"), type_ids.map { |t| [t, Battle.matchup(e.id, nil, [t])] })
        groups.call(_INTL("Hit by"), type_ids.map { |t| [t, Battle.matchup(t, nil, [e.id])] })
      end
    end

    #---------------------------------------------------------------------------
    # Two to four names
    #---------------------------------------------------------------------------
    def together(picks, out)
      by = KINDS.map { |k| [k, picks.select { |e| e.kind == k }] }.to_h
      mons, types, abs, items, moves = by[:pokemon], by[:types], by[:abilities], by[:items], by[:moves]
      species = nil
      if mons.length >= 2
        a, b = mons.first(2).map { |m| GameData::Species.get(m.id) }
        fused = [[a, b], [b, a]].uniq.map { |head, body| [head, body, GameData::Species.get("B#{body.id_number}H#{head.id_number}".to_sym)] }
        fused.each do |head, body, f|
          t = [f.type1, f.type2].uniq
          out[:rows] << row(_INTL("{1} head, {2} body", head.name, body.name), nil, t.map { |x| GameData::Type.get(x).name }.join(" / "), :data, t.map { |x| entry(:types, x) }.compact)
        end
        [a, b].each { |s| out[:rows].concat(evolution_rows(s).select { |r| [a, b].any? { |o| r.link && r.link[0].id == o.species && s.species != o.species && r.head.start_with?(_INTL("Evolves into {1}", o.name)) } }.each { |r| r.head = "#{s.name}: #{r.head}" }) }
        species = fused[0][2].id
        out[:rows] << row(_INTL("Only two fuse"), nil, _INTL("The first two were used."), :checked) if mons.length > 2
      elsif mons.length == 1
        species = mons[0].id
      end
      worn = types.map(&:id).first(2)
      ability = abs[0] && abs[0].id
      item = items[0] && items[0].id
      if abs.length > 1 && many_abilities?
        ability = abs.map(&:id)
      elsif abs.length > 1
        out[:rows] << row(_INTL("One ability"), nil, _INTL("A Pokémon has one ability, so these can't add up on it."), :checked)
        each = abs.uniq.map { |x| titled(x.name, battle_rows(species, worn, x.id, item)) }
        each[0...-1].each { |list| list.pop if list.length > 1 }   # "Not tried" once
        each[-1][-1].head = _INTL("Not tried") if each[-1].length > 1
        out[:rows].concat(each.flatten(1))
        ability = nil
      end
      out[:rows] << row(_INTL("One held item"), nil, _INTL("A Pokémon holds one item. {1} was used.", items[0].name), :checked) if items.length > 1
      if species && abs.length > 0 && (abs.length == 1 || many_abilities?)
        sps = mons.first(2).map { |m| GameData::Species.get(m.id) }
        abs.uniq.each do |a|
          has = sps.any? { |s| abilities_of(s)[a.id] }
          out[:rows] << row(_INTL("Can it have {1}?", a.name), nil, has ? _INTL("Yes, it's one of its abilities.") : _INTL("Not by itself: it isn't one of its abilities."), :data)
        end
      end
      moves.each { |m| out[:rows].concat(move_rows(m, species, mons, types, ability, item)) }
      if (ability || item) && moves.empty? && (abs.length < 2 || many_abilities?)
        out[:rows].concat(battle_rows(species, worn, ability, item))
      elsif abs.empty? && items.empty? && moves.empty?
        out[:rows].concat(chart_rows(species, worn, types)) unless types.empty?
      end
      picks.uniq.each { |e| out[:rows] << row(e.name, nil, _INTL("Open its own page."), :data, [e]) }
    end

    def titled(name, rows)
      return rows.map { |r| r = r.dup; r.head = "#{name}: #{r.head}"; r }
    end

    # facts of 004_Battle as rows
    def battle_rows(species, types, ability, item)
      return guarded("a battle answer") do
        list = Battle.facts(species, types, ability, item).map { |f| fact_row(f) }
        if list.empty?
          tip = species || !(types || []).empty? ? _INTL("Nothing changed in what was tried.") : _INTL("Nothing changed on a plain Pokémon. Add a Pokémon, type or move to it.")
          next [row(_INTL("In battle"), nil, tip + " " + _INTL("Not tried:") + " " + _INTL(NOT_TRIED), :unknown)]
        end
        list << row(_INTL("Not tried"), nil, _INTL(NOT_TRIED), :unknown)
      end
    end

    def fact_row(f)
      cond, head, value, text, good = f
      text = [cond && cond[0].upcase + cond[1..-1] + ".", text].compact.join(" ")
      text += " " + _INTL("Without it, a burn halves this.") if cond == _INTL("while burned") && head == _INTL("Damage")
      return row(head, value, text, :measured, nil, good)
    end

    def move_rows(m, species, mons, types, ability, item)
      rows = []
      data = GameData::Move.get(m.id)
      mons.each do |p|
        sp = GameData::Species.get(p.id)
        can = KIF::TMSearch.learners(m.id).include?(sp.species)
        rows << row(p.name, nil, can ? learn_text(sp, m.id) : _INTL("Can't learn it."), :data)
      end
      if ability || item
        rows.concat(guarded("a move's answer") do
          list = Battle.move_facts(species, types.map(&:id).first(2), ability, item, m.id).map { |f| fact_row(f) }
          list << row(_INTL("In battle"), nil, _INTL("{1} did the same with and without it.", m.name) + " " + _INTL("Not tried:") + " " + _INTL(NOT_TRIED), :unknown) if list.empty?
          list
        end)
      elsif data.category != 2
        target = types.map(&:id).first(2)
        if !target.empty? || species
          rows.concat(guarded("a matchup") do
            n = Battle.matchup(data.type, species, target)
            who = types.empty? ? mons.map(&:name).first(2).join("/") : types.map(&:name).first(2).join("/")
            [row(_INTL("Against {1}", who), Battle.times(n), _INTL("{1} type. Abilities and items not counted.", GameData::Type.get(data.type).name), :measured)]
          end)
        end
      end
      return rows
    end

    # types next to a Pokémon, or two types on one Pokémon
    def chart_rows(species, worn, types)
      return guarded("a type chart") do
        if species
          worn.map { |t| row(_INTL("Hit by {1}", GameData::Type.get(t).name), Battle.times(Battle.matchup(t, species, nil)), _INTL("Abilities and items not counted."), :measured) }
        else
          mods = type_ids.map { |t| [t, Battle.matchup(t, nil, worn)] }
          [4.0, 2.0, 1.0, 0.5, 0.25, 0.0].map do |n|
            list = mods.select { |_t, v| v == n }.map { |t, _v| GameData::Type.get(t).name }
            row(_INTL("Damage taken"), Battle.times(n), list.join(", "), :measured) unless list.empty?
          end.compact
        end
      end
    end
  end
end
