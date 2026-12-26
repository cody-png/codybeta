#===============================================================================
# C-BATTLE-07 – Training Blissey (player request, 2026-12-25)
#
# A Blissey in every Pokémon Center to try moves, abilities and items on. After
# each move the battle says its damage and how it compares with the last one.
# The Blissey is the control: no type, ability or item, 100 in every stat, 9999
# HP that come back each turn, and it never attacks. No damage roll, no miss, and
# no crit by chance (a sure crit still is one).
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
    STAT = 100
    HP = 9999

    # The battle
    module Arena
      attr_accessor :kif_training_last   # the last move that did damage: [name, damage]

      def pbCreateBattler(idx, *args)
        super
        b = @battlers[idx]
        b.extend(b.opposes? ? Dummy : Trainee)
        b.kif_plain if b.opposes?
      end

      # only the player leaves: Roar, Dragon Tail or Teleport don't end it
      def decision=(value)
        super unless value == 3
      end

      def pbRun(idx, during = false)
        return super if @battlers[idx].opposes?
        pbSEPlay("Battle flee")
        @decision = 3
        return 1
      end

      # the damage roll is the only pbRandom(16) of a hit
      def pbRandom(x)
        from = caller_locations(1, 1)[0].base_label
        return 0 if from == "pbAccuracyCheck"
        return x - 1 if x == 16 || from == "pbIsCritical?"
        return super
      end

      def pbCommandPhaseLoop(is_player)
        super if is_player
      end

      def pbEndOfRoundPhase
        super
        @battlers.each { |b| b.kif_refill if b.is_a?(Dummy) } if @decision == 0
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

      def pbInitPokemon(*args)
        super
        kif_plain
      end

      def kif_plain
        @ability_id = @original_ability = @item_id = nil
        @innate_ids = []   # Elite Redux's
        @type1 = @type2 = :QMARKS
        @gender = 2
        @attack = @defense = @spatk = @spdef = @speed = STAT
        @hp = @totalhp = HP
        @kif_hits = []
      end

      # never down to 0; a hit is counted with what it would have done
      def hp=(value)
        @kif_hits << [damageState.calcDamage, damageState.hpLost].max if value < @hp && caller_locations(1, 1)[0].base_label == "pbInflictHPDamage"
        super([value, 1].max)
      end

      def pbReduceHP(amt, *args)
        kif_refill if amt >= @hp
        super([amt, @hp - 1].min, *args)
      end

      def pbFaint(*_args); end

      def kif_refill
        old = @hp
        return if old >= @totalhp
        self.hp = @totalhp
        @battle.scene.pbHPChanged(self, old)
      end
    end

    # The player's side: what each move did. A move used inside another one (an
    # ability's extra attack) has its own line
    module Trainee
      def pbReducePP(_move); return true; end   # PP don't run out

      def pbUseMove(choice, *args)
        dummy = @battle.battlers.find { |b| b.is_a?(Dummy) }
        before = dummy.kif_hits.slice!(0..-1)
        move = choice[2]
        super
        hits = dummy.kif_hits.slice!(0..-1)
        TrainingBlissey.say(@battle, (move || GameData::Move.get(@battle.lastMoveUsed)).name, hits) unless hits.empty?
      ensure
        dummy.kif_hits.replace(before) if before
      end
    end

    class << self
      def say(battle, name, hits)
        total = hits.sum
        text = hits.length > 1 ? _INTL("{1}: {2} damage in {3} hits.", name, total, hits.length) : _INTL("{1}: {2} damage.", name, total)
        last = battle.kif_training_last
        if last
          times = format("%.2f", total.to_f / last[1]).sub(/\.?0+\z/, "")
          text += "\n" + (total == last[1] ? _INTL("Same as {1} ({2}).", last[0], last[1]) : _INTL("x{1} of {2} ({3}).", times, last[0], last[1]))
        end
        battle.kif_training_last = [name, total]
        battle.pbDisplayPaused(text)
      end

      # healed copies; a Nuzlocke's lost Pokémon may train too
      def team
        return $Trainer.party.compact.reject { |p| p.egg? }.map do |p|
          c = Marshal.load(Marshal.dump(p))
          c.kif_nz_dead = nil if c.respond_to?(:kif_nz_dead=)
          c.heal
          c
        end
      end

      def blissey
        pkmn = Pokemon.new(:BLISSEY, 50)
        pkmn.shiny = false
        pkmn.item = nil
        return pkmn
      end

      def talk
        GameData::Species.play_cry_from_species(:BLISSEY)
        return pbMessage(_INTL("Blissey: Bliss!")) if team.empty?
        return unless pbConfirmMessage(_INTL("Blissey wants to help you train. Attack it to see the damage of each move. Start?"))
        fight
      end

      def fight
        party = $Trainer.party
        bag = Marshal.load(Marshal.dump($PokemonBag))
        auto = $PokemonSystem.autobattler
        was = KIF::SelfBattle.active
        KIF::SelfBattle.active = true   # the party is a copy: no autosave, nothing goes to the Bag
        $PokemonSystem.autobattler = 0   # it would fight on forever
        $Trainer.party = team
        KIF::Nuzlocke.suspended(restore: false) { battle }
      ensure
        $Trainer.party = party if party
        $PokemonBag = bag if bag
        $PokemonSystem.autobattler = auto
        KIF::SelfBattle.active = was
        $PokemonTemp.clearBattleRules
      end

      def battle
        foe = [blissey]
        fight = PokeBattle_Battle.new(pbNewBattleScene, $Trainer.party, foe, [$Trainer], nil)
        fight.party1starts = [0]
        fight.extend(Arena)
        ["single", "noexp", "nomoney", "canLose"].each { |r| setBattleRule(r) }
        pbPrepareBattle(fight)
        $PokemonTemp.clearBattleRules
        pbBattleAnimation(pbGetWildBattleBGM(foe), 0, foe) { pbSceneStandby { fight.pbStartBattle } }
        Input.update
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
