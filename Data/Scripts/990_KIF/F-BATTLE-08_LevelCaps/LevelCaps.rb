#===============================================================================
# F-BATTLE-08 – Level Cap difficulty and Cap Behavior (Reïzod & HungryPickle)
# Source: KIF 0.20.7
#   049_Compatibility/Constants.rb:333-380   multipliers [1.1, 1.0, 0.9] + tables
#   049_Compatibility/MarinUtilities.rb:1126-1146 getkuraylevelcap
#   011_Battle/003_Battle/004_Battle_ExpAndMoveLearning.rb:237-285
#   014_Pokemon/001_Pokemon.rb:866-896      (level / calc_stats clamping)
#   013_Items/002_Item_Effects.rb:792       (Rare Candy blocked at the cap)
#   016_UI/015_UI_Options.rb:2180-2197      options (both default 0)
#
# "Level Cap": Off / Easy / Normal / Hard = the next gym leader's cap x1.1 /
#   x1.0 / x0.9 (rounded). Applies to the player's Pokémon (KIF
#   player_owned?). No cap once every badge is earned.
# "Cap Behavior":
#   Smart – Exp above the cap is saved, not lost. The Pokémon stays at the
#           cap; as soon as the cap rises (next badge, lower difficulty, or
#           the cap turned off) the saved Exp is given back: party Pokémon
#           level up on the spot ("grew to Lv. X", new moves, evolution),
#           boxed Pokémon silently.
#   Lock  – no Exp above the cap.
#   RC    – each level that would go past the cap becomes a Rare Candy.
#
# 6.8.2 adaptations (differences from KIF, see PORT_LOG):
#   * The cap comes from 6.8.2's getCurrentLevelCap (its badge table,
#     Hoenn support and hard-mode modifier) instead of KIF's switch table;
#     KIF's table had the same Kanto values.
#   * KIF clamped level/Exp inside Pokemon#level and calc_stats, which ran
#     calc_stats on every level read. Here the cap is applied where Exp is
#     gained (the pbGainExpOne copy in F-BATTLE-09) and for Rare Candies.
#     "Smart" in KIF let Exp grow past the cap while hiding the extra levels
#     (6.8.2 recomputes the level whenever Exp changes, so that trick can't
#     be used). The saved Exp gives the same result, and unlike KIF the
#     levels it gives back also teach their moves and allow evolution.
#   * Pokémon above the cap (cap lowered, difficulty raised, option turned
#     on) are brought down to it when the cap changes or a save loads; their
#     extra Exp is saved like Smart's and returns when the cap rises. KIF
#     clamped too but threw that Exp away in Lock/RC.
#   * While the KIF cap is on, 6.8.2's own "Level caps" rule (no Exp, or
#     60% Exp past the cap) is skipped so the two don't stack.
#===============================================================================
KIF::Options.define(:kuraylevelcap, 0, :save)
KIF::Options.define(:levelcapbehavior, 0, :save)

KIF::Options.add(:battles, :save) {
  EnumOption.new(_INTL("Level Cap"), [_INTL("Off"), _INTL("Easy"), _INTL("Normal"), _INTL("Hard")],
                 proc { $PokemonSystem.kuraylevelcap },
                 proc { |value| $PokemonSystem.kuraylevelcap = value },
                 [_INTL("No level cap from KIF."),
                  _INTL("Level cap 10% above PIF's next-gym cap."),
                  _INTL("Level cap at PIF's next-gym cap."),
                  _INTL("Level cap 10% below PIF's next-gym cap.")])
}
KIF::Options.add(:battles, :save) {
  EnumOption.new(_INTL("Cap Behavior"), [_INTL("Smart"), _INTL("Lock"), _INTL("RC")],
                 proc { $PokemonSystem.levelcapbehavior },
                 proc { |value| $PokemonSystem.levelcapbehavior = value },
                 [_INTL("The Pokémon can still earn exp (saved until the cap rises)."),
                  _INTL("The Pokémon can't earn exp."),
                  _INTL("Earn rare candies instead of going over the cap.")])
}

