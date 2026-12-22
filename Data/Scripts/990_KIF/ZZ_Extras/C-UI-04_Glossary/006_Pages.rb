#===============================================================================
# Glossary – what a page says. page(picks) returns
#   { :title, :kind, :icons => [species], :intro => text, :rows => [Row] }
# Row: head, value ("x1.5" or nil), text, source (SOURCES), link (picks another
# page opens with, or [:open, section] for a setting), good (value's colour).
#===============================================================================
module KIF
  module Glossary
    Row = Struct.new(:head, :value, :text, :source, :link, :good)
    SOURCES = { :measured => "Measured", :data => "Game data", :checked => "Checked", :text => "Game text" }.freeze
    EVO_TEXT = { :AttackGreater => "Lv {1}, Attack above Defense", :DefenseGreater => "Lv {1}, Defense above Attack",
                 :AtkDefEqual => "Lv {1}, Attack equal to Defense" }.freeze

    module_function

    def row(head, value, text, source, link = nil, good = nil)
      return Row.new(head, value, text, source, link, good)
    end

    # The mode, the randomizer or the options can have changed since last time
    def open_book
      @wild = nil
      @machines = nil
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
      out[:rows] << row(_INTL("Nothing found"), nil, "", :data) if out[:rows].empty?
      return out
    end

    # a part that fails says so and leaves the rest of the page
    def guarded(what)
      return yield
    rescue StandardError => e
      KIF.log("Glossary: #{what} failed (#{e.class}: #{e.message} at #{e.backtrace && e.backtrace[0]})")
      return [row(_INTL("Error"), nil, _INTL("This one failed. Details are in Logs/KIF_log.txt."), :data)]
    end

    #---------------------------------------------------------------------------
    # One name
    #---------------------------------------------------------------------------
    def services_page(e, out)
      rows = service(e.id)[:rows]
      off = rows.any? { |r| r[:setting] } ? off_settings : []
      rows.each do |r|
        next if (r[:needs] && r[:needs].any? { |f| !KIF::Modules.active?(f) }) || (r[:if] && !r[:if].call) || off.include?(r[:setting])
        if r[:setting]
          s = entries(:settings).find { |x| x.id[1] == r[:setting] }
          out[:rows] << row(_INTL(r[:head]), nil, r[:text] ? KIF::Keys.fill(_INTL(r[:text])) : setting_line(r[:setting]), r[:text] ? :checked : :text, [s]) if s
          next
        end
        item, kind = service_item(r)
        if item && item_random?(GameData::Item.get(item), kind, r[:at] && r[:at][0])
          out[:rows] << row(_INTL(r[:head]), nil, _INTL("Randomized in this save."), :data)
          next
        end
        text = _INTL(r[:text])
        if r[:price]
          KIF::KurayShop.prepare
          price = KIF::KurayShop.prices[r[:price]] || [GameData::Item.get(r[:price]).price]
          text = text.sub("{price}", "$" + money(price[0]))
        end
        out[:rows] << row(_INTL(r[:head]), nil, KIF::Keys.fill(text), :checked)
      end
      out[:rows].concat(kuray_shop_rows) if e.id == :kurayshop
      out[:rows] << off_row if out[:rows].empty?
    end

    def off_row
      return row(_INTL("Off"), nil, _INTL("Its module is Off. Turn it on in Options > Modules."), :data)
    end

    # Settings the player can't see now: their module is Off
    def off_settings
      names = proc { |all| KIF::SettingsScreen.collect(all).flat_map { |x| [x[:name]] + x[:children].map { |c| c[:opt].name.to_s.strip } } }
      return names.call(true) - names.call(false)
    end

    def kuray_shop_rows
      return [] unless KIF::Modules.active?("F-ITEM-01_KurayShop")
      return KIF::KurayShop.prepare.map do |id|
        it = GameData::Item.get(id)
        row(it.name, "$" + money((KIF::KurayShop.prices[id] || [it.price])[0]), "", :data, [Entry.new(:items, it.id, it.name)])
      end
    end

    def setting_line(name)
      t = KIF::SettingsScreen::DESCRIPTIONS[name]
      on = t.is_a?(Array) && t.length == 2   # [Off, On]
      t = (t.is_a?(Array) ? t[-1] : t).to_s
      first = t[/\A.*?[.!?](?=\s|\z)/m] || t
      return (on ? _INTL("On:") + " " : "") + KIF::Keys.fill(first.gsub(/\s+/, " "))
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
      if off_settings.include?(name)
        out[:rows] << off_row
        return
      end
      cap = name == "Level Cap" ? KIF::LevelCap.cap : nil
      out[:rows] << row(_INTL("Cap now"), _INTL("Lv {1}", cap), "", :data) if cap
      out[:rows] << row(_INTL("Open in Settings"), nil, _INTL("Options > {1}", _INTL(sec[1])), :data, [:open, section])
    end

    def pokemon_page(e, out)
      sp = GameData::Species.get(e.id)
      types = [sp.type1, sp.type2].uniq
      out[:rows] << row(_INTL("Type"), nil, types.map { |t| GameData::Type.get(t).name }.join(" / "), :data, types.map { |t| entry(:types, t) }.compact)
      out[:rows] << row(_INTL("Base stats"), nil, stats_text(sp.base_stats), :data)
      found = guarded("where a Pokémon is") { where_rows(e.id) } + evolution_rows(sp)
      found << row(_INTL("Where"), nil, _INTL("No known place."), :data) if found.empty?
      out[:rows].concat(found)
      abilities_of(sp).each do |a, text|
        ab = GameData::Ability.try_get(a)
        next unless ab
        out[:rows] << row(ab.name, nil, _INTL(text), :data, [Entry.new(:abilities, ab.id, ab.name), e])
      end
      [sp.wild_item_common, sp.wild_item_uncommon, sp.wild_item_rare].compact.uniq.each do |i|
        it = GameData::Item.try_get(i)
        out[:rows] << row(it.name, nil, _INTL("Wild ones can hold it."), :data, [Entry.new(:items, it.id, it.name)]) if it
      end
      out[:rows] << row(_INTL("Egg groups"), nil, sp.egg_groups.map { |x| GameData::EggGroup.get(x).name }.join(", "), :data)
      out[:rows] << row(_INTL("Pokédex number"), nil, sp.id_number.to_s, :data)
    end

    def stats_text(s)
      names = [["HP", :HP], ["Atk", :ATTACK], ["Def", :DEFENSE], ["Sp. Atk", :SPECIAL_ATTACK], ["Sp. Def", :SPECIAL_DEFENSE], ["Speed", :SPEED]]
      return names.map { |n, id| "#{_INTL(n)} #{s[id]}" }.join(", ") + ". " + _INTL("Total {1}.", names.sum { |_n, id| s[id] })
    end

    # As the player's own fusion has it: the Fusion settings count
    def fusion_rows(head, body)
      mon = Pokemon.new(GameData::Species.get("B#{body.id_number}H#{head.id_number}".to_sym).id, 50, $Trainer, false)
      t = [mon.type1, mon.type2].uniq
      return [row(_INTL("{1} head, {2} body", head.name, body.name), nil, "#{t.map { |x| GameData::Type.get(x).name }.join(' / ')}. #{stats_text(mon.kif_effective_base_stats)} " + _INTL("Number {1}.", mon.species_data.id_number), :data, t.map { |x| entry(:types, x) }.compact)]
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
      out[:rows] << row(_INTL("Pokémon"), nil, _INTL("None has it."), :data) if have.empty?
    end

    def moves_page(e, out)
      m = GameData::Move.get(e.id)
      out[:intro] = m.description
      out[:rows] << row(_INTL("Type"), nil, "#{GameData::Type.get(m.type).name}, #{[_INTL('Physical'), _INTL('Special'), _INTL('Status')][m.category]}", :data, [entry(:types, m.type)].compact)
      power = m.base_damage > 1 ? m.base_damage : (m.base_damage == 1 ? _INTL("varies") : _INTL("none"))
      out[:rows] << row(_INTL("Numbers"), nil, _INTL("Power {1}, accuracy {2}, PP {3}", power, m.accuracy == 0 ? _INTL("never misses") : m.accuracy, m.total_pp), :data)
      machines_for(m.id).each { |it| out[:rows] << row(it.name, nil, machine_text(it.id), :data, [Entry.new(:items, it.id, it.name)]) }
      out[:rows].concat(tutor_rows(m.id))
      KIF::TMSearch.learners(m.id).map { |sp| GameData::Species.get(GameData::Species.get(sp).species) }.uniq(&:name).each do |s|
        out[:rows] << row(s.name, nil, learn_text(s, m.id), :data, [Entry.new(:pokemon, s.id, s.name)])
      end
    end

    # where a TM is, the first places
    def machine_text(id)
      list = item_rows(id).first(3).map { |r| [r.head, r.value, r.text].compact.reject(&:empty?).join(", ").chomp(".") }
      return list.empty? ? _INTL("No known place.") : list.join(". ") + "."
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
        out[:rows].concat(battle_rows(nil, nil, nil, it.id))
      end
      spots = item_rows(it.id)
      out[:rows].concat(spots)
      out[:rows] << row(_INTL("Where"), nil, _INTL("No known place."), :data) if spots.empty?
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
        fused.each { |head, body, _f| out[:rows].concat(guarded("a fusion") { fusion_rows(head, body) }) }
        [[a, b], [b, a]].each do |from, to|
          list = from.get_evolutions(true).select { |x| x[0] == to.species }
          next if list.empty?
          out[:rows] << row(_INTL("Evolution"), nil, _INTL("{1} into {2}: {3}", from.name, to.name, list.map { |x| evo_text(x[1], x[2]) }.uniq.join(", ")), :data)
        end
        species = fused[0][2].id
        out[:rows] << row(_INTL("Only two fuse"), nil, _INTL("The first two were used."), :checked) if mons.length > 2
      elsif mons.length == 1
        species = mons[0].id
      end
      worn = types.map(&:id).first(2)
      own = species ? [] : worn   # with a Pokémon, its own types count
      ability = abs[0] && abs[0].id
      item = items[0] && items[0].id
      if abs.length > 1 && many_abilities?
        ability = abs.map(&:id)
      elsif abs.length > 1
        out[:rows] << row(_INTL("One ability"), nil, _INTL("A Pokémon has one ability, so these can't add up on it."), :checked)
        abs.uniq.each { |x| out[:rows].concat(titled(x.name, battle_rows(species, own, x.id, item))) }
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
        out[:rows].concat(battle_rows(species, own, ability, item))
      elsif abs.empty? && items.empty? && moves.empty?
        out[:rows].concat(chart_rows(species, worn, types)) unless types.empty?
      end
      picks.uniq.each { |e| out[:rows] << (e.id.is_a?(Array) && e.kind == :services ? row(e.name, nil, _INTL("Not in this game."), :checked) : row(e.name, nil, _INTL("Open its own page."), :data, [e])) }
    end

    def titled(name, rows)
      return rows.map { |r| r = r.dup; r.head = "#{name}: #{r.head}"; r }
    end

    # facts of 004_Battle as rows
    def battle_rows(species, types, ability, item)
      return guarded("a battle answer") do
        list = Battle.facts(species, types, ability, item).map { |f| fact_row(f) }
        # alone, its description is on the page already
        list << row(_INTL("Plain hits"), nil, _INTL("The same with and without it."), :measured) if list.empty? && (species || !(types || []).empty?)
        list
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
          list = Battle.move_facts(species, species ? [] : types.map(&:id).first(2), ability, item, m.id).map { |f| fact_row(f) }
          list << row(m.name, nil, _INTL("Its damage is the same with and without it."), :measured) if list.empty? && data.category != 2
          list
        end)
      elsif data.category != 2
        target = types.map(&:id).first(2)
        if !target.empty? || species
          rows.concat(guarded("a matchup") do
            n = Battle.matchup(data.type, species, target, m.id)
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
