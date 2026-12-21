#===============================================================================
# Glossary – battle answers, worked out with the game's own battle code: the
# same hits with and without an ability or item, in a battle nobody sees.
#   * It uses its own Pokémon, its own dice (the battle's pbRandom) and a scene
#     that draws nothing; the party, the Bag and the save aren't touched.
#   * Each hit is a plain 80-power move without a type match on the other side.
#   * Not covered: doubles, stat changes, and what happens on entry, after a
#     hit or at the end of a turn. Pages leave those out.
#===============================================================================
module KIF
  module Glossary
    module Battle
      TYPES = [:NORMAL, :FIRE, :WATER, :GRASS, :ELECTRIC, :ICE, :FIGHTING, :POISON, :GROUND, :FLYING, :PSYCHIC,
               :BUG, :ROCK, :GHOST, :DRAGON, :DARK, :STEEL, :FAIRY].freeze
      # kind => [category, flags]; "a" is contact, "e" copied by Mirror Move, "f" by King's Rock
      HITS = { :contact => [0, "abef"], :physical => [0, "bef"], :special => [1, "bef"] }.freeze
      STATUSES = { :SLEEP => "sleep", :POISON => "poison", :BURN => "burn", :PARALYSIS => "paralysis", :FROZEN => "freezing" }.freeze
      # what is changed for the holder or the hit, and how a page says it
      CONDITIONS = {
        :none => [nil, {}],
        :half => ["at half HP", { :hp => 0.5 }],
        :low => ["at a quarter of its HP", { :hp => 0.25 }],
        :sun => ["in sun", { :weather => :Sun }], :rain => ["in rain", { :weather => :Rain }],
        :sand => ["in a sandstorm", { :weather => :Sandstorm }], :hail => ["in hail", { :weather => :Hail }],
        :electric => ["in Electric Terrain", { :terrain => :Electric }], :grassy => ["in Grassy Terrain", { :terrain => :Grassy }],
        :misty => ["in Misty Terrain", { :terrain => :Misty }], :psychic => ["in Psychic Terrain", { :terrain => :Psychic }],
        :burn => ["while burned", { :status => :BURN }], :poison => ["while poisoned", { :status => :POISON }],
        :paralysis => ["while paralyzed", { :status => :PARALYSIS }],
        :super => ["on super effective hits", { :mod => 2, :plain => true }], :resist => ["on not very effective hits", { :mod => 0.5, :plain => true }],
        :crit => ["on critical hits", { :crit => true, :plain => true }],
        :weak => ["with a 40-power move", { :power => 40, :plain => true }],
        :punch => ["with punching moves", { :flags => "j", :plain => true }], :bite => ["with biting moves", { :flags => "i", :plain => true }],
        :sound => ["with sound moves", { :flags => "k", :plain => true }], :pulse => ["with pulse moves", { :flags => "m", :plain => true }],
        :bomb => ["with bomb moves", { :flags => "n", :plain => true }]
      }.freeze

      class Scene < ::PokeBattle_DebugSceneNoLogging
        def method_missing(*); nil; end
        def respond_to_missing?(*); true; end
      end

      # One battle; holder: species and/or types, ability and item
      class Bench
        attr_reader :battle, :holder, :foe

        def initialize(species, types, ability, item)
          type = GameData::TrainerType.exists?(:YOUNGSTER) ? :YOUNGSTER : GameData::TrainerType.keys.first
          mon = Pokemon.new(species || :PORYGON, 50)
          other = Pokemon.new(:PORYGON, 50)
          @battle = PokeBattle_Battle.new(Scene.new, [mon], [other], [NPCTrainer.new("A", type)], [NPCTrainer.new("B", type)])
          @battle.internalBattle = false   # no badge boosts
          @battle.define_singleton_method(:pbRandom) { |x| x - 1 }
          @battle.pbCreateBattler(0, mon, 0)
          @battle.pbCreateBattler(1, other, 0)
          @holder, @foe = @battle.battlers[0], @battle.battlers[1]
          @battle.instance_variable_set(:@turnCount, 2)
          [@holder, @foe].each { |b| b.turnCount = 2 }
          neutral(@foe)
          neutral(@holder) unless species
          if types && !types.empty?
            @holder.instance_variable_set(:@type1, types[0])
            @holder.instance_variable_set(:@type2, types[1] || types[0])
          end
          @ability, @item = Array(ability), item
          @maxhp = @holder.totalhp
          @battle.choices[0] = [:UseMove, 0, nil, 1, 0]
          @battle.choices[1] = [:UseMove, 0, nil, 0, 0]
        end

        # no types, no ability (nor any a mod adds), no item
        def neutral(b)
          { :@ability_id => nil, :@innate_ids => [], :@item_id => nil, :@type1 => :QMARKS, :@type2 => :QMARKS,
            :@attack => 200, :@spatk => 200, :@defense => 200, :@spdef => 200, :@speed => 10_000,
            :@totalhp => 1000, :@hp => 1000 }.each { |k, v| b.instance_variable_set(k, v) }
        end

        # More than one ability only where a mod allows it (KIF-ER's innates);
        # the Pokémon's own innates stay out of the comparison
        def wear(abilities, item)
          @holder.instance_variable_set(:@ability_id, abilities[0])
          @holder.instance_variable_set(:@innate_ids, abilities.drop(1))
          @holder.instance_variable_set(:@item_id, item)
        end

        def set(cond)
          @cond = cond
          @battle.field.weather = cond[:weather] || :None
          @battle.field.weatherDuration = 5
          @battle.field.terrain = cond[:terrain] || :None
          @battle.field.terrainDuration = 5
          @holder.instance_variable_set(:@hp, [(@maxhp * (cond[:hp] || 1)).floor, 1].max)
          @holder.instance_variable_set(:@status, cond[:status] || :NONE)
        end

        def plain_move(kind)
          category, flags = HITS[kind]
          move = PokeBattle_Move.from_pokemon_move(@battle, Pokemon::Move.new(:TACKLE))
          { :@category => category, :@flags => flags, :@baseDamage => 80, :@id => :GLOSSARY }.each { |k, v| move.instance_variable_set(k, v) }
          return move
        end

        # [power, attack, defense, type]; 0 power = the hit does nothing
        def hit(move, user, target, type = nil)
          crit = @cond[:crit] ? true : false
          move.define_singleton_method(:pbIsCritical?) { |*_a| crit }
          if type
            move.instance_variable_set(:@type, type)
            move.instance_variable_set(:@baseDamage, @cond[:power] || 80)
            move.instance_variable_set(:@flags, HITS[type_kind(move)][1] + @cond[:flags].to_s)
          end
          target.damageState.reset
          target.damageState.initialHP = target.hp
          @battle.moldBreaker = user.hasMoldBreaker?
          move.calcType = move.pbCalcType(user)
          mod = move.pbCalcTypeMod(move.calcType, user, target)
          mod = Effectiveness::NORMAL_EFFECTIVE * @cond[:mod] if @cond[:mod]
          target.damageState.typeMod = mod
          target.damageState.critical = crit
          return [0.0, 1.0, 1.0, move.calcType] if Effectiveness.ineffective?(mod) || in_the_air?(move, target) || stopped?(move, user, target)
          base = move.pbBaseDamage(move.baseDamage, user, target)
          m = { :base_damage_multiplier => 1.0, :attack_multiplier => 1.0, :defense_multiplier => 1.0, :final_damage_multiplier => 1.0 }
          atk = move.pbGetAttackStats(user, target)[0]
          dfn = move.pbGetDefenseStats(user, target)[0]
          move.pbCalcDamageMultipliers(user, target, 1, move.calcType, base, m)
          return [base * m[:base_damage_multiplier] * m[:final_damage_multiplier], atk * m[:attack_multiplier], dfn * m[:defense_multiplier], move.calcType]
        ensure
          @battle.moldBreaker = false
        end

        # as pbSuccessCheckAgainstTarget has it (009_Battler_UseMove_SuccessChecks.rb)
        def in_the_air?(move, target)
          return move.damagingMove? && move.calcType == :GROUND && target.airborne? && !move.hitsFlyingTargets?
        end

        # An ability that stops a hit can also gain from it (Flash Fire): undone
        def stopped?(move, user, target)
          return false unless move.pbImmunityByAbility(user, target)
          hp = target.hp
          item, status = target.item_id, target.status
          target.pbInitEffects(false)
          target.turnCount = 2
          { :@hp => target.equal?(@holder) ? [(@maxhp * (@cond[:hp] || 1)).floor, 1].max : hp, :@item_id => item, :@status => status }.each { |k, v| target.instance_variable_set(k, v) }
          return true
        end

        def type_kind(move)
          return :special if move.category == 1
          return move.flags.include?("a") ? :contact : :physical
        end

        # {[:deal or :take, type, kind] => hit}
        def hits(plain)
          @moves ||= HITS.keys.map { |k| [k, plain_move(k)] }
          out = {}
          types = plain ? [:QMARKS] : [:QMARKS] + TYPES
          { :deal => [@holder, @foe], :take => [@foe, @holder] }.each do |side, (user, target)|
            types.each do |t|
              @moves.each { |kind, move| out[[side, t, kind]] = hit(move, user, target, t) }
            end
          end
          return out
        end

        def both(cond)
          set(cond)
          wear([], nil)
          without = yield
          wear(@ability, @item)
          return [without, yield]
        end

        # {[move type, foe's type] => effectiveness} of the holder's hits, for
        # what lets a type hit one it normally can't
        def chart
          move = plain_move(:contact)
          out = {}
          TYPES.each do |foe|
            next unless GameData::Type.exists?(foe)
            @foe.instance_variable_set(:@type1, foe)
            @foe.instance_variable_set(:@type2, foe)
            TYPES.each do |t|
              next unless GameData::Type.exists?(t)
              move.instance_variable_set(:@type, t)
              out[[t, foe]] = move.pbCalcTypeMod(t, @holder, @foe) / Effectiveness::NORMAL_EFFECTIVE.to_f
            end
          end
          return out
        ensure
          [:@type1, :@type2].each { |v| @foe.instance_variable_set(v, :QMARKS) }
        end

        def statuses
          return STATUSES.keys.select { |s| @holder.pbCanInflictStatus?(s, @foe, false) }
        end
      end

      module_function

      # Facts: [[condition text, head, value, text, good?]]; a condition is only
      # listed for what differs from the plain hit
      def facts(species, types, ability, item)
        bench = Bench.new(species, types, ability, item)
        out = []
        plain = nil
        half = nil
        CONDITIONS.each do |id, (words, cond)|
          a, b = bench.both(cond) { [bench.hits(cond[:plain]), bench.holder.pbSpeed] }
          now = ratios(a[0], b[0])
          now[[:speed]] = ["Speed", (b[1].to_f / a[1]).round(2)]
          plain ||= now
          list = id == :none ? now.reject { |k, v| same?(v) } : now.reject { |k, v| v == plain[k] || (k == [:speed] && (v[1] - plain[k][1]).abs < 0.04) }
          half = list if id == :half
          list = list.reject { |k, v| half[k] == v } if id == :low && half
          out.concat(say(list, now, words ? _INTL(words) : nil))
        end
        old, new = bench.both({}) { bench.chart }
        new.reject { |k, v| old[k] == v }.group_by { |k, v| [k[1], old[k], v] }.each do |(foe, was, is), list|
          names = list.map { |(t, _f), _v| GameData::Type.get(t).name }.join(", ")
          out << [nil, _INTL("Against {1}", GameData::Type.get(foe).name), times(is), _INTL("{1} hits. Normally {2}.", names, times(was).downcase), is >= was]
        end
        no, yes = bench.both({}) { bench.statuses }
        out << [nil, _INTL("Status"), nil, _INTL("Stops {1}.", (no - yes).map { |s| _INTL(STATUSES[s]) }.join(", ")), true] unless (no - yes).empty?
        return out
      end

      def same?(v)
        return v[1] == 1.0 && v[2].nil?
      end

      # each hit as [what changed, times, new type]
      def ratios(without, with)
        out = {}
        with.each do |key, w|
          o = without[key]
          side = key[0]
          changed = w[3] != o[3] ? w[3] : nil
          if o[0] == 0 || w[0] == 0
            out[key] = [side == :deal ? "Damage" : "Damage taken", w[0] == o[0] ? 1.0 : (w[0] == 0 ? 0.0 : 99.0), changed]
            next
          end
          power, atk, dfn = w[0] / o[0], w[1] / o[1].to_f, w[2] / o[2].to_f
          total = power * atk / dfn
          out[key] = if side == :take && dfn != 1 && power == 1 && atk == 1 then ["Defense", dfn.round(2), changed]
                     elsif side == :deal && atk != 1 && power == 1 && dfn == 1 then ["Attack", atk.round(2), changed]
                     else [side == :deal ? "Damage" : "Damage taken", total.round(2), changed]
                     end
        end
        return out
      end

      # {hit => [label, times, type]} in as few lines as it takes
      def say(list, all, words)
        out = []
        speed = list.delete([:speed])
        out << [words, _INTL("Speed"), times(speed[1]), nil, speed[1] >= 1] if speed
        list.group_by { |k, v| [k[0], v] }.each do |(side, v), pairs|
          keys = pairs.map(&:first)
          good = side == :deal || v[0] == "Defense" ? v[1] >= 1 : v[1] <= 1
          what = which(keys, all.keys.select { |k| k[0] == side })
          text = what[0].upcase + what[1..-1]
          label = v[0]
          label = { "Attack" => "Sp. Atk", "Defense" => "Sp. Def" }[label] || label if keys.all? { |k| k[2] == :special }
          text += " " + _INTL("They become {1}.", GameData::Type.get(v[2]).name) if v[2]
          value = v[1] == 99.0 ? _INTL("Hits") : times(v[1])
          out << [words, _INTL(label), value, text, good]
        end
        return out
      end

      def which(keys, all)
        return _INTL("Every hit.") if keys.length == all.length
        kinds = HITS.keys.select { |k| keys.any? { |x| x[2] == k } }
        types = (all.map { |x| x[1] }.uniq).select { |t| keys.any? { |x| x[1] == t } }
        full = keys.length == kinds.length * types.length
        types_all = types.length == all.map { |x| x[1] }.uniq.length
        kind = case kinds
               when [:contact, :physical, :special] then ""
               when [:contact, :physical] then _INTL("physical")
               when [:special] then _INTL("special")
               when [:contact] then _INTL("contact")
               when [:physical, :special] then _INTL("non-contact")
               else kinds.map { |k| _INTL(k.to_s) }.join("/")
               end
        kind = "" unless full
        return _INTL("Hits of its own type.") if types == [:QMARKS] && keys.all? { |k| k[0] == :deal }   # no type hitting with no type
        names = types.reject { |t| t == :QMARKS }.map { |t| GameData::Type.get(t).name }
        if types_all
          text = kind
        elsif names.length > 9
          left = all.map { |x| x[1] }.uniq - types - [:QMARKS]
          text = _INTL("{1} (not {2})", kind.empty? ? _INTL("most") : kind, left.map { |t| GameData::Type.get(t).name }.join(", "))
        else
          text = [names.join(", "), kind].reject(&:empty?).join(" ")
        end
        return (text.empty? ? _INTL("some") : text) + " " + _INTL("hits.")
      end

      def times(n)
        return _INTL("None") if n == 0
        return "x" + format("%.2f", n).sub(/\.?0+\z/, "")
      end

      # The same for one real move, used by the holder and against it
      def move_facts(species, types, ability, item, id)
        bench = Bench.new(species, types, ability, item)
        move = PokeBattle_Move.from_pokemon_move(bench.battle, Pokemon::Move.new(id))
        out = []
        base = {}
        CONDITIONS.each do |cid, (words, cond)|
          next if cond[:power] || cond[:flags]
          if move.respond_to?(:pbHealAmount)
            a, b = bench.both(cond) do
              bench.holder.instance_variable_set(:@hp, 1)
              move.pbOnStartUse(bench.holder, [bench.holder])
              move.pbHealAmount(bench.holder) * 100.0 / bench.holder.totalhp
            end
            v = [a.round, b.round]
            out << [words && _INTL(words), _INTL("Heals"), "#{v[1]}%", v[0] == v[1] ? nil : _INTL("{1}% without it.", v[0]), v[1] >= v[0]] if v != base[:heal] && v[0] != v[1] && !cond[:mod] && !cond[:crit]
            base[:heal] ||= v
          end
          next if move.statusMove?
          { :deal => [bench.holder, bench.foe], :take => [bench.foe, bench.holder] }.each do |side, (user, target)|
            # some moves need a real turn to have a power (Beat Up, Present)
            a, b = begin
              bench.both(cond) { { [side, nil, :move] => bench.hit(move, user, target) } }
            rescue StandardError
              next
            end
            v = ratios(a, b).values[0]
            base[side] ||= v
            next if cid == :none ? same?(v) : v == base[side]
            text = side == :deal ? _INTL("When it uses {1}.", move.name) : _INTL("When hit by {1}.", move.name)
            text += " " + _INTL("It becomes {1}.", GameData::Type.get(v[2]).name) if v[2]
            out << [words && _INTL(words), _INTL(v[0]), v[1] == 99.0 ? _INTL("Hits") : times(v[1]), text, side == :deal || v[0] == "Defense" ? v[1] >= 1 : v[1] <= 1]
          end
        end
        return out
      end

      # How a type (or a move) does against types: the game's own check
      # a move by id brings its own rules (Freeze-Dry, Flying Press)
      def matchup(type, species, types, id = nil)
        bench = Bench.new(species, types, nil, nil)
        bench.set({})
        if species
          bench.wear([], nil)
        end
        move = id ? PokeBattle_Move.from_pokemon_move(bench.battle, Pokemon::Move.new(id)) : bench.plain_move(:special)
        move.instance_variable_set(:@type, type)
        return move.pbCalcTypeMod(type, bench.foe, bench.holder) / Effectiveness::NORMAL_EFFECTIVE.to_f
      end
    end
  end
end