module KIF
  module LevelCap
    MULTIPLIERS = [1.1, 1.0, 0.9]   # Easy, Normal, Hard

    # KIF getkuraylevelcap; nil = no cap
    def self.cap
      mode = $PokemonSystem ? $PokemonSystem.kuraylevelcap.to_i : 0
      return nil if mode <= 0 || mode > MULTIPLIERS.length
      return nil unless $Trainer
      return nil if $Trainer.badge_count >= Settings::NB_BADGES
      base = getCurrentLevelCap
      return nil unless base
      max = GameData::GrowthRate.max_level
      ret = (base * MULTIPLIERS[mode - 1]).round
      return [[ret, 1].max, max].min
    end

    def self.applies_to?(pkmn)
      return false unless pkmn && !pkmn.egg? && !pkmn.shadowPokemon?
      return true if stolen?(pkmn)
      return pkmn.kif_player_owned? if pkmn.respond_to?(:kif_player_owned?)
      return $Trainer && pkmn.owner && pkmn.owner.id == $Trainer.id
    end

    # Stolen in Rocket Mode: the trainer stays OT (as in KIF), but the cap
    # still counts, or stealing would skip it. Only the player's own Pokémon
    # are ever asked about here; a caught or gift Pokémon has the player as
    # OT and a traded one has obtain_method 2.
    def self.stolen?(pkmn)
      return false unless $Trainer && pkmn.owner && pkmn.owner.id != $Trainer.id
      return pkmn.obtain_method.to_i == 0 && !(pkmn.respond_to?(:imported?) && pkmn.imported?)
    end

    def self.cap_for(pkmn)
      return nil unless applies_to?(pkmn)
      return cap
    end

    def self.behavior
      return $PokemonSystem.levelcapbehavior.to_i
    end

    #---------------------------------------------------------------------------
    # Smart: give saved Exp back once there is room under the cap
    #---------------------------------------------------------------------------
    # Exp a Pokémon may still gain before reaching the current cap
    def self.room(pkmn)
      gr = pkmn.growth_rate
      c = cap_for(pkmn)
      limit = c ? gr.minimum_exp_for_level(c) : gr.maximum_exp
      return [limit - pkmn.exp, 0].max
    end

    def self.release(pkmn, show)
      return if pkmn.nil? || pkmn.egg? || pkmn.kif_banked_exp.to_i <= 0
      give = [pkmn.kif_banked_exp, room(pkmn)].min
      return if give <= 0
      pkmn.kif_banked_exp -= give
      old_level = pkmn.level
      pkmn.exp = pkmn.exp + give   # 6.8.2 exp= recomputes the level
      # a fusion shares what it gained with both parts when unfused
      pkmn.exp_gained_since_fused = pkmn.exp_gained_since_fused.to_i + give if pkmn.isFusion?
      pkmn.calc_stats
      new_level = pkmn.level
      return unless show
      pbMessage(_INTL("{1} gained {2} saved Exp. Points!", pkmn.name, give))
      return if new_level <= old_level
      ((old_level + 1)..new_level).each do |lv|
        pbMessage(_INTL("{1} grew to Lv. {2}!", pkmn.name, lv))
        pkmn.getMoveList.each { |m| pbLearnMove(pkmn, m[1], true) if m[0] == lv }
      end
      newspecies = pkmn.check_evolution_on_level_up
      if newspecies
        pbFadeOutInWithMusic {
          evo = PokemonEvolutionScene.new
          evo.pbStartScreen(pkmn, newspecies)
          evo.pbEvolution
          evo.pbEndScreen
        }
      end
    end

    # A Pokémon above the cap is brought down to it; the Exp above the cap is
    # saved (kif_banked_exp) and comes back when the cap rises, so nothing is
    # lost (KIF's Lock/RC threw that Exp away). Returns true if clamped.
    def self.clamp(pkmn)
      return false if pkmn.nil? || pkmn.egg?
      c = cap_for(pkmn)
      return false unless c && pkmn.level > c
      limit = pkmn.growth_rate.minimum_exp_for_level(c)
      extra = pkmn.exp - limit
      return false if extra <= 0
      pkmn.kif_banked_exp = pkmn.kif_banked_exp.to_i + extra
      # a fusion: the banked Exp leaves what its parts get when unfused too
      # (unfusing gives each part the bank; it was counted twice)
      pkmn.exp_gained_since_fused = [pkmn.exp_gained_since_fused.to_i - extra, 0].max if pkmn.isFusion?
      pkmn.exp = limit
      pkmn.calc_stats
      return true
    end

    # Cap changed: clamp Pokémon above it, give saved Exp back to the rest.
    def self.release_all
      return unless $Trainer
      clamped = []
      $Trainer.party.each do |p|
        next if p.nil?
        clamp(p) ? clamped << p : release(p, true)
      end
      if $PokemonStorage
        $PokemonStorage.maxBoxes.times do |b|
          $PokemonStorage.maxPokemon(b).times do |i|
            p = $PokemonStorage[b, i]
            next if p.nil?
            release(p, false) unless clamp(p)
          end
        end
      end
      return if clamped.empty?
      names = clamped.map { |p| p.name }.join(", ")
      pbMessage(_INTL("Level cap Lv. {1}: {2} held at the cap. The extra Exp is saved for later.", cap, names))
    end

    def self.any_saved?
      return false unless $Trainer
      return true if $Trainer.party.any? { |p| p && p.kif_banked_exp.to_i > 0 }
      return false unless $PokemonStorage
      $PokemonStorage.maxBoxes.times do |b|
        $PokemonStorage.maxPokemon(b).times do |i|
          p = $PokemonStorage[b, i]
          return true if p && p.kif_banked_exp.to_i > 0
        end
      end
      return false
    end

    # Polled from the map: when the cap value changes (badge, difficulty,
    # option), hand back saved Exp. Waits until no event or message runs.
    @last_cap = :unset
    @tick = 0
    def self.poll
      @tick += 1
      return if @tick % 20 != 0
      return unless $Trainer && $PokemonSystem
      return if $game_temp && ($game_temp.message_window_showing || $game_temp.in_menu)
      return if $game_system && $game_system.map_interpreter.running?
      # the cap and the player: a save loaded with the same cap is checked too
      now = [cap, $Trainer.object_id]
      return if now == @last_cap
      @last_cap = now
      release_all
    rescue => e
      KIF.log("Level cap release failed: #{e.message}")
    end
  end
