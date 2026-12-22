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
        :low => ["at a third of its HP or less", { :hp => 1.0 / 3 }],
        :sun => ["in sun", { :weather => :Sun }], :rain => ["in rain", { :weather => :Rain }],
        :sand => ["in a sandstorm", { :weather => :Sandstorm }], :hail => ["in hail", { :weather => :Hail }],
        :electric => ["in Electric Terrain", { :terrain => :Electric }], :grassy => ["in Grassy Terrain", { :terrain => :Grassy }],
        :misty => ["in Misty Terrain", { :terrain => :Misty }], :psychic => ["in Psychic Terrain", { :terrain => :Psychic }],
        :poison => ["while poisoned", { :status => :POISON }], :burn => ["while burned", { :status => :BURN }],
        :paralysis => ["while paralyzed", { :status => :PARALYSIS }],
        :super => ["on super effective hits", { :mod => 2, :plain => true }], :resist => ["on not very effective hits", { :mod => 0.5, :plain => true }],
        :crit => ["on critical hits", { :crit => true, :plain => true }],
        :weak => ["with moves of 60 power or less", { :power => 60, :plain => true }],
        :punch => ["with punching moves", { :flags => "j", :plain => true }], :bite => ["with biting moves", { :flags => "i", :plain => true }],
        :sound => ["with sound moves", { :flags => "k", :plain => true }], :pulse => ["with pulse moves", { :flags => "m", :plain => true }],
        :bomb => ["with bomb moves", { :flags => "n", :plain => true }]
      }.freeze
      # what is changed for the foe: id => [text, the word in it, change]; what
      # differs in the same way shares a line. :gender is the holder's (0) or the other (1)
      FOES = TYPES.map { |t| [:"foe_#{t}", ["against {1} types", t, { :type => t }]] }.to_h.merge(
        { :SLEEP => "asleep", :POISON => "poisoned", :BURN => "burned", :PARALYSIS => "paralyzed", :FROZEN => "frozen" }.map { |s, w| [:"foe_#{s}_status", ["against a foe that is {1}", w, { :status => s }]] }.to_h,
        :foe_half => ["against a foe that is {1}", "at half HP", { :hp => 0.5 }], :foe_out => ["against a foe that is {1}", "switching out", { :out => true }],
        :foe_same => ["against a foe of the {1} gender", "same", { :gender => 0 }], :foe_other => ["against a foe of the {1} gender", "opposite", { :gender => 1 }]
      ).freeze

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
          self.types = types if types && !types.empty?
          @ability, @item = Array(ability), item
          @maxhp = @holder.totalhp
          bench = self
          @holder.define_singleton_method(:gender) { 0 } unless species
          @foe.define_singleton_method(:gender) { bench.foe_gender }
          @battle.choices[0] = [:UseMove, 0, nil, 1, 0]
          @battle.choices[1] = [:UseMove, 0, nil, 0, 0]
        end

        def types=(types)
          @holder.instance_variable_set(:@type1, types[0])
          @holder.instance_variable_set(:@type2, types[1] || types[0])
        end

        # no types, no ability (nor any a mod adds), no item
        def neutral(b)
          { :@ability_id => nil, :@innate_ids => [], :@item_id => nil, :@type1 => :QMARKS, :@type2 => :QMARKS,
            :@attack => 200, :@spatk => 200, :@defense => 200, :@spdef => 200, :@speed => 200,
            :@totalhp => 1000, :@hp => 1000 }.each { |k, v| b.instance_variable_set(k, v) }
        end

        # More than one ability only where a mod allows it (KIF-ER's innates);
        # the Pokémon's own innates stay out of the comparison
        def wear(abilities, item, who = @holder)
          who.instance_variable_set(:@ability_id, abilities[0])
          who.instance_variable_set(:@innate_ids, abilities.drop(1))
          who.instance_variable_set(:@item_id, item)
        end

        def set(cond)
          @cond = cond
          @battle.field.weather = cond[:weather] || :None
          @battle.field.weatherDuration = 5
          @battle.field.terrain = cond[:terrain] || :None
          @battle.field.terrainDuration = 5
          @holder.instance_variable_set(:@hp, [(@maxhp * (cond[:hp] || 1)).floor, 1].max)
          @holder.instance_variable_set(:@status, cond[:status] || :NONE)
          foe = cond[:foe] || {}
          { :@type1 => foe[:type] || :QMARKS, :@type2 => foe[:type] || :QMARKS, :@status => foe[:status] || :NONE,
            :@hp => (@foe.totalhp * (foe[:hp] || 1)).floor }.each { |k, v| @foe.instance_variable_set(k, v) }
          @battle.choices[1][0] = foe[:out] ? :SwitchOut : :UseMove
        end

        # none, unless a condition is about it
        def foe_gender
          own = @holder.gender
          return 2 if own == 2 || !@cond || !@cond[:foe] || !@cond[:foe][:gender]
          return @cond[:foe][:gender] == 0 ? own : 1 - own
        end

        # a mod can give a move two types at once
        def types_of(move)
          return (move.respond_to?(:kifer_types) && move.kifer_types) || move.calcType
        end

        def plain_move(kind)
          category, flags = HITS[kind]
          move = PokeBattle_Move.from_pokemon_move(@battle, Pokemon::Move.new(:TACKLE))
          { :@category => category, :@flags => flags, :@baseDamage => 80, :@id => :GLOSSARY }.each { |k, v| move.instance_variable_set(k, v) }
          return move
        end

        # [power, attack, defense, type, a Gem or Berry is used up]; 0 power =
        # the hit does nothing
        def hit(move, user, target)
          user.effects[PBEffects::GemConsumed] = nil
          target.damageState.reset
          target.damageState.initialHP = target.hp
          @battle.moldBreaker = user.hasMoldBreaker?
          move.calcType = move.pbCalcType(user)
          mod = move.pbCalcTypeMod(move.calcType, user, target)
          mod = Effectiveness::NORMAL_EFFECTIVE * @cond[:mod] if @cond[:mod]
          # super effective hits have a line of their own
          mod = Effectiveness::NORMAL_EFFECTIVE if @cond[:foe] && user.equal?(@holder) && !Effectiveness.ineffective?(mod)
          target.damageState.typeMod = mod
          target.damageState.critical = @cond[:crit] ? true : false
          return [0.0, 1.0, 1.0, types_of(move)] if Effectiveness.ineffective?(mod) || in_the_air?(move, target) || stopped?(move, user, target)
          return [1.0, 1.0, 1.0, types_of(move)] if move.is_a?(PokeBattle_FixedDamageMove)   # nothing changes a set amount
          base = move.pbBaseDamage(move.baseDamage, user, target)
          m = { :base_damage_multiplier => 1.0, :attack_multiplier => 1.0, :defense_multiplier => 1.0, :final_damage_multiplier => 1.0 }
          atk = move.pbGetAttackStats(user, target)[0]
          dfn = move.pbGetDefenseStats(user, target)[0]
          move.pbCalcDamageMultipliers(user, target, 1, move.calcType, base, m)
          return [base * m[:base_damage_multiplier] * m[:final_damage_multiplier], atk * m[:attack_multiplier], dfn * m[:defense_multiplier], types_of(move),
                  user.effects[PBEffects::GemConsumed] || target.damageState.berryWeakened ? true : nil]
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

        # {[:deal or :take, type, kind] => hit}
        def hits(plain)
          @moves ||= HITS.keys.map { |k| [k, plain_move(k)] }
          out = {}
          types = plain ? [:QMARKS] : [:QMARKS] + TYPES
          { :deal => [@holder, @foe], :take => [@foe, @holder] }.each do |side, (user, target)|
            types.each do |t|
              @moves.each do |kind, move|
                { :@type => t, :@baseDamage => @cond[:power] || 80, :@flags => HITS[kind][1] + @cond[:flags].to_s }.each { |k, v| move.instance_variable_set(k, v) }
                out[[side, t, kind]] = hit(move, user, target)
              end
            end
          end
          return out
        end

        # [without, with]; a key keeps the first for the next page
        def both(cond, key = nil)
          set(cond)
          wear([], nil)
          kept = key && Battle.kept
          without = kept ? kept[key] ||= yield : yield
          wear(@ability, @item)
          return [without, yield]
        end

        # from a high number, so that rounding doesn't show (x0.51)
        def speed
          own = @holder.instance_variable_get(:@speed)
          @holder.instance_variable_set(:@speed, 10_000)
          return @holder.pbSpeed
        ensure
          @holder.instance_variable_set(:@speed, own)
        end

        def weather_off?
          return @cond[:weather] && @battle.pbWeather == :None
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

        # {["k" for sound moves or "", new type or types] => [move types, how it does on the
        # holder]} for the foe's moves with these abilities; sound moves only where they differ
        def retyped(abilities)
          set({})
          wear([], nil)
          wear(abilities, nil, @foe)
          out = {}
          ["", "k"].each do |flags|
            TYPES.each do |t|
              next unless GameData::Type.exists?(t)
              move = plain_move(:contact)
              { :@type => t, :@flags => flags }.each { |k, v| move.instance_variable_set(k, v) }
              move.calcType = move.pbCalcType(@foe)
              new = types_of(move)
              next if new == t || (flags == "k" && out[["", new]] && out[["", new]][0].include?(t))
              (out[[flags, new]] ||= [[], move.pbCalcTypeMod(move.calcType, @foe, @holder) / Effectiveness::NORMAL_EFFECTIVE.to_f])[0] << t
            end
          end
          return out
        end

        # Whether the foe's status move does nothing to the holder, by the game's own check
        def blocked?(id)
          set({})
          wear([], nil)
          move = PokeBattle_Move.from_pokemon_move(@battle, Pokemon::Move.new(id))
          move.calcType = move.pbCalcType(@foe)
          @holder.damageState.reset
          return !@foe.pbSuccessCheckAgainstTarget(move, @foe, @holder)
        end

        def statuses
          return STATUSES.keys.select { |s| @holder.pbCanInflictStatus?(s, @foe, false) }
        end
      end

      module_function

      # What every page without a Pokémon or a type compares with, kept until
      # the next forget. Nothing is kept before the first one.
      def forget
        @kept = {}
      end

      def kept
        return @kept
      end

      # Facts: [[condition text, head, value, text, good?]]; a condition is only
      # listed for what differs from the plain hit
      def facts(species, types, ability, item)
        bench = Bench.new(species, types, ability, item)
        nobody = species.nil? && (types.nil? || types.empty?)
        guard = nobody && Array(ability).include?(:WONDERGUARD)
        out = []
        plain = half = a0 = b0 = sick = nil
        CONDITIONS.each do |id, (words, cond)|
          a, b = bench.both(cond, nobody ? id : nil) { [bench.hits(cond[:plain]), bench.speed] }
          if bench.weather_off?
            out << [nil, _INTL("Weather"), nil, _INTL("It has no effect while this Pokémon is in battle."), nil] if out.none? { |f| f[1] == _INTL("Weather") }
            next
          end
          now = ratios(a[0], b[0], nobody)
          now[[:speed]] = ["Speed", (b[1].to_f / a[1]).round(2)]
          a0 ||= a
          b0 ||= b
          plain ||= now
          sick = [a[0], b[0]] if id == :poison
          burn_notes(now, a[0], b[0], *sick) if id == :burn
          now[[:speed]] << nil << _INTL("Without it, paralysis makes this {1}.", times((a[1].to_f / a0[1]).round(2))) if id == :paralysis
          list = id == :none ? now.reject { |k, v| same?(v) } : now.reject { |k, v| v == plain[k] || (k == [:speed] && (v[1] - plain[k][1]).abs < 0.04) }
          # a hit that changes type only misses out on what the old type got
          list = list.reject { |k, v| v[2] && b[0][k] == b0[0][k] } unless id == :none
          # off the ground: it only misses what the terrain does for one on it
          if cond[:terrain]
            hits = list.length
            list = list.reject { |k, _v| k != [:speed] && b[0][k] == b0[0][k] }
            out << [nil, _INTL("Terrain"), nil, _INTL("It isn't on the ground, so terrain doesn't boost its moves or protect it."), nil] if list.length < hits && out.none? { |f| f[1] == _INTL("Terrain") }
          end
          half = list if id == :half
          list = list.reject { |k, v| half[k] == v } if id == :low && half
          out.concat(say(list, now, words ? _INTL(words) : nil, cond[:plain], guard))
        end
        out.concat(by_foe do |id, cond|
          a, b = bench.both(cond, nobody ? id : nil) { [bench.hits(true), bench.speed] }
          now = ratios(a[0], b[0], nobody)
          now[[:speed]] = ["Speed", (b[1].to_f / a[1]).round(2)]
          say(now.reject { |k, v| v == plain[k] || same?(v) && plain[k].nil? }, now, nil, true, guard)
        end)
        old, new = bench.both({}, nobody ? :chart : nil) { bench.chart }
        new.reject { |k, v| old[k] == v }.group_by { |k, v| [k[1], old[k], v] }.each do |(foe, was, is), list|
          names = list.map { |(t, _f), _v| GameData::Type.get(t).name }.join(", ")
          text = was == 0 ? _INTL("{1} hits. Normally they have no effect.", names) : _INTL("{1} hits. Normally {2}.", names, times(was).downcase)
          out << [nil, _INTL("Against {1}", GameData::Type.get(foe).name), times(is), text, is >= was]
        end
        no, yes = bench.both({}, nobody ? :statuses : nil) { bench.statuses }
        out << [nil, _INTL("Status"), nil, _INTL("Stops {1}.", (no - yes).map { |s| _INTL(STATUSES[s]) }.join(", ")), true] unless (no - yes).empty?
        return out
      end

      # The lines the block finds for each kind of foe, with "against ..." in front
      def by_foe
        found = {}
        FOES.each do |id, (words, word, foe)|
          next if foe[:type] && !GameData::Type.exists?(foe[:type])
          word = foe[:type] ? GameData::Type.get(foe[:type]).name : _INTL(word)
          yield(id, { :foe => foe }).each { |f| (found[[words, f.drop(1)]] ||= []) << word }
        end
        # the same for a foe of any type: only the typeless one differs
        found.reject! { |(words, _rest), list| words == FOES[:foe_FIRE][0] && list.length == Glossary.type_ids.length }
        return found.map { |(words, rest), list| [_INTL(words, listed(list, _INTL("{1} or {2}")))] + rest }
      end

      def listed(names, last)
        return names.length < 2 ? names[0] : last.sub("{1}", names[0...-1].join(", ")).sub("{2}", names[-1])
      end

      # "Poison and Dragon"
      def type_names(types)
        return listed(Array(types).map { |t| GameData::Type.get(t).name }, _INTL("{1} and {2}"))
      end

      def retyped(abilities, species = nil, types = nil)
        return Bench.new(species, types, nil, nil).retyped(abilities)
      end

      # Whether a type or Pokémon is immune to a status move; nil where the move
      # isn't for a foe or does nothing to one without types either
      def immune?(id, species, types)
        return nil if GameData::Target.get(GameData::Move.get(id).target).num_targets == 0 || Bench.new(nil, nil, nil, nil).blocked?(id)
        return Bench.new(species, types, nil, nil).blocked?(id)
      end

      def same?(v)
        return v[1] == 1.0 && v[2].nil?
      end

      # each hit as [what changed, times, new type, note], without those that do
      # nothing either way; nobody = a holder without types, whose own-type hits
      # are the typeless ones
      def ratios(without, with, nobody = false)
        out = {}
        with.each do |key, w|
          o = without[key]
          side = key[0]
          changed = w[3] != o[3] ? w[3] : nil
          if o[0] == 0 || w[0] == 0
            out[key] = [side == :deal ? "Damage" : "Damage taken", w[0] == 0 ? 0.0 : 99.0, changed] if w[0] != o[0]
            next
          end
          power, atk, dfn = w[0] / o[0], w[1] / o[1].to_f, w[2] / o[2].to_f
          power *= 1.5 if nobody && changed && side == :deal && o[3] == :QMARKS   # its same-type bonus isn't lost, there was no type
          total = power * atk / dfn
          out[key] = if side == :take && dfn != 1 && power == 1 && atk == 1 then ["Defense", dfn.round(2), changed]
                     elsif side == :deal && atk != 1 && power == 1 && dfn == 1 then ["Attack", atk.round(2), changed]
                     else [side == :deal ? "Damage" : "Damage taken", total.round(2), changed]
                     end
          next unless w[4]
          # as pbBattleGem and pbBattleTypeWeakingBerry have it (002_BattleHandlers.rb):
          # a Gem lasts for every hit of the move, a Berry for one hit
          note = side == :deal ? _INTL("Used up after one move.") : _INTL("Used up after one hit.")
          note = _INTL("Only if they aren't resisted.") + " " + note if nobody && side == :take && key[1] != :NORMAL
          out[key] << note
        end
        return out
      end

      # says so where the burn's cut is what the holder is spared: next to
      # poison (a0, b0), as Facade gains from both
      def burn_notes(now, a, b, a0, b0)
        now.each do |k, v|
          next if k[0] != :deal || v[0] != "Damage" || !a0[k] || a0[k][0] == 0 || (a[k][0] / a0[k][0]).round(2) != 0.5 || b[k][0] < b0[k][0]
          v[3] = [v[3], _INTL("Without it, a burn halves this.")].compact.join(" ")
        end
      end

      # {hit => [label, times, type, note]} in as few lines as it takes
      def say(list, all, words, plain, guard)
        out = []
        speed = list.delete([:speed])
        out << [words, _INTL("Speed"), times(speed[1]), speed[3], speed[1] >= 1] if speed
        list.group_by { |k, v| [k[0], v] }.each do |(side, v), pairs|
          types = all.keys.select { |k| k[0] == side }.map { |k| k[1] }.uniq
          # types hit by the same kinds of hit share a line
          pairs.map(&:first).group_by { |k| k[1] }.group_by { |_t, keys| keys.map { |k| k[2] } }.each do |kinds, rows|
            hits = guard && side == :take && v[1] == 0 && rows.length == types.length ? _INTL("Hits that aren't super effective.") : which(kinds, rows.map(&:first), types, plain, side)
            text = [hits, v[2] && _INTL("They become {1}.", type_names(v[2])), v[1] == 99.0 ? _INTL("Normally they have no effect.") : nil, v[3]].compact.join(" ")
            head, value, good = verdict(side, v, kinds)
            out << [words, head, value, text.empty? ? nil : text, good]
          end
        end
        return out
      end

      # [head, value, good?]; no value where only the type changed
      def verdict(side, v, kinds)
        return [_INTL("Type"), nil, nil] if v[1] == 1.0 && v[2]
        label = _INTL(v[0])
        special = { "Attack" => "Sp. Atk", "Defense" => "Sp. Def" }[v[0]]
        if special && kinds.include?(:special)
          label = kinds == [:special] ? _INTL(special) : _INTL("{1} and {2}", label, _INTL(special))
        end
        good = side == :deal || v[0] == "Defense" ? v[1] >= 1 : v[1] <= 1
        return [label, v[1] == 99.0 ? _INTL("Now hits") : times(v[1]), good]
      end

      def which(kinds, types, all, plain, side)
        kind = case kinds
               when [:contact, :physical, :special] then nil
               when [:contact, :physical] then _INTL("Physical")
               when [:special] then _INTL("Special")
               when [:contact] then _INTL("Contact")
               when [:physical, :special] then _INTL("Non-contact")
               when [:physical] then _INTL("Non-contact physical")
               else _INTL("Contact and special")
               end
        if types.length == all.length
          return _INTL("{1} hits.", kind) if kind
          return plain ? nil : _INTL("Every hit.")   # the condition says which
        end
        own = side == :deal ? _INTL("its own type") : _INTL("the attacker's own type")
        names = types.reject { |t| t == :QMARKS }.map { |t| GameData::Type.get(t).name }
        if names.empty?   # no type hitting with no type
          return kind ? _INTL("{1} hits of {2}.", kind, own) : _INTL("Hits of {1}.", own)
        elsif names.length > 9
          left = (all - types - [:QMARKS]).map { |t| GameData::Type.get(t).name }.join(", ")
          left = own if left.empty?
          return kind ? _INTL("{1} hits except {2}.", kind, left) : _INTL("Every hit except {1}.", left)
        end
        return kind ? _INTL("{1} {2} hits.", names.join(", "), kind.downcase) : _INTL("{1} hits.", names.join(", "))
      end

      def times(n)
        return _INTL("None") if n == 0
        return "x" + format("%.2f", n).sub(/\.?0+\z/, "")
      end

      # The same for one real move, used by the holder and against it
      def move_facts(species, types, ability, item, id)
        bench = Bench.new(species, types, ability, item)
        move = PokeBattle_Move.from_pokemon_move(bench.battle, Pokemon::Move.new(id))
        # Hidden Power's comes from the Pokémon: none of its own here
        move.define_singleton_method(:pbBaseType) { |_user| :QMARKS } if move.function == "090"
        out = []
        typed = species || (types && !types.empty?)
        base = {}
        half = {}
        sick = {}
        # Fling has no power to compare with when nothing is held
        failed = !item.nil? && move.function == "0F7"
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
          next if move.statusMove? || (failed && move.function == "0F7")
          { :deal => [bench.holder, bench.foe], :take => [bench.foe, bench.holder] }.each do |side, (user, target)|
            next if cond[:mod] && side == :take && typed   # its types have settled that
            # some moves need a real turn to have a power (Present)
            a, b = begin
              bench.both(cond) { { [side, nil, :move] => bench.hit(move, user, target) } }
            rescue StandardError
              failed = true
              next
            end
            now = ratios(a, b)
            sick[side] = [a, b] if cid == :poison
            burn_notes(now, a, b, *sick[side]) if cid == :burn && sick[side]
            v = now.values[0]
            failed = true if v.nil? && side == :deal   # no power yet (Spit Up, Echoed Voice)
            next unless v
            base[side] ||= v
            half[side] = v if cid == :half
            next if cid == :low && v == half[side]
            next if cid == :none ? same?(v) : v == base[side]
            out << move_line(words && _INTL(words), side, v, move)
          end
        end
        out << [nil, _INTL("Heals"), "#{base[:heal][1]}%", _INTL("The same with and without it."), nil] if base[:heal] && out.empty?
        unless failed || move.statusMove?
          out.concat(by_foe do |_id, cond|
            { :deal => [bench.holder, bench.foe], :take => [bench.foe, bench.holder] }.flat_map do |side, (user, target)|
              v = ratios(*bench.both(cond) { { [side, nil, :move] => bench.hit(move, user, target) } }).values[0]
              v.nil? || v == base[side] || (same?(v) && base[side].nil?) ? [] : [move_line(nil, side, v, move)]
            end
          end)
        end
        out << [nil, move.name, nil, _INTL("Its damage can't be worked out here."), nil] if failed
        return out
      end

      def move_line(words, side, v, move)
        text = side == :deal ? _INTL("When it uses {1}.", move.name) : _INTL("When hit by {1}.", move.name)
        text += " " + _INTL("It becomes {1}.", type_names(v[2])) if v[2]
        text += " " + _INTL("Normally it has no effect.") if v[1] == 99.0
        text += " " + v[3] if v[3]
        # Psyshock and its kind are special but hit Defense
        head, value, good = verdict(side, v, [move.specialMove? && !(side == :take && move.function == "122") ? :special : :physical])
        return [words, head, value, text, good]
      end

      # How a type (or a move) does against types: the game's own check
      # a move by id brings its own rules (Freeze-Dry, Flying Press); nil for a set
      # amount of damage, which only an immunity changes
      def matchup(type, species, types, id = nil)
        if species || !kept
          bench = Bench.new(species, types, nil, nil)
        else
          bench = kept[:bench] ||= Bench.new(nil, nil, nil, nil)
          bench.types = types
        end
        bench.set({})
        bench.wear([], nil) if species
        move = id ? PokeBattle_Move.from_pokemon_move(bench.battle, Pokemon::Move.new(id)) : bench.plain_move(:special)
        move.instance_variable_set(:@type, type)
        n = move.pbCalcTypeMod(type, bench.foe, bench.holder) / Effectiveness::NORMAL_EFFECTIVE.to_f
        return n == 0 || !move.is_a?(PokeBattle_FixedDamageMove) ? n : nil
      end
    end
  end
end
