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
        :moved => ["after it has moved this turn", { :moved => true, :plain => true }],
        :own => ["if it has the move's type", { :own => true }],   # one move and no Pokémon; #hits has its own
        :crit => ["on critical hits", { :crit => true, :plain => true }],
        :weak => ["with moves of 60 power or less", { :power => 60, :plain => true }],
        :punch => ["with punching moves", { :flags => "j", :plain => true }], :bite => ["with biting moves", { :flags => "i", :plain => true }],
        :sound => ["with sound moves", { :flags => "k", :plain => true }], :pulse => ["with pulse moves", { :flags => "m", :plain => true }],
        :bomb => ["with ball and bomb moves", { :flags => "n", :plain => true }]
      }.freeze
      # what is changed for the foe: id => [text, the word in it, change]; what
      # differs in the same way shares a line. :gender is the holder's (0) or the other (1);
      # :like is what a line must differ from as well
      FOES = TYPES.map { |t| [:"foe_#{t}", ["against {1} types", t, { :type => t }]] }.to_h.merge(
        { :SLEEP => "asleep", :POISON => "poisoned", :BURN => "burned", :PARALYSIS => "paralyzed", :FROZEN => "frozen" }.map { |s, w| [:"foe_#{s}_status", ["against a foe that is {1}", w, { :status => s }]] }.to_h,
        :foe_half => ["against a foe that is {1}", "at half HP", { :hp => 0.5 }],
        :foe_in => ["against a foe that {1}", "just switched in", { :in => true }], :foe_moved => ["against a foe that {1}", "already moved", { :moved => true }],
        :foe_def => ["against a foe whose {1} is lower", "Defense", { :def => 100 }], :foe_spdef => ["against a foe whose {1} is lower", "Sp. Def", { :spdef => 100 }],
        :foe_def_status => ["against a foe with a status whose {1} is lower", "Defense", { :def => 100, :status => :POISON, :like => [:foe_def, :foe_POISON_status] }],
        :foe_spdef_status => ["against a foe with a status whose {1} is lower", "Sp. Def", { :spdef => 100, :status => :POISON, :like => [:foe_spdef, :foe_POISON_status] }],
        :foe_same => ["against a foe of the {1} gender", "same", { :gender => 0 }], :foe_other => ["against a foe of the {1} gender", "opposite", { :gender => 1 }]
      ).freeze

      # a holder whose stats aren't all the same, to see what looks at them
      STATS = { :@attack => 200, :@spatk => 260, :@defense => 180, :@spdef => 230, :@speed => 300 }.freeze

      class Scene < ::PokeBattle_DebugSceneNoLogging
        def method_missing(*); nil; end
        def respond_to_missing?(*); true; end
      end

      # One battle; holder: species and/or types, ability and item
      class Bench
        attr_reader :battle, :holder, :foe, :nobody, :free
        attr_accessor :flat   # users whose move counts as a fixed power

        def initialize(species, types, ability, item)
          type = GameData::TrainerType.exists?(:YOUNGSTER) ? :YOUNGSTER : GameData::TrainerType.keys.first
          mon = Pokemon.new(species || :PORYGON, 50)
          other = Pokemon.new(:PORYGON, 50)
          mon.nature = :HARDY
          mon.iv.each_key { |k| mon.iv[k] = 31 }   # the same numbers each time
          mon.calc_stats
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
          @free = species.nil?
          @nobody = @free && (types.nil? || types.empty?)
          @flat = []
          @stats = STATS.keys.map { |k| [k, @holder.instance_variable_get(k)] }.to_h
          @stab = []
          @known = []
          @alike = {}
          [@holder, @foe].each { |b| remember(b) }
          @holder.define_singleton_method(:pbHasType?) { |t| bench.own?(t) || (t != :QMARKS && super(t)) } if @nobody
          @holder.define_singleton_method(:gender) { 0 } unless species
          @foe.define_singleton_method(:gender) { bench.foe_gender }
          @battle.choices[0] = [:UseMove, 0, nil, 1, 0]
          @battle.choices[1] = [:UseMove, 0, nil, 0, 0]
        end

        # A holder without types gets no same-type bonus, not even for a hit
        # without a type; a hit of "its own type" has the bonus whatever it becomes
        def own?(type)
          return @stab.include?(type)
        end

        # The battle code asks for abilities many times a hit: the same answer
        # until something changes (forget), or a mod takes them off for a moment
        def remember(battler)
          tables = @known
          [:abilityActive?, :hasActiveAbility?].each do |m|
            known = {}
            main = innates = nil
            tables << known
            battler.define_singleton_method(m) do |*a|
              known.clear unless main.equal?(@ability_id) && innates.equal?(@innate_ids)
              main = @ability_id
              innates = @innate_ids
              key = a.length == 1 ? a[0] : a
              ret = known[key]
              ret = known[key] = super(*a) if ret.nil?
              ret
            end
          end
        end

        attr_reader :cond

        def forget
          @known.each(&:clear)
        end

        def types=(types)
          @holder.instance_variable_set(:@type1, types[0])
          @holder.instance_variable_set(:@type2, types[1] || types[0])
          # the same type twice, as picked while fusing (F-FUSION-04)
          twice = types.length > 1 && types[0] == types[1] ? types[0] : nil
          @holder.define_singleton_method(:kif_doubled_type) { twice } if @holder.respond_to?(:kif_doubled_type)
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
          forget
          @worn = [abilities, item]
          who.instance_variable_set(:@ability_id, abilities[0])
          who.instance_variable_set(:@innate_ids, abilities.drop(1))
          who.instance_variable_set(:@item_id, item)
        end

        def set(cond)
          @cond = cond
          forget
          @battle.field.weather = cond[:weather] || :None
          @battle.field.weatherDuration = 5
          @battle.field.terrain = cond[:terrain] || :None
          @battle.field.terrainDuration = 5
          @holder.instance_variable_set(:@hp, [(@maxhp * (cond[:hp] || 1)).floor, 1].max)
          @holder.instance_variable_set(:@status, cond[:status] || :NONE)
          foe = cond[:foe] || {}
          (cond[:stats] ? STATS : @stats).each { |k, v| @holder.instance_variable_set(k, v) }
          @holder.instance_variable_set(:@attack, 300) if cond[:stats] == :attack
          @holder.instance_variable_set(:@lastRoundMoved, cond[:moved] ? @battle.turnCount : -1)
          { :@type1 => foe[:type] || :QMARKS, :@type2 => foe[:type] || :QMARKS, :@status => foe[:status] || :NONE,
            :@defense => foe[:def] || 200, :@spdef => foe[:spdef] || 200, :@turnCount => foe[:in] ? 0 : 2,
            :@lastRoundMoved => foe[:moved] ? @battle.turnCount : -1, :@hp => (@foe.totalhp * (foe[:hp] || 1)).floor }.each { |k, v| @foe.instance_variable_set(k, v) }
          @battle.choices[1][0] = foe[:in] ? :SwitchOut : :UseMove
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
        # the hit does nothing; own = the move has the holder's type; mods keeps the
        # matchup for the other kinds of hit of the same type
        def hit(move, user, target, own = @cond[:own], mods = {})
          user.effects[PBEffects::GemConsumed] = nil
          target.damageState.reset
          target.damageState.initialHP = target.hp
          @battle.moldBreaker = user.hasMoldBreaker?
          move.calcType = move.pbCalcType(user)
          types = protean(move, user)
          @stab = own || types && @nobody ? Array(types_of(move)) : []
          mod = mods[types_of(move)] ||= move.pbCalcTypeMod(move.calcType, user, target)
          mod = Effectiveness::NORMAL_EFFECTIVE * @cond[:mod] if @cond[:mod]
          # how it does against a type has a line of its own (matchups)
          mod = Effectiveness::NORMAL_EFFECTIVE if @cond[:foe] && user.equal?(@holder) && !Effectiveness.ineffective?(mod)
          target.damageState.typeMod = mod
          target.damageState.critical = @cond[:crit] ? true : false
          return [0.0, 1.0, 1.0, types_of(move)] if Effectiveness.ineffective?(mod) || stopped?(move, user, target) || in_the_air?(move, user, target)
          target.damageState.typeMod = mod   # the check above has set the real one
          move.define_singleton_method(:pbCalcTypeMod) { |*_a| mod } if @cond[:mod]   # some abilities work it out again
          return [1.0, 1.0, 1.0, types_of(move)] if move.respond_to?(:pbFixedDamage)   # nothing changes a set amount
          base = @flat.include?(user) ? 80 : move.pbBaseDamage(move.baseDamage, user, target)
          m = { :base_damage_multiplier => 1.0, :attack_multiplier => 1.0, :defense_multiplier => 1.0, :final_damage_multiplier => 1.0 }
          atk = move.pbGetAttackStats(user, target)[0]
          dfn = move.pbGetDefenseStats(user, target)[0]
          move.pbCalcDamageMultipliers(user, target, 1, move.calcType, base, m)
          return [base * m[:base_damage_multiplier] * m[:final_damage_multiplier], atk * m[:attack_multiplier], dfn * m[:defense_multiplier], types_of(move),
                  user.effects[PBEffects::GemConsumed] || target.damageState.berryWeakened ? true : nil]
        ensure
          move.singleton_class.send(:remove_method, :pbCalcTypeMod) if move.singleton_methods(false).include?(:pbCalcTypeMod)
          @stab = []
          @battle.moldBreaker = false
          [:@type1, :@type2].zip(types).each { |k, t| user.instance_variable_set(k, t) } if types
        end

        # Protean: the user has the move's type before it hits (007_Battler_UseMove.rb);
        # the types to put back after the hit
        def protean(move, user)
          type = move.calcType
          return if !user.hasActiveAbility?(:PROTEAN) || move.callsAnotherMove? || GameData::Type.get(type).pseudo_type
          was = [:@type1, :@type2].map { |k| user.instance_variable_get(k) }
          [:@type1, :@type2].each { |k| user.instance_variable_set(k, type) }
          return was
        end

        # The move's power by Speed and by weight, for foes (and a holder that is
        # no Pokémon) that are slow or fast, light or heavy
        def powers(move, user, target)
          power = proc { move.pbBaseDamage(move.baseDamage, user, target) }
          own = @foe.instance_variable_get(:@speed)
          speed = [50, 100, 200, 400, 800].map { |x| @foe.instance_variable_set(:@speed, x); power.call }
          @foe.instance_variable_set(:@speed, own)
          weigh = [0, 500, 1500]
          weight = weigh.product(@free ? weigh : [0]).map do |x, y|
            @foe.effects[PBEffects::WeightChange] = x
            @holder.effects[PBEffects::WeightChange] = y
            power.call
          end
          return { :speed => speed, :weight => weight }
        ensure
          @foe.instance_variable_set(:@speed, own)
          [@foe, @holder].each { |b| b.effects[PBEffects::WeightChange] = 0 }
        end

        # the game's own check, which a mod can let a move past (Bone Zone)
        def in_the_air?(move, user, target)
          return move.damagingMove? && move.calcType == :GROUND && target.airborne? && !move.hitsFlyingTargets? &&
                 !user.pbSuccessCheckAgainstTarget(move, user, target)
        end

        # An ability that stops a hit can also gain from it (Flash Fire): undone
        def stopped?(move, user, target)
          return false unless move.pbImmunityByAbility(user, target)
          hp = target.hp
          keep = [:@item_id, :@status, :@turnCount, :@lastRoundMoved].map { |v| [v, target.instance_variable_get(v)] }.to_h
          target.pbInitEffects(false)
          keep.merge(:@hp => target.equal?(@holder) ? [(@maxhp * (@cond[:hp] || 1)).floor, 1].max : hp).each { |k, v| target.instance_variable_set(k, v) }
          forget
          return true
        end

        # {[:deal or :take, type, kind] => hit}
        # shortcut: under a condition, contact counts as no difference for a type
        # that has none without the condition and where a typeless hit has none;
        # upgrade if something needs all three (a condition, a type and contact)
        def hits(plain)
          skip = @cond.empty? ? nil : @alike[@worn]
          @moves ||= HITS.keys.map { |k| [k, plain_move(k)] }
          out = {}
          types = plain ? [:QMARKS] : [:QMARKS] + TYPES
          { :deal => [@holder, @foe], :take => [@foe, @holder] }.each do |side, (user, target)|
            types.each do |t|
              mods = {}
              @moves.each do |kind, move|
                if skip && kind == :physical && t != :QMARKS && skip[[side, t]] && out[[side, :QMARKS, :contact]] == out[[side, :QMARKS, kind]]
                  out[[side, t, kind]] = out[[side, t, :contact]]
                  next
                end
                { :@type => t, :@baseDamage => @cond[:power] || 80, :@flags => HITS[kind][1] + @cond[:flags].to_s }.each { |k, v| move.instance_variable_set(k, v) }
                out[[side, t, kind]] = hit(move, user, target, @nobody && side == :deal && t == :QMARKS, mods)
              end
            end
          end
          @alike[@worn] = out.keys.select { |k| k[2] == :contact }.map { |k| [k[0, 2], out[k] == out[k[0, 2] + [:physical]]] }.to_h if @cond.empty?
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

        # {[move type, foe's type] => [effectiveness such a move normally has, the
        # one with the ability and item]} of the holder's hits, where they differ;
        # a real move only counts as what it becomes
        def matchups(real = nil)
          set({})
          wear(@ability, @item)
          move = real || plain_move(:contact)
          types = real ? [move.calcType = move.pbCalcType(@holder)] : TYPES.select { |t| GameData::Type.exists?(t) }
          now = chart(move, types, !real)
          wear([], nil)
          kept = !real && @nobody && Battle.kept
          was = kept ? kept[:chart] ||= chart(move, types, true) : chart(move, types, !real)
          return now.reject { |k, v| was[k] == v }.map { |k, v| [k, [was[k], v]] }.to_h
        end

        def chart(move, types, plain)
          out = {}
          TYPES.each do |foe|
            next unless GameData::Type.exists?(foe)
            @foe.instance_variable_set(:@type1, foe)
            @foe.instance_variable_set(:@type2, foe)
            forget
            types.each do |t|
              move.instance_variable_set(:@type, t) if plain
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
      # quick: only what holds without a condition
      def facts(species, types, ability, item, quick = false)
        bench = Bench.new(species, types, ability, item)
        nobody = bench.nobody
        guard = nobody && Array(ability).include?(:WONDERGUARD)
        out = []
        plain = half = a0 = b0 = sick = nil
        CONDITIONS.each do |id, (words, cond)|
          next if cond[:own]
          return out if quick && id != :none
          a, b = bench.both(cond, nobody ? id : nil) { bench.hits(cond[:plain]).merge([:speed] => bench.speed) }
          if bench.weather_off?
            out << [nil, _INTL("Weather"), nil, _INTL("It has no effect while this Pokémon is in battle."), nil] if out.none? { |f| f[1] == _INTL("Weather") }
            next
          end
          now = ratios(a, b, nobody)
          a0 ||= a
          b0 ||= b
          plain ||= now
          sick = [a, b] if id == :poison
          burn_notes(now, a, b, *sick) if id == :burn
          now[[:speed]] << nil << _INTL("Without it, paralysis makes this {1}.", times((a[[:speed]].to_f / a0[[:speed]]).round(2))) if id == :paralysis
          if id == :none
            by_stats = own_stats(bench, now, proc { bench.hits(true) })
            shown = bench.free ? by_stats : by_stats.map { |k, _v| [k, now[k]] }.to_h
            out.concat(say(shown, now, nil, false, false).map { |f| by_own_stats(f, bench) })
          end
          list = id == :none ? now.reject { |k, v| same?(v) || by_stats && by_stats[k] } : now.reject { |k, v| v == plain[k] || (k == [:speed] && (v[1] - plain[k][1]).abs < 0.04) }
          # a hit that changes type only misses out on what the old type got
          list = list.reject { |k, v| v[2] && b[k] == b0[k] } unless id == :none
          # off the ground: it only misses what the terrain does for one on it
          if cond[:terrain]
            hits = list.length
            list = list.reject { |k, _v| k != [:speed] && b[k] == b0[k] }
            out << [nil, _INTL("Terrain"), nil, _INTL("It isn't on the ground, so terrain doesn't boost its moves or protect it."), nil] if list.length < hits && out.none? { |f| f[1] == _INTL("Terrain") }
          end
          half = list if id == :half
          list = list.reject { |k, v| half[k] == v } if id == :low && half
          if id != :none && bench.free && list.any? { |k, _v| k[0] == :deal }
            atk, spa = [:attack, true].map { |x| ratios(*bench.both(cond.merge(:stats => x)) { bench.hits(cond[:plain]) }) }
            higher = list.select { |k, v| k[0] == :deal && v[1] != 1.0 && (k[2] == :special ? [spa, atk] : [atk, spa]).map { |x| x[k].to_a[1] } == [v[1], 1.0] }
            list = list.reject { |k, _v| higher[k] }
            higher.values.map { |v| v[1] }.uniq.each { |n| out << [_INTL(words), _INTL("Damage"), times(n), _INTL("Moves that use its higher attacking stat."), n >= 1] }
          end
          out.concat(say(list, now, words ? _INTL(words) : nil, cond[:plain], guard, plain))
        end
        measure = proc { bench.hits(true).merge([:speed] => bench.speed) }
        out.concat(foe_facts(bench, plain, measure) { |list, now| say(list, now, nil, true, guard) })
        no, yes = bench.both({}, nobody ? :statuses : nil) { bench.statuses }
        out << [nil, _INTL("Status"), nil, _INTL("Stops {1}.", (no - yes).map { |s| _INTL(STATUSES[s]) }.join(", ")), true] unless (no - yes).empty?
        return out
      end

      # The types the ability gives a same-type bonus to only on a Pokémon without
      # them ("otherwise it gains Dragon STAB"), of the ones this holder has
      def given_by_type(species, types, ability)
        free, own = [Bench.new(nil, nil, ability, nil), Bench.new(species, types, ability, nil)].map do |b|
          out, with = b.both({}) { b.hits(false) }
          ratios(out, with, b.nobody)
        end
        mine = species ? [GameData::Species.get(species).type1, GameData::Species.get(species).type2] : types
        gains = proc { |list, t| list.any? { |k, v| k[0] == :deal && k[1] == t && v[1].to_f > 1 } }
        return mine.uniq.select { |t| gains.call(free, t) && !gains.call(own, t) }
      end

      # A holder with types: what its hits of those types do with everything
      # counted, against a hit without a type: [[type, "Physical", "Special" or nil, times]].
      # Only where the ability or item is part of it; id: for one move
      def in_all(species, types, ability, item, id = nil)
        bench = Bench.new(species, types, ability, item)
        return [] if bench.nobody
        moves = id ? { nil => PokeBattle_Move.from_pokemon_move(bench.battle, Pokemon::Move.new(id)) } : { "Physical" => bench.plain_move(:physical), "Special" => bench.plain_move(:special) }
        types = [bench.holder.type1, bench.holder.type2].uniq
        types &= [GameData::Move.get(id).type] if id
        return types.flat_map do |t|
          found = moves.map do |kind, move|
            hit = proc { |x| move.instance_variable_set(:@type, x); bench.hit(move, bench.holder, bench.foe) }
            n = [{}, { :stats => true }].map do |cond|
              none = bench.both(cond) { hit.call(:QMARKS) }[0]
              own, all = bench.both(cond) { hit.call(t) }
              next if none[0] == 0 || own[3] != t || all[3] != t || none[3] != :QMARKS
              [own, all].map { |h| (h[0] * h[1] / h[2] / (none[0] * none[1] / none[2])).round(2) }
            end
            # what its own stats decide has no number without a Pokémon
            next if n.include?(nil) || n[0][0] == n[0][1] || n[0][1] == 0 || (bench.free && (n[0][1] - n[1][1]).abs > 0.015)
            [t, kind, n[0][1]]
          end.compact
          found.length == 2 && found[0][2] == found[1][2] ? [[t, nil, found[0][2]]] : found
        end
      end

      # {hit => what changed} for what a holder without a Pokémon can't have a
      # number for, as its stats decide it
      def own_stats(bench, now, measure)
        found = ratios(*bench.both({ :stats => true }, bench.nobody && now.length > 2 ? :stats : nil, &measure))
        plain = proc { |k| now.key?(k) && found.key?(k) && (now[k][1] - found[k][1]).abs > 0.015 }
        return now.keys.map { |k| [k, k[1] ? [k[0], :QMARKS, k[2]] : k] }.select { |_k, q| q != [:speed] && plain.call(q) }.map { |k, q| [k, found[q]] }.to_h
      end

      def no_number(f, why)
        return [f[0], f[1], nil, [f[3], why].compact.join(" "), nil]
      end

      # a Pokémon has a number, though its level, IVs and EVs change it
      def by_own_stats(f, bench)
        why = _INTL("How much depends on its own stats.")
        return bench.free ? no_number(f, why) : f[0, 3] + [[f[3], why].compact.join(" "), f[4]]
      end

      # What only shows against some foes, for plain hits (facts) and for one move
      # (real): the lines the block makes of what isn't as in base, with
      # "against ..." in front, then the matchups that change
      def foe_facts(bench, base, measure, real = nil)
        found = {}
        seen = {}
        FOES.each do |id, (words, word, foe)|
          next if foe[:type] && !GameData::Type.exists?(foe[:type])
          word = foe[:type] ? GameData::Type.get(foe[:type]).name : _INTL(word)
          a, b = bench.both({ :foe => foe }, !real && bench.nobody ? id : nil, &measure)
          now = seen[id] = ratios(a, b, bench.nobody)
          as = [base] + seen.values_at(*foe[:like])
          list = now.reject { |k, v| as.any? { |x| x[k] == v } || (same?(v) && base[k].nil?) }
          yield(list, now).each do |f|
            # the number is only this foe's
            f = no_number(f, _INTL("How much depends on the foe's stats.")) if foe[:def] || foe[:spdef]
            (found[[words, f.drop(1)]] ||= []) << word
          end
        end
        # the same for a foe of any type: only the typeless one differs
        found.reject! { |(words, _rest), list| words == FOES[:foe_FIRE][0] && list.length == Glossary.type_ids.length }
        out = found.map { |(words, rest), list| [_INTL(words, listed(list, _INTL("{1} or {2}")))] + rest }
        bench.matchups(real).group_by { |k, v| [k[1], *v] }.each do |(foe, was, is), list|
          if real
            next if was == 0 || is == 0   # among the lines above
            new = bench.types_of(real)
            text = _INTL("When it uses {1}.", real.name) + " " +
                   (new == GameData::Move.get(real.id).type ? _INTL("Normally {1}.", times(was)) : _INTL("It becomes {1}, normally {2}.", type_names(new), times(was)))
          else
            names = list.map { |(t, _f), _v| GameData::Type.get(t).name }.join(", ")
            text = was == 0 ? _INTL("{1} hits. Normally they have no effect.", names) : _INTL("{1} hits. Normally {2}.", names, times(was).downcase)
          end
          out << [nil, _INTL("Against {1}", GameData::Type.get(foe).name), times(is), text, is >= was]
        end
        return out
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
        return nil if !GameData::Target.get(GameData::Move.get(id).target).targets_foe || Bench.new(nil, nil, nil, nil).blocked?(id)
        return Bench.new(species, types, nil, nil).blocked?(id)
      end

      def same?(v)
        return v[1] == 1.0 && v[2].nil?
      end

      # each hit as [what changed, times, new type, note], without those that do
      # nothing either way
      def ratios(without, with, nobody = false)
        out = {}
        with.each do |key, w|
          o = without[key]
          if key == [:speed]
            out[key] = ["Speed", (w.to_f / o).round(2)]
            next
          end
          side = key[0]
          changed = w[3] != o[3] ? w[3] : nil
          if o[0] == 0 || w[0] == 0
            out[key] = [side == :deal ? "Damage" : "Damage taken", w[0] == 0 ? 0.0 : 99.0, changed] if w[0] != o[0]
            next
          end
          power, atk, dfn = w[0] / o[0], w[1] / o[1].to_f, w[2] / o[2].to_f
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
      def say(list, all, words, plain, guard, base = nil)
        out = []
        speed = list.delete([:speed])
        out << [words, _INTL("Speed"), times(speed[1]), speed[3], speed[1] >= 1] if speed
        list.group_by { |k, v| [k[0], v] }.each do |(side, v), pairs|
          types = all.keys.select { |k| k[0] == side }.map { |k| k[1] }.uniq
          # types hit by the same kinds of hit share a line
          pairs.map(&:first).group_by { |k| k[1] }.group_by { |_t, keys| keys.map { |k| k[2] } }.each do |kinds, rows|
            hits = guard && side == :take && v[1] == 0 && rows.length == types.length ? _INTL("Hits that aren't super effective.") : which(kinds, rows.map(&:first), types, plain, side)
            text = [hits, v[2] && (hits || words ? _INTL("They become {1}.", type_names(v[2])) : _INTL("Its hits become {1}.", type_names(v[2]))), v[1] == 99.0 ? _INTL("Normally they have no effect.") : nil, v[3]].compact.join(" ")
            head, value, good = verdict(side, v, kinds, base && pairs.any? { |k, _v| base[k] && base[k][1] != 1.0 })
            out << [words, head, value, text.empty? ? nil : text, good]
          end
        end
        return out
      end

      # [head, value, good?]; no value where only the type changed, but x1 where
      # the plain line has another number
      def verdict(side, v, kinds, other = false)
        return [_INTL("Type"), nil, nil] if v[1] == 1.0 && v[2] && !other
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
        # Hidden Power's comes from the Pokémon, Natural Gift's from its Berry: none here
        move.define_singleton_method(:pbBaseType) { |_user| :QMARKS } if ["090", "096"].include?(move.function)
        out = []
        base = {}
        half = {}
        sick = {}
        heal = nil
        # Fling and Natural Gift have no power to compare with when nothing is held
        failed = !item.nil? && ["0F7", "096"].include?(move.function)
        measure = {}
        swings = {}   # moves whose power comes from Speed or weight
        said = {}
        { :deal => [bench.holder, bench.foe], :take => [bench.foe, bench.holder] }.each do |side, (user, target)|
          measure[side] = proc { { [side, nil, :move] => bench.hit(move, user, target) } }
          next if move.statusMove? || failed
          bench.set({})
          bench.wear([], nil)
          by = (bench.powers(move, user, target) rescue {}).select { |_k, v| v.uniq.length > 1 }.keys   # some need a real turn
          next if by.empty?
          bench.flat << user
          swings[side] = proc { by.select { |k| (x = bench.both(bench.cond) { bench.powers(move, user, target)[k] })[0] != x[1] } }
        end
        CONDITIONS.each do |cid, (words, cond)|
          next if cond[:power] || cond[:flags]
          if move.respond_to?(:pbHealAmount)
            a, b = bench.both(cond) do
              bench.holder.instance_variable_set(:@hp, 1)
              move.pbOnStartUse(bench.holder, [bench.holder])
              move.pbHealAmount(bench.holder) * 100.0 / bench.holder.totalhp
            end
            v = [a.round, b.round]
            out << [words && _INTL(words), _INTL("Heals"), "#{v[1]}%", v[0] == v[1] ? nil : _INTL("{1}% without it.", v[0]), v[1] >= v[0]] if v != heal && v[0] != v[1] && !cond[:mod] && !cond[:crit]
            heal ||= v
          end
          next if move.statusMove? || (failed && ["0F7", "096"].include?(move.function))
          measure.each do |side, hit|
            next if cond[:mod] && side == :take && !bench.nobody   # its types have settled that
            next if cond[:own] && (side == :take || !bench.nobody)
            # some moves need a real turn to have a power (Present)
            a, b = begin
              bench.both(cond, &hit)
            rescue StandardError
              failed = true
              next
            end
            by = said[side] || !swings[side] ? [] : swings[side].call
            unless by.empty?
              said[side] = cid == :none
              why = by.include?(:speed) ? _INTL("How much depends on both Pokémon's Speed.") : _INTL("How much depends on weight.")
              out << [words && _INTL(words), side == :deal ? _INTL("Damage") : _INTL("Damage taken"), nil,
                      [side == :deal ? _INTL("When it uses {1}.", move.name) : _INTL("When hit by {1}.", move.name), why].join(" "), nil]
            end
            now = ratios(a, b)
            sick[side] = [a, b] if cid == :poison
            burn_notes(now, a, b, *sick[side]) if cid == :burn && sick[side]
            key, v = now.first
            failed = true if v.nil? && side == :deal   # no power yet (Spit Up, Echoed Voice)
            next unless v
            base[key] ||= v
            half[side] = v if cid == :half
            next if cid == :low && v == half[side]
            if cid == :none && (by_stats = own_stats(bench, now, hit)).any?
              out << by_own_stats(move_line(nil, side, bench.free ? by_stats[key] : v, move), bench)
              next
            end
            if cid != :none && side == :deal && bench.free && same?(base[key])
              atk, spa = [:attack, true].map { |x| ratios(*bench.both(cond.merge(:stats => x), &hit)).values[0].to_a[1] }
              if atk && spa && (atk - spa).abs > 0.015 && [atk, spa].include?(1.0)
                best = atk == 1.0 ? spa : atk
                out << [words && _INTL(words), _INTL("Damage"), times(best), _INTL("When it uses {1}, if that uses its higher attacking stat.", move.name), best >= 1]
                next
              end
            end
            next if cid == :none ? same?(v) : v == base[key]
            out << move_line(words && _INTL(words), side, v, move)
          end
        end
        out << [nil, _INTL("Heals"), "#{heal[1]}%", _INTL("The same with and without it."), nil] if heal && out.empty?
        unless failed || move.statusMove?
          both = proc { measure.values.map(&:call).inject(:merge) }
          out.concat(foe_facts(bench, base, both, move) { |list, _now| list.map { |k, v| move_line(nil, k[0], v, move) } })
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
        return n == 0 || !move.respond_to?(:pbFixedDamage) ? n : nil
      end
    end
  end
end