end

class Scene_Map
  alias kif_cap_update update unless method_defined?(:kif_cap_update)

  def update(*args)
    kif_cap_update(*args)
    KIF::LevelCap.poll
  end
end

class Pokemon
  attr_accessor :kif_banked_exp
end

class PokeBattle_Battle
  def kif_level_cap_active?(pkmn)
    return !KIF::LevelCap.cap_for(pkmn).nil?
  end

  # Called by the pbGainExpOne copy with the Exp about to be gained.
  # Returns [exp to gain, rare candies to give].
  def kif_apply_level_cap(pkmn, exp, growth_rate)
    cap = KIF::LevelCap.cap_for(pkmn)
    return [exp, 0] unless cap
    behavior = KIF::LevelCap.behavior
    # Smart: release banked Exp once the cap is above the current level
    if behavior == 0 && pkmn.kif_banked_exp.to_i > 0 && pkmn.level < cap
      exp += pkmn.kif_banked_exp
      pkmn.kif_banked_exp = 0
    end
    limit = growth_rate.minimum_exp_for_level(cap)
    room = [limit - pkmn.exp, 0].max
    case behavior
    when 1 # Lock
      return [[exp, room].min, 0]
    when 2 # RC
      level = pkmn.level
      target = [level, cap].max
      bar_start = growth_rate.minimum_exp_for_level(target)
      total = growth_rate.add_exp(pkmn.exp, exp)
      candies = growth_rate.level_from_exp(total) - target
      if level < cap
        return [exp, 0] if candies <= 0
        return [bar_start - pkmn.exp, candies]
      end
      return [exp, 0] if candies <= 0 # still filling the bar of the cap level
      pkmn.exp = bar_start              # KIF: back to the start of the cap level
      return [0, candies]
    else # Smart
      return [exp, 0] if exp <= room
      pkmn.kif_banked_exp = pkmn.kif_banked_exp.to_i + (exp - room)
      return [room, 0]
    end
  end

  def kif_give_cap_candies(pkmn, candies)
    return if candies <= 0
    given = 0
    candies.times do
      break unless $PokemonBag.pbCanStore?(:RARECANDY, 1)
      $PokemonBag.pbStoreItem(:RARECANDY, 1)
      given += 1
    end
    # the Exp for these levels is already gone: candies the Bag can't hold
    # go to the PC's item storage instead of being lost
    left = candies - given
    if left > 0 && $PokemonGlobal
      $PokemonGlobal.pcItemStorage ||= PCItemStorage.new
      stored = $PokemonGlobal.pcItemStorage.pbStoreItem(:RARECANDY, left) rescue false
      if stored
        pbDisplayPaused(left == 1 ? _INTL("Your Bag is full: 1 Rare Candy was sent to your PC.") :
                                    _INTL("Your Bag is full: {1} Rare Candies were sent to your PC.", left))
      else
        KIF.log("Level cap: #{left} Rare Candies couldn't be stored anywhere")
      end
    end
    return if given == 0
    if given == 1
      pbDisplayPaused(_INTL("Obtained a Rare Candy!"))
    else
      pbDisplayPaused(_INTL("Obtained {1} Rare Candies!", given))
    end
  end
end

# KIF 002_Item_Effects.rb:792 – no Rare Candy at or above the cap. While the
# KIF cap is on, PIF's own cap rule is not stacked on top (same as battles).
alias kif_cap_can_use_rare_candy can_use_rare_candy unless defined?(kif_cap_can_use_rare_candy)

