#===============================================================================
# Training Blissey – its menu: what it is and does, the field, and luck. Kept
# until the game closes; nothing goes into the save.
#===============================================================================
module KIF
  module TrainingBlissey
    PLAIN = { :types => [], :abilities => [], :item => nil, :move => nil, :level => 50, :attack => 100, :defense => 100, :spatk => 100,
              :spdef => 100, :speed => 100, :hp => 100, :gender => 2, :status => :NONE, :weather => :None, :terrain => :None,
              :crits => :sure, :roll => :highest, :double => false }.freeze
    STAT_NAMES = { :attack => "Attack", :defense => "Defense", :spatk => "Sp. Atk", :spdef => "Sp. Def", :speed => "Speed" }.freeze
    CRITS = { :sure => "Only sure ones", :every => "Every hit", :chance => "By chance" }.freeze
    ROLLS = { :highest => "Highest", :lowest => "Lowest", :random => "Random" }.freeze
    GENDERS = { 2 => "None", 0 => "Male", 1 => "Female" }.freeze
    MAX_ABILITIES = 4   # Elite Redux: an ability and three innates

    class << self
      def setup; return @setup ||= PLAIN.dup; end

      # picked: what was set since the menu opened in a battle
      def put(key, value)
        setup[key] = value
        (@picked ||= []) << key
      end

      # Before the battle: true to start
      def menu
        return choose(_INTL("Attack Blissey to see each move's damage. Set it up any way you like."), _INTL("Start"), nil) do
          several = $Trainer.party.compact.count { |p| !p.egg? } > 1
          several ? [[_INTL("Battle: {1}", setup[:double] ? _INTL("Double") : _INTL("Single")), proc { put(:double, !setup[:double]) }]] : []
        end
      end

      # Run, during the battle: nil to go on, :stop or :again
      def pause(battle)
        list = [_INTL("Go on"), _INTL("Change Blissey"), _INTL("Start over"), _INTL("Stop training")]
        case pbMessage(_INTL("What now?"), list, 1)
        when 1
          @picked = []
          choose(_INTL("The changes count right away."), _INTL("Done"), true) { [] }
          change(battle, @picked.uniq)
          return nil
        when 2 then return :again
        when 3 then return :stop
        end
        return nil
      end

      def change(battle, keys)
        return if keys.empty?
        battle.kif_dummies.each { |b| b.kif_set(keys) }
        if keys.include?(:weather)
          battle.field.defaultWeather = setup[:weather]
          setup[:weather] == :None ? battle.defaultWeather = :None : battle.pbStartWeather(nil, setup[:weather])
        end
        if keys.include?(:terrain)
          battle.field.defaultTerrain = setup[:terrain]
          setup[:terrain] == :None ? battle.defaultTerrain = :None : battle.pbStartTerrain(nil, setup[:terrain], false)
        end
        battle.scene.pbRefresh
      end

      # The menu until its first row (true) or Back (cancel). The block: rows
      # only this one has.
      def choose(text, go, cancel)
        at = 0
        loop do
          list = [[go, nil]] + rows + yield + [[_INTL("Plain again"), proc { PLAIN.each { |k, v| put(k, v) } }]]
          at = pbMessage(text, list.map { |r| r[0] }, -1, nil, at)
          return cancel if at < 0
          return true if at == 0
          list[at][1].call
        end
      end

      def rows
        c = setup
        none = _INTL("None")
        types = c[:types].map { |t| GameData::Type.get(t).name }.join(" / ")
        abilities = c[:abilities].map { |a| GameData::Ability.get(a).name }.join(", ")
        abilities = _INTL("{1} set", c[:abilities].length) if c[:abilities].length > 1
        return [
          [_INTL("Types: {1}", types.empty? ? none : types), proc { several(:types, :types, 2) }],
          [_INTL("Ability: {1}", abilities.empty? ? none : abilities), proc { several(:abilities, :abilities, KIF::Glossary.many_abilities? ? MAX_ABILITIES : 1) }],
          [_INTL("Item: {1}", c[:item] ? GameData::Item.get(c[:item]).name : none), proc { one(:item, :items) }],
          [_INTL("Its move: {1}", c[:move] ? GameData::Move.get(c[:move]).name : none), proc { one(:move, :moves) }],
          [_INTL("Stats and HP"), proc { stats_menu }],
          [_INTL("Status: {1}", c[:status] == :NONE ? none : GameData::Status.get(c[:status]).name), proc { from_list(:status, _INTL("Which status?"), named(GameData::Status, none)) }],
          [_INTL("Field and luck"), proc { field_menu }]
        ]
      end

      # {id => name} of a kind of game data, mods' included
      def named(data, none)
        ids = data::DATA.values.uniq
        return ids.map { |d| [d.id, [:NONE, :None].include?(d.id) ? none : d.name] }.to_h
      end

      def from_list(key, text, list)
        i = pbMessage(text, list.values, -1, nil, list.keys.index(setup[key]) || 0)
        put(key, list.keys[i]) if i >= 0
      end

      # One name; with one set, None is offered too
      def one(key, kind)
        if setup[key]
          case pbMessage(_INTL("Another one, or none?"), [_INTL("Another"), _INTL("None")], -1)
          when 1 then return put(key, nil)
          when -1 then return
          end
        end
        id = KIF::Glossary.pick(kind)
        put(key, id) if id
      end

      # Up to max names: the first is picked at once, later there is a list to add and remove
      def several(key, kind, max)
        loop do
          list = setup[key]
          if list.empty?
            id = KIF::Glossary.pick(kind)
            put(key, [id]) if id
            return
          end
          data = kind == :types ? GameData::Type : GameData::Ability
          cmds = [_INTL("Done")] + list.map { |x| _INTL("Remove {1}", data.get(x).name) }
          cmds << _INTL("Add another") if list.length < max
          i = pbMessage(_INTL("It can have up to {1}.", max), cmds, 1)
          return if i <= 0
          if i <= list.length
            put(key, list.each_with_index.reject { |_x, n| n == i - 1 }.map(&:first))
            return if setup[key].empty?
          elsif (id = KIF::Glossary.pick(kind))
            put(key, list + [id]) unless kind == :types && list.include?(id)
          end
        end
      end

      def number(key, text, max)
        params = ChooseNumberParams.new
        params.setRange(1, max)
        params.setDefaultValue(setup[key])
        params.setCancelValue(0)
        n = pbMessageChooseNumber(text, params)
        put(key, n) if n > 0
      end

      def stats_menu
        at = 0
        loop do
          keys = [nil, :hp, :level] + STAT_NAMES.keys + [:gender]
          cmds = [_INTL("Done"), _INTL("HP: {1}%", setup[:hp]), _INTL("Level: {1}", setup[:level])] +
                 STAT_NAMES.map { |k, n| "#{_INTL(n)}: #{setup[k]}" } + [_INTL("Gender: {1}", _INTL(GENDERS[setup[:gender]]))]
          at = pbMessage(_INTL("It has {1} HP, back at this share every turn.", HP), cmds, -1, nil, at)
          return if at <= 0
          case keys[at]
          when :hp then number(:hp, _INTL("How much of its HP, in %?"), 100)
          when :level then number(:level, _INTL("Which level?"), GameData::GrowthRate.max_level)
          when :gender then put(:gender, (setup[:gender] + 1) % 3)
          else number(keys[at], _INTL("How high?"), 999)
          end
        end
      end

      def field_menu
        at = 0
        loop do
          none = _INTL("None")
          weather, terrain = named(GameData::BattleWeather, none), named(GameData::BattleTerrain, none)
          crits, rolls = [CRITS, ROLLS].map { |l| l.map { |k, v| [k, _INTL(v)] }.to_h }
          at = pbMessage(_INTL("Weather and terrain stay until something changes them."), [_INTL("Done"),
            _INTL("Weather: {1}", weather[setup[:weather]]), _INTL("Terrain: {1}", terrain[setup[:terrain]]),
            _INTL("Crits: {1}", crits[setup[:crits]]), _INTL("Damage roll: {1}", rolls[setup[:roll]])], -1, nil, at)
          case at
          when 1 then from_list(:weather, _INTL("Which weather?"), weather)
          when 2 then from_list(:terrain, _INTL("Which terrain?"), terrain)
          when 3 then from_list(:crits, _INTL("Which hits are crits?"), crits)
          when 4 then from_list(:roll, _INTL("Each hit does 85 to 100% of its damage."), rolls)
          else return
          end
        end
      end
    end
  end
end
