#===============================================================================
# C-UI-04 – Glossary (player request, 2026-12-21)
# Pause menu > Glossary, or the shortcut on the Pokédex list: look up a Pokémon,
# ability, move, item, type, service or setting, or put up to five of them
# together ("Grass Pelt + Grass", "double Moon Spirit double Fairy").
#
#   001_Names    every name, and finding names in what was typed
#   002_Services help pages (kit test 471 checks the places against the maps)
#   003_Where    wild Pokémon on every map, for the mode this save plays
#   004_Battle   answers worked out with the game's own battle code
#   005_Places   item balls, gifts, shops, trades... (Data/KIF/glossary.txt)
#   006_Pages    what a page says; no drawing
#   007_Screen   the look
#   008_NotHere  Pokémon and items this game doesn't have
#   009_Trainers teams of Gym Leaders, the Elite Four, the rival and bosses
#
# Rules: names are matched, sentences are not parsed.
#===============================================================================
module KIF
  module Glossary
    Entry = Struct.new(:kind, :id, :name)
    KINDS = [:services, :pokemon, :abilities, :moves, :items, :types, :settings, :trainers].freeze
    KIND_NAMES = { :services => "Help", :pokemon => "Pokémon", :abilities => "Abilities", :moves => "Moves",
                   :items => "Items", :types => "Types", :settings => "Settings", :trainers => "Trainers" }.freeze
    # one of two same-named entries is meant when the text has its word
    KIND_WORDS = { "ability" => :abilities, "abilities" => :abilities, "move" => :moves, "moves" => :moves, "tm" => :moves,
                   "item" => :items, "items" => :items, "type" => :types, "types" => :types, "typing" => :types,
                   "setting" => :settings, "settings" => :settings, "option" => :settings }.freeze
    # words of a question that are never a name on their own
    FILLER = %w[a an and any are at be can catch change changes check code coded could did do does effect effects find for from
                game get gets give has have how i if in interact interacts into is it its kif learn like make me my nah of on
                or own pokemon pokémon same should stack stacks that the them there they this to twice two use vs want way
                what when where which who will with work works would you your double dual already benefit base see
                best training money sell nurse lost store phone calc quadruple quad 2x 3x 4x x2 x3 x4].freeze
    # words of a sentence that are a letter or two from a name ("just" and Gust): never a typo of it
    COMMON = %w[just think need still other using sure guys been send things most load kind around wanna fine little either seem
                everyone hows simply asking seen small project feel cool enter later ping stop activate normally plan newer page
                stay bring miss must call told started hall live damn names consider course house quite expect moved mine late
                audio receive familiar prevent heck fail cost site fairly race cover hits brought stays aint alone loss carry
                starts register comp blind related transfer create known spam confusing selection stealing doin regarding post
                follower playthrough replaced generated generate generation checking create technical president known hate
                difficult harder disabled].freeze
    # "double moon spirit", "moon spirit x2": an ability or type more than once
    HOW_MANY = { "double" => 2, "dual" => 2, "two" => 2, "twice" => 2, "2x" => 2, "x2" => 2, "triple" => 3, "3x" => 3, "x3" => 3,
              "quadruple" => 4, "quad" => 4, "4x" => 4, "x4" => 4 }.freeze
    HOW_MANY_AFTER = %w[twice x2 x3 x4].freeze
    MAX_PICKS = 5   # different names: four abilities (Elite Redux) and a type
    ALONE = [:services, :settings, :trainers].freeze   # these pages don't add up with another name
    # names in the data that several Pokémon share
    FORMS = { :NIDORANfE => "Female", :NIDORANmA => "Male", :ORICORIO_1 => "Baile", :ORICORIO_2 => "Pom-Pom", :ORICORIO_3 => "Pa'u", :ORICORIO_4 => "Sensu",
              :CASTFORM_SUNNY => "Sunny", :CASTFORM_RAINY => "Rainy", :CASTFORM_SNOWY => "Snowy", :LYCANROC_D => "Midday", :LYCANROC_N => "Midnight",
              :U_NECROZMA => "Ultra", :MELOETTA_A => "Aria", :MELOETTA_P => "Pirouette", :MINIOR_M => "Meteor", :MINIOR_C => "Core",
              :SHELLOS_E => "East Sea", :SHELLOS_W => "West Sea", :GASTRODON_E => "East Sea", :GASTRODON_W => "West Sea" }.freeze

    @index = nil

    module_function

    def plain(str)
      s = KIF::PixelFont.utf8(str).downcase
      return "question mark" if s =~ /\A\s*\?+\s*\z/   # the '?' sprite
      s = s.tr("àáâäãèéêëìíîïòóôöõùúûüçñ", "aaaaaeeeeiiiiooooouuuucn").gsub("œ", "oe").gsub("♀", " f").gsub("♂", " m")
      return s.gsub(/['’.\-]/, "").gsub(/[^\p{L}\p{N}]+/, " ").strip
    end

    def squash(str)
      return plain(str).delete(" ")
    end

    # Every name, and what a search needs of it: made again when game data was loaded
    # again (mods, randomizer), or the language, a mod's page or setting or a hidden setting changed
    def index
      hidden = KIF::SettingsScreen::HIDE_IF.keys.select { |n| KIF::SettingsScreen.hidden_row?(n) }
      token = [KIF::Perf.token, $PokemonSystem && $PokemonSystem.language, hidden, helps.length, mod_settings? && KIF::ModSettings.registry.length, rival_name]
      return @index if @index && @index[:token] == token
      mods = mod_texts
      lists = {
        :services => helps.map { |s| Entry.new(:services, s[:id], _INTL(s[:name])) },
        :pokemon => species.map { |s| Entry.new(:pokemon, s.id, mon_name(s)) },
        :abilities => collect(GameData::Ability, :abilities), :moves => collect(GameData::Move, :moves),
        :items => collect(GameData::Item, :items),
        :types => type_ids.map { |t| Entry.new(:types, t, GameData::Type.get(t).name) },
        :settings => settings_list(hidden, mods), :trainers => trainers_list
      }
      keys = {}
      add = proc { |name, e| (keys[squash(name)] ||= []) << e }
      KINDS.each { |k| lists[k].each { |e| add.call(e.name, e) } }
      species.zip(lists[:pokemon]).each do |s, e|
        next unless FORMS[s.id]
        [s.name, "#{_INTL(FORMS[s.id])} #{s.name}"].each { |n| add.call(n, e) }
        add.call("#{s.name} #{s.id == :NIDORANfE ? '♀' : '♂'}", e) if s.id.to_s.start_with?("NIDORAN")
      end
      help_words = lists[:services].zip(helps).map { |e, h| [e, h[:words].map { |w| squash(w) }] }
      # KIF's own pages come before a name, a mod's after it
      help_words.each { |e, ws| ws.each { |w| keys[w] = SERVICES.any? { |s| s[:id] == e.id } ? [e] | keys[w].to_a : keys[w].to_a | [e] } }
      add_trainer_words(keys, lists[:trainers])
      # a setting Options hides now ("Dupes clause" with Nuzlocke Off) is still on its help page
      lists[:services].zip(helps) { |e, h| h[:rows].each { |x| add.call(x[:setting], e) if hidden.include?(x[:setting]) && !keys[squash(x[:setting])] } }
      SETTING_WORDS.each { |n, list| (e = lists[:settings].find { |x| x.id[1] == n }) && list.each { |w| add.call(w, e) } }
      GameData::Nature.each { |n| add.call(n.name, lists[:services].find { |e| e.id == :nature }) }
      gone = NOT_HERE.reject { |n| keys[squash(n)] }.map { |n| Entry.new(:services, [:not_here, n], n) }
      gone.each { |e| add.call(e.name, e) }
      bike = lists[:items].find { |e| e.id == :BICYCLE }
      keys["bike"] ||= [bike] if bike
      keys.delete("")
      names = KINDS.flat_map { |k| lists[k].map { |e| [e, squash(e.name), plain(e.name).split(" ")] } }
      words = {}
      (names.flat_map { |n| n[2] } + (helps.flat_map { |s| s[:words] } + SETTING_WORDS.values.flatten + TRAINER_GROUPS.map(&:first) + TRAINERS.flat_map { |t| t[:words] }).flat_map { |t| plain(t).split(" ") }).each { |w| words[w] = true }
      return @index = {
        :token => token, :entries => lists, :keys => keys, :words => words, :names => names, :help_words => help_words,
        :gone => gone.map { |e| [e, squash(e.name)] }, :numbers => species.zip(lists[:pokemon]).map { |s, e| [s.id_number, e] }.to_h,
        :mods => mods, :about => lists[:settings].map { |e| [e, " " + plain("#{e.name} #{mods[e.id[1]] || setting_text(e.id[1])}") + " "] },
        :lengths => keys.keys.group_by(&:length), :near => {}, :ties => {}, :costs => {}
      }
    end

    # This game's Pokémon, then the ones mods add
    def species
      return ((1..NB_POKEMON).to_a + $POKEMONDATA_QUEUEING.to_a.map { |h| h[:id] }.compact).map { |n| GameData::Species.try_get(n) }.compact.uniq(&:id)
    end

    def mon_name(sp)
      return FORMS[sp.id] ? "#{sp.name} (#{_INTL(FORMS[sp.id])})" : sp.name
    end

    # The game's leftovers with no name of their own are left out
    def collect(data, kind)
      out = []
      data.each { |d| out << Entry.new(kind, d.id, d.name.to_s) unless ["", "unknownitem"].include?(squash(d.name)) }
      return out.uniq(&:name).sort_by { |e| plain(e.name) }
    end

    #---------------------------------------------------------------------------
    # Mods: a help page of their own, called while the mod loads
    #   KIF::Glossary.add_help(:id => :my_mod, :name => "My Mod", :words => ["my word"],
    #                          :rows => [{ :head => "Where", :text => "In the pause menu." }])
    # 002_Services says what a row can have. The same :id again replaces the page.
    #---------------------------------------------------------------------------
    def add_help(page)
      ok = page.is_a?(Hash) && page[:id].is_a?(Symbol) && SERVICES.none? { |s| s[:id] == page[:id] } && !page[:name].to_s.strip.empty? &&
           page[:rows].is_a?(Array) && page[:rows].all? { |r| r.is_a?(Hash) && r[:head].is_a?(String) && (r[:text] || r[:setting]).is_a?(String) }
      unless ok
        KIF.log("Glossary: a mod's page was left out. It needs an :id of its own, a :name and :rows, each with a :head and a :text (#{page.inspect[0, 120]})")
        return false
      end
      (@added ||= []).delete_if { |s| s[:id] == page[:id] }
      @added << page.merge(:name => page[:name].to_s, :words => Array(page[:words]).map(&:to_s))
      @index = nil
      return true
    end

    def helps
      return SERVICES + @added.to_a
    end

    def mod_settings?
      return KIF::Modules.visible?(:mod_settings) && KIF::ModSettings.active?
    end

    # {name => description}: the mods in Options > Mods, and the settings they add
    def mod_texts
      return {} unless KIF::Modules.visible?(:mod_settings)
      out = KIF::Mods.entries.map { |m| [m.name, KIF.safe_text(m.description)] }
      out += KIF::ModSettings.registry.map { |s| [KIF.safe_text(_INTL(s[:name].to_s)), KIF.safe_text(s[:description])] } if mod_settings?
      return out.reject { |n, _t| plain(n).empty? }.to_h
    end

    # PIF's fusion-only types ("Ice/Fire/Electric") are left out
    def type_ids
      return Battle::TYPES.select { |t| GameData::Type.exists?(t) }
    end

    # what Options shows now
    def settings_list(hidden, mods)
      out = []
      KIF::SettingsScreen::SECTIONS.each do |id, _label, _col, groups|
        groups.each { |_h, names| (names - hidden).each { |n| out << Entry.new(:settings, [id, n], _INTL(n)) } }
      end
      return (out + mods.keys.map { |n| Entry.new(:settings, [:mods, n], n) }).uniq(&:name)
    end

    def entry(kind, id)
      return index[:entries][kind].find { |e| e.id == id }
    end

    def entries(kind)
      return index[:entries][kind]
    end

    def not_here?(e)
      return e.kind == :services && e.id.is_a?(Array)
    end

    # The entries with exactly this name; "tm5" is TM05, "rare candies" Rare Candy
    def named(word)
      keys = index[:keys]
      return keys[word] || keys[word.sub(/\A([th]m)(?=\d\z)/) { $1 + "0" }] || keys[word.sub(/ies\z/, "y")]
    end

    #---------------------------------------------------------------------------
    # Names in typed text, longest first: [[Entry...], [words nothing matched]].
    # Up to one typo in 4-7 letters, two in 8 or more.
    #---------------------------------------------------------------------------
    MAX_WORDS = 8   # "Co-op: hold attacks for a ball"

    def names_in(text)
      idx = index
      words = plain(text).split(" ")
      hint = words.map { |w| KIND_WORDS[w] }.compact
      found = Array.new(words.length)
      taken = Array.new(words.length)   # [first word, words, exact]
      [true, false].each do |exact|
        [MAX_WORDS, words.length].min.downto(1) do |len|
          (0..words.length - len).each do |i|
            part = words[i, len]
            inside = taken[i, len].compact.uniq
            if exact
              next if !inside.empty? || (len == 1 && (FILLER.include?(part[0]) || KIND_WORDS[part[0]]))
              list = named(part.join)
            else
              next if (0...len).none? { |k| !taken[i + k] && !FILLER.include?(part[k]) && !KIND_WORDS[part[k]] }
              next if len == 1 && (idx[:words][part[0]] || (words.length > 1 && COMMON.include?(part[0])))   # a real word, not a typo
              next if inside.any? { |at, n, ex| !ex || at < i || at + n > i + len }
              key, d = close(part.join)
              next unless key
              next if len > 1 && other_words?(part, key)
              # "slep powder" is Sleep Powder, not Powder; "raichu evz" is still Raichu
              next if !inside.empty? && (d > 1 || inside.any? { |at, n, _ex| words[at, n].join.length >= key.length })
              next if (FILLER.include?(part[0]) && !key.start_with?(part[0])) || (FILLER.include?(part[-1]) && !key.end_with?(part[-1]))   # "me irst", not "is mew"
              list = idx[:keys][key]
            end
            next unless list
            inside.each { |at, _n, _ex| found[at] = nil }
            found[i] = list.find { |e| hint.include?(e.kind) } || list[0]
            len.times { |k| taken[i + k] = [i, len, exact] }
          end
        end
      end
      times = times_in(words, found, taken)
      left = words.each_index.reject { |i| taken[i] || FILLER.include?(words[i]) || KIND_WORDS[words[i]] }.map { |i| words[i] }
      at = found.each_index.select { |i| found[i] }
      picks = at.map { |i| found[i] }
      meant_types(picks, at.map { |i| times[i] }) unless hint.include?(:moves)
      names = picks.uniq.first(MAX_PICKS)
      picks = picks.zip(at).select { |e, _i| names.include?(e) }.flat_map { |e, i| [e] * how_many(e, times[i], names) }
      return [picks, left]
    end

    # An ability more than once only where a mod allows several; a type twice only
    # as the one type: "dual water ground" is Water and Ground
    def how_many(e, n, names)
      return n if n && e.kind == :abilities && many_abilities?
      return n == 2 && e.kind == :types && (names - [e]).none? { |x| x.kind == :types } ? 2 : 1
    end

    # {first word of a name => how many of it}, from a word before it or after it
    def times_in(words, found, taken)
      out = {}
      used = {}
      n = proc do |i|
        next if i < 0 || used[i] || !HOW_MANY[words[i]]
        # "triple" alone is also a help page
        next if taken[i] && !(taken[i][1] == 1 && found[i] && found[i].kind == :services)
        HOW_MANY[words[i]]
      end
      found.each_index do |i|
        next unless found[i] && [:abilities, :types, :moves].include?(found[i].kind)
        past = i + taken[i][1]
        spot = [i - 1, past].find { |k| n.call(k) && (k < i || HOW_MANY_AFTER.include?(words[k])) }
        next if !spot || (found[i].kind != :abilities && n.call(spot) != 2)
        out[i] = n.call(spot)
        used[spot] = true
        found[spot] = nil
      end
      return out
    end

    # "shadow ball psychic": beside a move or a type, a name that is both is the type
    # "double psychic" too, as a move can't be there twice
    def meant_types(picks, times = [])
      types = picks.map { |e| e.kind == :moves ? index[:keys][squash(e.name)].find { |x| x.kind == :types } : nil }
      picks.each_index do |i|
        next unless types[i]
        # of two such names the first stays a move: "psychic psychic"
        picks[i] = types[i] if times[i] || picks.each_index.any? { |k| k != i && (k < i || !types[k]) && [:moves, :types].include?(picks[k].kind) }
      end
    end

    # letters to change; two swapped ones ("fier") count as one
    def typos(a, b)
      return 9 if a.delete(b).length > 2 || b.delete(a).length > 2   # far apart: not worth counting
      d = KIF::API.distance(a, b)
      return 9 if d < 3 && a.delete("^0-9") != b.delete("^0-9")   # TM125 isn't a typo of TM105
      return d == 2 && a.length == b.length && a.chars.sort == b.chars.sort ? 1 : d
    end

    # the first letter can be the typo too: another one, missing or swapped
    def same_start?(name, typed)
      return name[0] == typed[0] || name[1] == typed[1] || (typed.length > 4 && name[1] == typed[0])
    end

    # "burn attack": real words with another start aren't a typo of Fury Attack ("mono stone" is one of Moon Stone)
    def other_words?(words, key)
      return words.length > 1 && key[0] != words[0][0] && words.all? { |w| index[:words][w] }
    end

    # The nearest key and its typos, or nil. Of two as near, a letter typed twice or once
    # too few comes first, then swapped ones, a missing one, an extra one, a wrong one
    def close(word)
      return nil if word.length < 4
      idx = index
      near = idx[:near]
      return near[word] if near.key?(word)
      limit = word.length < 8 ? 1 : 2
      best = nil
      all = []
      (word.length - limit..word.length + limit).each do |len|
        next if len < 4
        idx[:lengths][len].to_a.each do |key|
          next unless same_start?(key, word)
          d = typos(key, word)
          next if d > limit || (d > 1 && not_here?(idx[:keys][key][0]))   # Viridian isn't Virizion
          rank = [d, key.squeeze == word.squeeze ? 0 : key.length > word.length ? 2 : key.length < word.length ? 3 : key.chars.sort == word.chars.sort ? 1 : 4]
          best = [rank, key] if !best || (rank <=> best[0]) < 0
          all << [rank, key]
        end
      end
      idx[:ties][word] = all.select { |r, k| r[0] == best[0][0] && k != best[1] && k[0, 2] == word[0, 2] }.sort.map { |_r, k| k }.first(2) if best && word.length > 5
      return near[word] = best && [best[1], best[0][0]]
    end

    # The same text with a typo read as the other name it is as near to:
    # "dragonize" is a letter from Dragonite and from Draconize
    def other_readings(text)
      words = plain(text).split(" ")
      return words.uniq.flat_map do |w|
        next [] if FILLER.include?(w) || COMMON.include?(w) || index[:words][w] || index[:words][w.chomp("s")] || named(w) || !close(w)
        index[:ties][w].to_a.map { |k| names_in(words.map { |x| x == w ? k : x }.join(" "))[0].reject { |e| ALONE.include?(e.kind) } }
      end.reject(&:empty?).uniq
    end

    # Rows for a search: [[Entry, ...], ...], best first. A row of two or more
    # names is what happens between them.
    def search(text, max = 40)
      typed = squash(text)
      return [] if typed.empty?
      idx = index
      picks, left = names_in(text)
      # a help page, a setting or a trainer has nothing to add up with a name: "evolve haunter" is Haunter
      real = picks.reject { |e| ALONE.include?(e.kind) }
      # "gym leader misty": the group's first name is Brock
      joint = real.empty? ? [picks.find { |e| typed.include?(squash(e.name)) } || picks[0]].compact : real
      others = other_readings(text)
      # an ability is what goes with a type: "dragonize + dragon"
      if joint.any? { |e| e.kind == :types } && joint.none? { |e| e.kind == :abilities } && (better = others.find { |l| l.any? { |e| e.kind == :abilities } })
        others = [joint] + (others - [better])
        joint = picks = better
      end
      starts, rest = idx[:names].partition { |_e, s, _w| s.start_with?(typed) }.map { |l| l.map { |e, s, _w| [e, s] } }
      starts = starts.sort_by.with_index { |(_e, s), i| [s.length, i] } if typed.length > 2
      starts += idx[:gone].select { |_e, s| s.start_with?(typed) } if typed.length > 2
      exact = named(typed)
      near = close(typed) unless exact
      last = near if near && other_words?(plain(text).split(" "), near[0])   # "bolt absorb" may still mean Volt Absorb
      near = nil if last || picks.empty?
      out = []
      out << idx[:numbers][typed.to_i] if typed =~ /\A\d+\z/
      out.concat(starts.map(&:first)) if !exact && picks.length == 1 && typed.length > 3   # "goom" is Goomy, not a typo of Gloom
      out.concat(picks.select { |e| not_here?(e) }) unless real.empty?   # "excadrill raichu": one isn't in the game
      out << joint if !picks.empty? && left.empty?
      out.concat(others) if left.empty?
      out.concat(exact || (near ? idx[:keys][near[0]] : []))
      out.concat(idx[:help_words].select { |_e, ws| ws.any? { |w| w.start_with?(typed) } }.map(&:first)) if typed.length > 2
      out.concat(starts.map(&:first))
      out.concat(rest.select { |_e, s| s.include?(typed) }.map(&:first)) if typed.length > 2
      out << joint if joint.length > 1
      out.concat(others)
      out << joint.uniq if joint.uniq.length < joint.length   # "does moon spirit double fairy damage"
      out.concat(left.empty? ? picks + by_words(text) : by_words(text) + picks)
      # the last word is still being typed: "moon spirit cle"
      if picks.uniq.length.between?(1, MAX_PICKS - 1) && left.length == 1 && left[0].length > 2
        n = HOW_MANY[plain(text).split(" ")[-2]]
        idx[:names].each { |e, s, _w| out << (ALONE.include?(e.kind) ? [e] : real + [e] * how_many(e, n, real)) if s.start_with?(left[0]) }
      end
      out.concat(idx[:keys][last[0]]) if last
      # what a setting's description says, when nothing has that name
      out.concat(settings_about(text)) if out.length < 8
      return out.compact.map { |r| r.is_a?(Array) ? r : [r] }.uniq.first(max)
    end

    # Names with a word for every typed word: the same, its start ("spir"), or a
    # start with a typo. The fewer typos, the higher
    def by_words(text)
      typed = plain(text).split(" ") - FILLER
      return [] if typed.empty? || typed.all? { |w| w.length < 3 }
      idx = index
      costs = typed.map { |w| idx[:costs][w] ||= Hash.new { |h, n| h[n] = word_cost(w, n) } }
      out = []
      idx[:names].each do |e, _s, names|
        next if names.length < typed.length
        cost = costs.sum { |c| names.map { |n| c[n] }.min }
        out << [cost, names.length, e] if cost < 3
      end
      return out.sort_by.with_index { |(c, n, _e), i| [c, n, i] }.map { |x| x[2] }
    end

    def word_cost(typed, word)
      return 0 if word.start_with?(typed)
      return 9 if typed.length < 4 || !same_start?(word, typed) || @index[:words][typed]
      limit = typed.length < 8 ? 1 : 2
      best = [word, word[0, typed.length], word[0, typed.length + 1]].uniq.map { |w| (w.length - typed.length).abs > limit ? 9 : typos(typed, w) }.min
      return best <= limit ? best : 9
    end

    def settings_about(text)
      words = plain(text).split(" ") - FILLER - KIND_WORDS.keys
      return [] if words.empty?
      return index[:about].select { |_e, hay| words.all? { |w| hay.include?(" " + w + (w.length < 4 ? " " : "")) } }.map(&:first)
    end

    # A setting's description: KIF's own, or the one its mod gave
    def setting_text(name)
      d = KIF::SettingsScreen::DESCRIPTIONS[name] || (@index && @index[:mods][name])
      return d.is_a?(Array) ? d.join(" ") : d.to_s
    end

    def title(picks)
      return picks.uniq.map { |e| (n = picks.count(e)) > 1 ? "#{e.name} x#{n}" : e.name }.join(" + ")
    end
  end
end