def can_use_rare_candy(pkmn)
  cap = KIF::LevelCap.cap_for(pkmn)
  return kif_cap_can_use_rare_candy(pkmn) unless cap
  return false if pkmn.level >= cap || pkmn.level >= GameData::GrowthRate.max_level || pkmn.shadowPokemon?
  return true
end

# Exp. Candy: whatever goes past the cap is saved like battle Exp (Smart) –
# PIF's candy only checks the level before use.
if ItemHandlers::UseOnPokemon[:EXPCANDY]
  KIF::LevelCap::PIF_EXPCANDY = ItemHandlers::UseOnPokemon[:EXPCANDY] unless defined?(KIF::LevelCap::PIF_EXPCANDY)
  ItemHandlers::UseOnPokemon.add(:EXPCANDY, proc { |item, pkmn, scene|
    ret = KIF::LevelCap::PIF_EXPCANDY.call(item, pkmn, scene)
    if ret && KIF::LevelCap.clamp(pkmn)
      scene.pbRefresh if scene.respond_to?(:pbRefresh)
      scene.pbDisplay(_INTL("{1} is at the level cap. The extra Exp. Points are saved.", pkmn.name)) if scene.respond_to?(:pbDisplay)
    end
    next ret
  })
end

# Rare Candy with the Level Cap on (player request, 2026-12-21): one candy
# raises the Pokemon straight to the cap. pbChangeLevel only teaches the moves
# of the level it lands on, so the moves of the levels skipped are taught
# first, in level order and before any evolution, from the current species.
if ItemHandlers::UseOnPokemon[:RARECANDY]
  KIF::LevelCap::PIF_RARECANDY = ItemHandlers::UseOnPokemon[:RARECANDY] unless defined?(KIF::LevelCap::PIF_RARECANDY)
  ItemHandlers::UseOnPokemon.add(:RARECANDY, proc { |item, pkmn, scene|
    cap = KIF::LevelCap.cap_for(pkmn)
    # no cap (off, all badges, egg, shadow) or one level left: PIF's candy (002_Item_Effects.rb:808)
    next KIF::LevelCap::PIF_RARECANDY.call(item, pkmn, scene) if !cap || pkmn.level + 1 >= cap
    old = pkmn.level
    skipped = pkmn.getMoveList.select { |lv, _m| lv > old && lv < cap }.sort_by { |lv, _m| lv }.map { |_lv, m| m }.uniq
    pbSet(VAR_STAT_RARE_CANDY, pbGet(VAR_STAT_RARE_CANDY) + 1)
    skipped.each { |m| pbLearnMove(pkmn, m, true) { scene.pbUpdate } }
    pbChangeLevel(pkmn, cap, scene)
    scene.pbHardRefresh if scene.respond_to?(:pbHardRefresh)
    next true
  })
end

# Fusing and unfusing: the fused Pokémon starts with no saved Exp (each part
# keeps its own), and Exp saved while fused goes to both parts on unfusing
# (PIF gives both parts everything gained while fused).
class PokemonFusionScene
  alias kif_cap_pbFusionScreen pbFusionScreen unless method_defined?(:kif_cap_pbFusionScreen) || private_method_defined?(:kif_cap_pbFusionScreen)
  def pbFusionScreen(*args)
    ret = kif_cap_pbFusionScreen(*args)
    fused = @pokemon1
    if fused && fused.respond_to?(:original_body) && fused.original_body && fused.kif_banked_exp.to_i > 0
      fused.kif_banked_exp = 0
    end
    return ret
  end
end

alias kif_cap_unfuseCore unfuseCore unless defined?(kif_cap_unfuseCore)
def unfuseCore(fused_pokemon)
  bank = fused_pokemon.respond_to?(:kif_banked_exp) ? fused_pokemon.kif_banked_exp.to_i : 0
  head = fused_pokemon.original_head
  body = fused_pokemon.original_body
  ret = kif_cap_unfuseCore(fused_pokemon)
  if bank > 0
    [head, body].each { |p| p.kif_banked_exp = p.kif_banked_exp.to_i + bank if p }
  end
  # unfusing hands each part the Exp the fusion gained: past the cap it's banked
  [head, body].each { |p| KIF::LevelCap.clamp(p) if p }
  return ret
end

# The Day Care's Exp (one per step) knows no cap: what's past it is banked
# when the Pokémon comes back
alias kif_cap_pbDayCareWithdraw pbDayCareWithdraw unless defined?(kif_cap_pbDayCareWithdraw)
def pbDayCareWithdraw(index)
  pkmn = ($PokemonGlobal.daycare[index][0] rescue nil)
  ret = kif_cap_pbDayCareWithdraw(index)
  KIF::LevelCap.clamp(pkmn) if pkmn
  return ret
end
