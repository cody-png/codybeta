#===============================================================================
# C-UI-04 – Glossary (player request, 2026-12-21)
# Pause menu > Glossary, or the shortcut on the Pokédex list: look up a Pokémon,
# ability, move, item, type, service or setting, or put up to four of them
# together ("Grass Pelt + Grass", "Light Ball + Pikachu + Raichu").
#
#   001_Names    every name, and finding names in what was typed
#   002_Services help pages (kit test 471 checks the places against the maps)
#   003_Where    wild Pokémon on every map, for the mode this save plays
#   004_Battle   answers worked out with the game's own battle code
#   005_Places   item balls, gifts, shops, trades... (Data/KIF/glossary.txt)
#   006_Pages    what a page says; no drawing
#   007_Screen   the look
#
# Rules: names are matched, sentences are not parsed. Every line has a source.
#===============================================================================
module KIF
  module Glossary
    Entry = Struct.new(:kind, :id, :name)
    KINDS = [:services, :pokemon, :abilities, :moves, :items, :types, :settings].freeze
    KIND_NAMES = { :services => "Help", :pokemon => "Pokémon", :abilities => "Abilities", :moves => "Moves",
                   :items => "Items", :types => "Types", :settings => "Settings" }.freeze
    # one of two same-named entries is meant when the text has its word
    KIND_WORDS = { "ability" => :abilities, "abilities" => :abilities, "move" => :moves, "moves" => :moves, "tm" => :moves,
                   "item" => :items, "items" => :items, "type" => :types, "types" => :types, "typing" => :types,
                   "setting" => :settings, "settings" => :settings, "option" => :settings }.freeze
    # words of a question that are never a name on their own
    FILLER = %w[a an and any are at be can catch change changes check code coded could did do does effect effects find for from
                game get gets give has have how i if in interact interacts into is it its kif learn like make me my nah of on
                or own pokemon pokémon same should stack stacks that the them there they this to twice two use vs want way
                what when where which who will with work works would you your double dual already benefit base see
                best training money sell nurse lost store phone calc].freeze
    MAX_PICKS = 4

    @index = nil

    module_function

    def plain(str)
      s = KIF::PixelFont.utf8(str).downcase
      return "question mark" if s =~ /\A\s*\?+\s*\z/   # the '?' sprite
      s = s.tr("àáâäãèéêëìíîïòóôöõùúûüçñ", "aaaaaeeeeiiiiooooouuuucn").gsub("♀", " f").gsub("♂", " m")
      return s.gsub(/['’.\-]/, "").gsub(/[^a-z0-9]+/, " ").strip
    end

    def squash(str)
      return plain(str).delete(" ")
    end

    # { :entries => {kind => [Entry]}, :keys => {squashed name => [Entry]} }, made
    # again when game data was loaded again (mods, randomizer, new texts)
    def index
      token = KIF::Perf.token
      return @index if @index && @index[:token] == token
      lists = {
        :services => SERVICES.map { |s| Entry.new(:services, s[:id], _INTL(s[:name])) },
        :pokemon => (1..NB_POKEMON).map { |n| GameData::Species.try_get(n) }.compact.uniq(&:id).map { |s| Entry.new(:pokemon, s.id, s.name) },
        :abilities => collect(GameData::Ability, :abilities), :moves => collect(GameData::Move, :moves),
        :items => collect(GameData::Item, :items),
        :types => type_ids.map { |t| Entry.new(:types, t, GameData::Type.get(t).name) },
        :settings => settings_list
      }
      keys = {}
      KINDS.each { |k| lists[k].each { |e| (keys[squash(e.name)] ||= []) << e } }
      lists[:services].each { |e| service(e.id)[:words].each { |w| keys[squash(w)] = [e] | keys[squash(w)].to_a } }
      SETTING_WORDS.each { |n, words| (e = lists[:settings].find { |x| x.id[1] == n }) && words.each { |w| (keys[squash(w)] ||= []) << e } }
      GameData::Nature.each { |n| (keys[squash(n.name)] ||= []) << lists[:services].find { |e| e.id == :nature } }
      NOT_HERE.each { |n| keys[squash(n)] ||= [Entry.new(:services, [:not_here, n], n)] }
      bike = lists[:items].find { |e| e.id == :BICYCLE }
      keys["bike"] ||= [bike] if bike
      keys.delete("")
      words = {}
      KINDS.each { |k| lists[k].each { |e| plain(e.name).split(" ").each { |w| words[w] = true } } }
      (SERVICES.flat_map { |s| s[:words] } + SETTING_WORDS.values.flatten).each { |t| plain(t).split(" ").each { |w| words[w] = true } }
      return @index = { :token => token, :entries => lists, :keys => keys, :words => words }
    end

    def collect(data, kind)
      out = []
      data.each { |d| out << Entry.new(kind, d.id, d.name.to_s) unless d.name.to_s.strip.empty? }
      return out.uniq { |e| [e.id, e.name] }.uniq(&:name).sort_by { |e| plain(e.name) }
    end

    # PIF's fusion-only types ("Ice/Fire/Electric") are left out
    def type_ids
      return Battle::TYPES.select { |t| GameData::Type.exists?(t) }
    end

    def settings_list
      out = []
      KIF::SettingsScreen::SECTIONS.each do |id, _label, _col, groups|
        groups.each { |_h, names| names.each { |n| out << Entry.new(:settings, [id, n], _INTL(n)) } }
      end
      return out.uniq(&:name)
    end

    def entry(kind, id)
      return index[:entries][kind].find { |e| e.id == id }
    end

    def entries(kind)
      return index[:entries][kind]
    end

    #---------------------------------------------------------------------------
    # Names in typed text, longest first: [[Entry...], [words nothing matched]].
    # Up to one typo in 4-7 letters, two in 8 or more.
    #---------------------------------------------------------------------------
    def names_in(text)
      words = plain(text).split(" ")
      hint = words.map { |w| KIND_WORDS[w] }.compact
      found = Array.new(words.length)
      taken = Array.new(words.length, false)
      [true, false].each do |exact|
        [4, words.length].min.downto(1) do |len|
          (0..words.length - len).each do |i|
            next if taken[i, len].any?
            part = words[i, len]
            next if part.all? { |w| FILLER.include?(w) || KIND_WORDS[w] } && !(exact && len > 1)
            next if !exact && len == 1 && index[:words][part[0]]   # a real word, not a typo
            next if !exact && (FILLER.include?(part[0]) || FILLER.include?(part[-1]))
            list = exact ? index[:keys][part.join] : close(part.join)
            next if !list || list.empty?
            found[i] = list.find { |e| hint.include?(e.kind) } || list[0]
            len.times { |k| taken[i + k] = true }
          end
        end
      end
      left = words.each_index.reject { |i| taken[i] || FILLER.include?(words[i]) || KIND_WORDS[words[i]] }.map { |i| words[i] }
      return [found.compact.first(MAX_PICKS), left]
    end

    # letters to change; two swapped ones ("fier") count as one
    def typos(a, b)
      d = KIF::API.distance(a, b)
      return 9 if d < 3 && a.delete("^0-9") != b.delete("^0-9")   # TM125 isn't a typo of TM105
      return d == 2 && a.length == b.length && a.chars.sort == b.chars.sort ? 1 : d
    end

    def close(word)
      return nil if word.length < 4
      limit = word.length < 8 ? 1 : 2
      best = nil
      index[:keys].each do |key, list|
        next if (key.length - word.length).abs > limit || key.length < 4
        next if key[0] != word[0] && key[1] != word[1]
        d = typos(key, word)
        next if d > limit || (d > 1 && list[0].id.is_a?(Array) && list[0].kind == :services)   # Viridian isn't Virizion
        best = [d, list] if !best || d < best[0]
        break if d <= 1
      end
      return best && best[1]
    end

    # Rows for a search: [[Entry, ...], ...], best first. A row of two or more
    # names is what happens between them.
    def search(text, max = 40)
      return [] if plain(text).empty?
      picks, left = names_in(text)
      out = []
      # a help page has nothing to add up with a name: "evolve haunter" is Haunter
      real = picks.reject { |e| e.kind == :services }
      joint = real.empty? ? picks.first(1) : real
      typed = squash(text)
      starts = []
      inside = []
      KINDS.each do |k|
        entries(k).each do |e|
          s = squash(e.name)
          if s.start_with?(typed) then starts << [e]
          elsif typed.length > 2 && s.include?(typed) then inside << [e]
          end
        end
      end
      service_words = typed.length > 2 ? entries(:services).select { |e| service(e.id)[:words].any? { |w| squash(w).start_with?(typed) } } : []
      starts = starts.sort_by.with_index { |r, i| [r[0].name.length, i] } if typed.length > 2
      out.concat(starts) if !index[:keys][typed] && picks.length == 1 && typed.length > 3   # "goom" is Goomy, not a typo of Gloom
      out << joint if !picks.empty? && left.empty?
      out.concat(index[:keys][typed].map { |e| [e] }) if index[:keys][typed]
      out.concat(service_words.map { |e| [e] }).concat(starts).concat(inside)
      out << joint if joint.length > 1
      out.concat(picks.map { |e| [e] })
      out.concat(by_words(text).map { |e| [e] })
      # the last word is still being typed: "moon spirit cle"
      if picks.length.between?(1, MAX_PICKS - 1) && left.length == 1 && left[0].length > 2
        KINDS.each { |k| entries(k).each { |e| out << (real + [e]) if squash(e.name).start_with?(left[0]) } }
      end
      # what a setting's description says, when nothing has that name
      out.concat(settings_about(text).map { |e| [e] }) if out.length < 8
      return out.uniq.first(max)
    end

    # Names with a word for every typed word: the same, its start ("spir"), or a
    # start with a typo. The fewer typos, the higher
    def by_words(text)
      typed = plain(text).split(" ") - FILLER
      return [] if typed.empty? || typed.all? { |w| w.length < 3 }
      out = []
      KINDS.each do |k|
        entries(k).each do |e|
          names = (@words ||= {})[e.name] ||= plain(e.name).split(" ")
          next if names.length < typed.length
          cost = typed.sum { |w| names.map { |n| word_cost(w, n) }.min }
          out << [cost, names.length, e] if cost < 3
        end
      end
      return out.sort_by.with_index { |(c, n, _e), i| [c, n, i] }.map { |x| x[2] }
    end

    def word_cost(typed, word)
      return 0 if word.start_with?(typed)
      return 9 if typed.length < 3
      return 9 if (typed[0] != word[0] && typed[1] != word[1])
      return 9 if typed.length < 4 || index[:words][typed]
      limit = typed.length < 8 ? 1 : 2
      best = [word, word[0, typed.length], word[0, typed.length + 1]].uniq.map { |w| (w.length - typed.length).abs > limit ? 9 : typos(typed, w) }.min
      return best <= limit ? best : 9
    end

    def settings_about(text)
      words = plain(text).split(" ") - FILLER - KIND_WORDS.keys
      return [] if words.empty?
      return entries(:settings).select do |e|
        hay = " " + plain("#{e.name} #{setting_text(e.id[1])}") + " "
        words.all? { |w| hay.include?(" " + w + (w.length < 4 ? " " : "")) }
      end
    end

    def setting_text(name)
      d = KIF::SettingsScreen::DESCRIPTIONS[name]
      return d.is_a?(Array) ? d.join(" ") : d.to_s
    end

    def title(picks)
      return picks.map(&:name).join(" + ")
    end
  end
end
