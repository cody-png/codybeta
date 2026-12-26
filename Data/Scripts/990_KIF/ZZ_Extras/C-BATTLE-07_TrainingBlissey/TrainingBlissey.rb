#===============================================================================
# C-BATTLE-07 – Training Blissey (player request, 2026-12-25)
#
# A Blissey in every Pokémon Center to try builds on. After each move the battle
# says its damage and how it compares with the last one. It starts as a plain
# target: no type, ability or item, 100 in every stat, no attack, and no luck
# (no damage roll, no miss, no crit by chance). All of that can be set in its
# menu (002_Setup.rb), before the battle and, with Run, during it. It has 9999
# HP that come back each turn, so a battle lasts as long as the player wants.
#
# Copies of the team fight, and the battle is started here instead of through
# pbWildBattleCore, so EXP, money, the Bag, the Pokédex, Nuzlocke, Soul Link and
# co-op never see it. What differs from a normal battle sits in modules the
# battle and its battlers are extended with: in front of every mod's changes,
# and gone with the battle.
#===============================================================================
module KIF
  module TrainingBlissey
    # The Pokémon Centers that share PIF's layout; this tile is free in all of
    # them, and the way to everyone stays open
    CENTERS = [20, 65, 80, 122, 130, 239, 264, 279, 289, 330, 339, 368, 371, 379, 391, 392, 408, 416, 476, 530, 532,
               567, 568, 577, 604, 632, 770].freeze
    X, Y = 13, 9
    HP = 9999

    # The battle
    module Arena
      attr_accessor :kif_training_last   # the last move that did damage: [name, damage]
      attr_accessor :kif_next            # what Run chose: :stop or :again

      def pbCreateBattler(idx, *args)
        super
        b = @battlers[idx]
        b.extend(b.opposes? ? Dummy : Trainee)
        b.kif_set if b.opposes?
      end

      def kif_dummies; return @battlers.select { |b| b.is_a?(Dummy) }; end

      # each move's damage this turn
      def kif_turn; return @kif_turn ||= []; end

      # only the player leaves: Roar, Dragon Tail or Teleport don't end it
      def decision=(value)
        super unless value == 3
      end

      def pbRun(idx, during = false)
        return super if @battlers[idx].opposes?
        return 1 if @decision == 3   # already asked, from pbCommandMenu
        @kif_next = TrainingBlissey.pause(self)
        return 0 unless @kif_next
        pbSEPlay("Battle flee")
        @decision = 3
        return 1
      end

      # Held by Sky Drop, the game refuses Run: here it is the way to the menu
      def pbCommandMenu(idx, *args)
        loop do
          cmd = super
          return cmd unless cmd == 3 && @battlers[idx].effects[PBEffects::SkyDrop] >= 0
          next unless pbRunMenu(idx)
          @battlers[idx].effects[PBEffects::SkyDrop] = -1
          return cmd
        end
      end

      # Harsh Sun and Heavy Rain end without their ability: not the ones from the menu
      def pbEndPrimordialWeather
        super unless @field.weather == TrainingBlissey.setup[:weather]
      end

      # A hit's rolls, told apart by who asks: the damage roll is its only pbRandom(16)
      def pbRandom(x)
        from = caller_locations(1, 1)[0].base_label
        return 0 if from == "pbAccuracyCheck"
        rule = from == "pbIsCritical?" ? TrainingBlissey.setup[:crits] : (x == 16 ? TrainingBlissey.setup[:roll] : nil)
        return x - 1 if [:sure, :highest].include?(rule)
        return 0 if [:every, :lowest].include?(rule)
        return super
      end

      def pbCommandPhaseLoop(is_player)
        return super if is_player
        kif_dummies.each do |b|
          next if b.moves.empty? || @choices[b.index][0] != :None || !pbCanShowCommands?(b.index)
          pbCanShowFightMenu?(b.index) ? pbRegisterMove(b.index, 0, false) : pbAutoChooseMove(b.index, false)
        end
      end

      def pbEndOfRoundPhase
        super
        TrainingBlissey.sum_up(self) if @decision == 0
        kif_turn.clear
        kif_dummies.each(&:kif_refill) if @decision == 0
      end

      def pbThrowPokeBall(*_args)
        pbDisplay(_INTL("Blissey is only here to train!"))
      end

      def pbSetSeen(battler)
        super unless battler && battler.opposes?
      end
    end

    # The Blissey
    module Dummy
      attr_reader :kif_hits
      attr_accessor :kif_other   # HP lost to anything but hits

      def pbInitPokemon(*args)
        super
        kif_set
      end

      # Everything the menu sets. keys: only these, the ones picked during the
      # battle (picked again counts too: that gives back a lost item or ability)
      def kif_set(keys = nil)
        c = TrainingBlissey.setup
        new = proc { |k| keys.nil? || keys.include?(k) }
        @kif_hits ||= []
        @kif_other ||= 0
        if new.call(:types)
          @type1 = c[:types][0] || :QMARKS
          @type2 = c[:types][1] || @type1
          if @effects
            @effects[PBEffects::Type3] = nil
            @effects[PBEffects::BurnUp] = @effects[PBEffects::Roost] = false
          end
        end
        @level = c[:level]
        STATS.each { |k, v| instance_variable_set(v, c[k]) if new.call(k) }
        @gender = c[:gender]
        if new.call(:item)
          @item_id = c[:item]
          @pokemon.item = c[:item]
        end
        @moves = c[:move] ? [PokeBattle_Move.from_pokemon_move(@battle, Pokemon::Move.new(c[:move]))] : [] if new.call(:move)
        @totalhp = HP
        kif_hp(kif_full) if new.call(:hp)
        kif_status(c[:status]) if new.call(:status)
        return unless new.call(:abilities)
        @ability_id = @original_ability = c[:abilities][0]
        @innate_ids = c[:abilities].drop(1)   # Elite Redux's
        @kifer_entry_done = nil
        @effects[PBEffects::GastroAcid] = false if @effects
        pbEffectsOnSwitchIn if keys && @ability_id
      end

      def kif_full; return [HP * TrainingBlissey.setup[:hp] / 100, 1].max; end

      def kif_hp(value)
        @hp = value
        @pokemon.hp = value if @pokemon
      end

      def kif_status(id)
        @status = id
        @statusCount = id == :SLEEP ? 5 : 0
      end

      # never down to 0; a hit is counted with what it would have done
      def hp=(value)
        if value < @hp
          if caller_locations(1, 1)[0].base_label == "pbInflictHPDamage"
            @kif_hits << [damageState.calcDamage, damageState.hpLost].max
          else
            @kif_other += @hp - [value, 1].max
          end
        end
        super([value, 1].max)
      end

      def pbReduceHP(amt, *args)
        kif_hp(kif_full) if amt >= @hp
        super([amt, [@hp - 1, 1].max].min, *args)
      end

      def pbFaint(*_args); end

      # What it does to the other Blissey isn't the player's damage
      def pbUseMove(*args)
        dummies = @battle.kif_dummies
        had = dummies.map { |b| b.kif_hits.length }
        super
      ensure
        dummies.each_with_index { |b, i| b.kif_hits.slice!(had[i]..-1) } if had
      end

      def pbReducePP(_move); return true; end

      # Trace would copy "no ability"
      def ungainableAbility?(abil = nil)
        return true if !abil && !@ability_id
        return super
      end

      # The turn is over: its HP, and the status it was given in the menu
      def kif_refill
        @kif_other = 0
        old = @hp
        kif_hp(kif_full)
        @battle.scene.pbHPChanged(self, old) if old != @hp
        id = TrainingBlissey.setup[:status]
        kif_status(id) if id != :NONE
        @battle.scene.pbRefreshOne(@index)
      end
    end

    STATS = { :attack => :@attack, :defense => :@defense, :spatk => :@spatk, :spdef => :@spdef, :speed => :@speed }.freeze

    # The player's moves: a hit on its substitute doesn't touch its HP
    module Hit
      def pbInflictHPDamage(target)
        super
        target.kif_hits << target.damageState.calcDamage if target.is_a?(Dummy) && target.damageState.substitute
      end
    end

    # The player's side: what each move did. A move used inside another one (an
    # ability's extra attack) has its own line
    module Trainee
      def pbReducePP(_move); return true; end   # PP don't run out

      def updateSpirits; end   # a Ghost fainting here is none for the Odd Keystone

      def pbUseMove(choice, *args)
        dummies = @battle.kif_dummies
        before = dummies.map { |b| b.kif_hits.slice!(0..-1) }
        move = choice[2]
        move.extend(Hit) if move
        super
        hits = dummies.map { |b| b.kif_hits.slice!(0..-1) }.reject(&:empty?)
        TrainingBlissey.say(@battle, (move || GameData::Move.get(@battle.lastMoveUsed)).name, hits) unless hits.empty?
      ensure
        dummies.each_with_index { |b, i| b.kif_hits.replace(before[i]) } if before
      end
    end

    class << self
      # hits: a list for each Blissey that was hit
      def say(battle, name, hits)
        total = hits.flatten.sum
        text = if hits.length > 1 then _INTL("{1}: {2} damage to {3} targets.", name, total, hits.length)
               elsif hits[0].length > 1 then _INTL("{1}: {2} damage in {3} hits.", name, total, hits[0].length)
               else _INTL("{1}: {2} damage.", name, total)
               end
        last = battle.kif_training_last
        if last && last[1] > 0
          times = format("%.2f", total.to_f / last[1]).sub(/\.?0+\z/, "")
          text += "\n" + (total == last[1] ? _INTL("Same as {1} ({2}).", last[0], last[1]) : _INTL("x{1} of {2} ({3}).", times, last[0], last[1]))
        end
        battle.kif_training_last = [name, total]
        battle.kif_turn << total
        battle.pbDisplayPaused(text)
      end

      # What no move's line said: a delayed hit, the turn's total, and HP lost to
      # poison, traps and the like (in %, as those go by its HP)
      def sum_up(battle)
        late = battle.kif_dummies.flat_map { |b| b.kif_hits.slice!(0..-1) }.sum
        lines = []
        if late > 0
          battle.kif_turn << late
          lines << _INTL("Delayed attack: {1} damage.", late)
        end
        lines << _INTL("This turn: {1} damage in all.", battle.kif_turn.sum) if battle.kif_turn.length > 1
        other = battle.kif_dummies.map(&:kif_other).max.to_i
        lines << _INTL("Other effects: {1}% of its HP.", format("%.1f", 100.0 * other / HP).sub(/\.0\z/, "")) if other > 0
        lines.each_slice(2) { |l| battle.pbDisplayPaused(l.join("\n")) }
      end

      # Healed copies. A fainted one can't be healed under No reviving, so its HP
      # are set first: here a lost Pokémon may fight too
      def team
        return $Trainer.party.compact.reject { |p| p.egg? }.map do |p|
          c = Marshal.load(Marshal.dump(p))
          c.kif_nz_dead = nil if c.respond_to?(:kif_nz_dead=)
          c.instance_variable_set(:@hp, c.totalhp)
          c.heal
          c
        end
      end

      def blissey
        pkmn = Pokemon.new(:BLISSEY, setup[:level])
        pkmn.shiny = false
        pkmn.item = setup[:item]
        return pkmn
      end

      def talk
        GameData::Species.play_cry_from_species(:BLISSEY)
        return pbMessage(_INTL("Blissey: Bliss!")) if team.empty?
        nxt = nil
        while nxt == :again || menu
          nxt = fight
          break if nxt == :stop
        end
      end

      # One battle; returns :stop, :again, or nil when the team fainted
      def fight
        party = $Trainer.party
        copies = team
        bag = Marshal.load(Marshal.dump($PokemonBag))
        stats = $Trainer.stats
        counts = stats && Marshal.load(Marshal.dump(stats))
        auto = $PokemonSystem.autobattler
        was = KIF::SelfBattle.active
        KIF::SelfBattle.active = true   # the party is a copy: no autosave, nothing goes to the Bag
        $PokemonSystem.autobattler = 0   # it would fight on forever
        $Trainer.party = copies
        return KIF::Nuzlocke.suspended(restore: false) { battle }
      ensure
        $Trainer.party = party if party
        $PokemonBag = bag if bag
        counts.instance_variables.each { |v| stats.instance_variable_set(v, counts.instance_variable_get(v)) } if counts
        $PokemonSystem.autobattler = auto
        KIF::SelfBattle.active = was
        $PokemonTemp.clearBattleRules
      end

      def battle
        double = setup[:double] && $Trainer.party.length > 1
        foes = Array.new(double ? 2 : 1) { blissey }
        fight = PokeBattle_Battle.new(pbNewBattleScene, $Trainer.party, foes, [$Trainer], nil)
        fight.party1starts = [0]
        fight.extend(Arena)
        [double ? "double" : "single", "noexp", "nomoney", "canLose"].each { |r| setBattleRule(r) }
        pbPrepareBattle(fight)
        $PokemonTemp.clearBattleRules
        fight.defaultWeather = setup[:weather]
        fight.defaultTerrain = setup[:terrain]
        pbBattleAnimation(pbGetWildBattleBGM(foes), double ? 2 : 0, foes) { pbSceneStandby { fight.pbStartBattle } }
        Input.update
        return fight.kif_next
      end
    end
  end
end

KIF::TrainingBlissey::CENTERS.each do |id|
  KIF::MapPatches.add(id, "Training Blissey") do |map|
    at = KIF::TrainingBlissey
    next if map.events.values.any? { |e| e.x == at::X && e.y == at::Y }
    ev = KIF::MapPatches.free_id(map, 90)
    map.events[ev] = KIF::MapPatches.event(ev, :name => "Training Blissey", :x => at::X, :y => at::Y, :pages => [
      { :cond => {}, :gfx => { :character_name => "Followers/BLISSEY", :direction => 2 }, :step_anime => true, :trigger => 0,
        :list => [[355, 0, ["KIF::TrainingBlissey.talk"]], [0, 0, []]] }])
  end
end
