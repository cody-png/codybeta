#===============================================================================
# C-RAND-01 – Randomizer: Monotype run (2026-12-10)
#   Pokémon page > Monotype: Off / one of the 18 types / Random (rolled from
#   the seed, said when the game starts).
#   * The randomized parts the player gets Pokémon from (wild: Swap, Route,
#     Dynamic, Dynamic Route, PokéRadar; starters, static encounters, gifts
#     and trades, which use the Swap table) only pick Pokémon of that type.
#     Trainers keep any type, except "Follow wild" teams, which follow the
#     Swap table.
#   * K-Eggs only give Pokémon of that type (F-ITEM-02).
#   * The party lock: outside events, a Pokémon without the type goes from
#     the party to the PC. The party always keeps one Pokémon: with none of
#     the type yet (a starter of another type), the lead stays. Eggs stay;
#     once hatched they follow the rule.
#   A fusion counts when its own types include the type.
#===============================================================================
module KIF
  module Rand
    MONO_TYPES = [:NORMAL, :FIRE, :WATER, :GRASS, :ELECTRIC, :ICE, :FIGHTING, :POISON, :GROUND,
                  :FLYING, :PSYCHIC, :BUG, :ROCK, :GHOST, :DRAGON, :DARK, :STEEL, :FAIRY]
    MONO_RANDOM = MONO_TYPES.length + 1
    MONO_SETTINGS = [[:mono, :enum, MONO_TYPES.length + 2]]   # Off / types / Random
    # outside the settings code's one-character string (001: it rides in the 7th part as a number)
    MONO_SETTINGS.each { |st| DATA_SETTINGS << st unless DATA_KEYS.include?(st[0]) }
    MONO_SETTINGS.each { |st| DATA_KEYS << st[0] unless DATA_KEYS.include?(st[0]) }

    def self.mono_label(v)
      return _INTL("Off") if v <= 0
      return _INTL("Random") if v >= MONO_RANDOM
      return (GameData::Type.get(MONO_TYPES[v - 1]).name rescue MONO_TYPES[v - 1].to_s.capitalize)
    end

    # the run's type, or nil (Off, no save, randomizer module Off)
    def self.mono_type
      return nil unless $PokemonGlobal
      return nil if defined?(KIF::Modules) && !KIF::Modules.active?("C-RAND-01_Randomizer")
      return nil if respond_to?(:legacy?) && legacy?   # a 6.8.2 world keeps 6.8.2's pick loops, which never give up
      v = dget(:mono)
      return nil if v <= 0
      return MONO_TYPES[v - 1] if v < MONO_RANDOM
      return MONO_TYPES[sub_seed(:mono) % MONO_TYPES.length]
    end

    def self.mono_ok?(sp, t = mono_type)
      return true unless t
      return sp.hasType?(t) if sp.is_a?(Pokemon)
      d = sp.is_a?(GameData::Species) ? sp : (GameData::Species.get(sp) rescue nil)
      return true unless d
      return d.type1 == t || d.type2 == t
    end

    # the unfused Pokémon of the type nothing bans (empty: the lock can't be kept, picks ignore it)
    def self.mono_pool
      t = mono_type
      return [] unless t
      # cheap key (asked inside every pick loop): bans, and the Pokémon data object (Types: Random changes it)
      key = [t, (data[:ban_pokemon] || []).hash, data[:species].object_id]
      return @mono_pool[1] if @mono_pool && @mono_pool[0] == key
      list = (1..NB_POKEMON).select { |d| mono_ok?(d, t) && !species_banned?(d) }
      @mono_pool = [key, list]
      return list
    end

    # Picks made inside this block (the player's Pokémon) keep to the type
    def self.mono_pick
      old = @mono_ctx
      @mono_ctx = true
      return yield
    ensure
      @mono_ctx = old
    end

    def self.mono_pick?
      return @mono_ctx && mono_type && !mono_pool.empty?
    end

    # a pick that came out of another type (PIF gives up after 200 tries) becomes the closest in strength
    def self.mono_fix(dex, old = nil)
      return dex if !mono_pick? || mono_ok?(dex)
      pool = mono_pool
      base = (old && old.is_a?(Integer) && old.between?(1, NB_POKEMON)) ? calcBaseStatsSum(old) : nil
      return pool[rand(pool.length)] unless base
      near = pool.sort_by { |d| (calcBaseStatsSum(d) - base).abs }.first(10)
      return near[rand(near.length)]
    rescue
      return dex
    end

    def self.mono_legend?
      return mono_pool.any? { |d| is_legendary(d) }
    end

    def self.mono_others?
      return mono_pool.any? { |d| !is_legendary(d) }
    end

    #---------------------------------------------------------------------------
    # Party lock
    #---------------------------------------------------------------------------
    def self.mono_sweep
      t = mono_type
      return unless t && $Trainer && $PokemonStorage
      if dget(:mono) == MONO_RANDOM && !data[:mono_told]
        data[:mono_told] = true
        pbMessage(_INTL("Monotype run: {1} type.", mono_label(MONO_TYPES.index(t) + 1)))
      end
      party = $Trainer.party
      sig = party.map { |p| [p.object_id, p.species, p.egg?] }
      return if @mono_sig == [t, sig]
      keep = party.find { |p| !p.egg? && mono_ok?(p, t) } || party.find { |p| !p.egg? }
      off = party.select { |p| !p.egg? && p != keep && !mono_ok?(p, t) }
      off.each do |p|
        box = $PokemonStorage.pbStoreCaught(p)
        break if box.nil? || box < 0   # the PC is full: it stays
        party.delete(p)
        pbMessage(_INTL("{1} isn't {2} type, so it was sent to the PC.", p.name, mono_label(MONO_TYPES.index(t) + 1)))
      end
      @mono_sig = [t, $Trainer.party.map { |p| [p.object_id, p.species, p.egg?] }]
    rescue => e
      KIF.log("Monotype party check failed: #{e.class}: #{e.message}")
    end
  end
end

# The player's picks keep to the type
class << Kernel
  alias kif_mono_pbShuffleDex pbShuffleDex unless method_defined?(:kif_mono_pbShuffleDex)
  alias kif_mono_randomizeWildPokemonByRoute randomizeWildPokemonByRoute unless method_defined?(:kif_mono_randomizeWildPokemonByRoute)

  # the Swap table also feeds "Follow wild" trainers; with no part of the player's on it stays as is
  def pbShuffleDex(*args)
    return kif_mono_pbShuffleDex(*args) unless KIF::Rand.pokemon_parts_on? && KIF::Rand.mono_type
    # PIF's swap loop never gives up: its egg-group rule (Hoenn settings) and the type
    # together can have no answer (Ditto), so the type replaces the egg groups here
    eggs = $game_switches[SWITCH_RANDOM_WILD_EGG_GROUP]
    $game_switches[SWITCH_RANDOM_WILD_EGG_GROUP] = false
    return KIF::Rand.mono_pick { kif_mono_pbShuffleDex(*args) }
  ensure
    $game_switches[SWITCH_RANDOM_WILD_EGG_GROUP] = eggs unless eggs.nil?
  end

  def randomizeWildPokemonByRoute(*args)
    return KIF::Rand.mono_pick { kif_mono_randomizeWildPokemonByRoute(*args) }
  end
end

module KIF
  module Rand
    class << self
      alias kif_mono_dynamic_species dynamic_species unless method_defined?(:kif_mono_dynamic_species)
      alias kif_mono_reroll_tables reroll_tables unless method_defined?(:kif_mono_reroll_tables)
      alias kif_mono_radar_rare radar_rare unless method_defined?(:kif_mono_radar_rare)
      alias kif_mono_trade_result trade_result unless method_defined?(:kif_mono_trade_result)
    end

    def self.dynamic_species(old_species)
      return mono_pick {
        sp = kif_mono_dynamic_species(old_species)
        d = mono_fix(dex_of(sp), (dex_of(old_species) rescue nil))
        (d.is_a?(Integer) && d > 0) ? GameData::Species.get(d).species : sp
      }
    end

    def self.reroll_tables(*args); return mono_pick { kif_mono_reroll_tables(*args) }; end
    def self.radar_rare(*args);    return mono_pick { kif_mono_radar_rare(*args) };    end
    def self.trade_result(*args);  return mono_pick { kif_mono_trade_result(*args) };  end
  end
end

class Object
  alias kif_mono_legendaryOk legendaryOk unless method_defined?(:kif_mono_legendaryOk) || private_method_defined?(:kif_mono_legendaryOk)
  alias kif_mono_getNewSpecies getNewSpecies unless method_defined?(:kif_mono_getNewSpecies) || private_method_defined?(:kif_mono_getNewSpecies)
  alias kif_mono_obtainRandomizedStarter obtainRandomizedStarter unless method_defined?(:kif_mono_obtainRandomizedStarter) || private_method_defined?(:kif_mono_obtainRandomizedStarter)

  # Custom-only Route and Dynamic Route use PIF's cached predicate, then
  # fall back to an unfiltered list if no candidate meets the other rules.
  # Leave the shared sprite list and trainer rolls outside mono_pick alone.
  alias kif_mono_legendaryOk_cached legendaryOk_cached unless method_defined?(:kif_mono_legendaryOk_cached) || private_method_defined?(:kif_mono_legendaryOk_cached)
  alias kif_mono_getNewCustomSpecies getNewCustomSpecies unless method_defined?(:kif_mono_getNewCustomSpecies) || private_method_defined?(:kif_mono_getNewCustomSpecies)

  def legendaryOk_cached(oldspecies, newspecies, includeLegendaries, cache)
    return false if KIF::Rand.mono_pick? && (!KIF::Rand.mono_ok?(newspecies) || KIF::Rand.species_banned?(newspecies))
    return kif_mono_legendaryOk_cached(oldspecies, newspecies, includeLegendaries, cache)
  end

  def getNewCustomSpecies(oldSpecies, customs, *rest)
    ret = kif_mono_getNewCustomSpecies(oldSpecies, customs, *rest)
    return ret unless KIF::Rand.mono_pick? && ret.is_a?(Integer) && ret.between?(1, NB_POKEMON * (NB_POKEMON + 1))
    return ret if KIF::Rand.mono_ok?(ret) && !KIF::Rand.species_banned?(ret)
    # PIF relaxed the strength / egg group constraints. Keep a custom
    # sprite if possible, without constructing every fusion up front.
    if customs && !customs.empty?
      start = rand(customs.length)
      customs.length.times do |offset|
        dex = customs[(start + offset) % customs.length]
        return dex if KIF::Rand.mono_ok?(dex) && !KIF::Rand.species_banned?(dex)
      end
    end
    # An exhausted custom pool still has a valid base monotype pool.
    pool = KIF::Rand.mono_pool
    return pool[rand(pool.length)]
  end

  def legendaryOk(oldspecies, newspecies, includeLegendaries)
    if KIF::Rand.mono_pick?
      return false unless KIF::Rand.mono_ok?(newspecies)
      # a legendary only becomes a legendary (and the rest never one): with none of the
      # type on that side, anything of the type nobody banned (PIF's loop would never end)
      leg = is_legendary(oldspecies)
      return !KIF::Rand.species_banned?(newspecies) if leg ? !KIF::Rand.mono_legend? : !KIF::Rand.mono_others?
    end
    return kif_mono_legendaryOk(oldspecies, newspecies, includeLegendaries)
  end

  def getNewSpecies(oldSpecies, *rest)
    ret = kif_mono_getNewSpecies(oldSpecies, *rest)
    return ret unless KIF::Rand.mono_pick? && ret.is_a?(Integer) && ret.between?(1, NB_POKEMON * (NB_POKEMON + 1))
    return KIF::Rand.mono_fix(ret, (dexNum(oldSpecies) rescue nil))
  end

  # "1st" starters: the first stage may lose the type (Marill -> Azurill); then the one from the table
  def obtainRandomizedStarter(starterIndex)
    ret = kif_mono_obtainRandomizedStarter(starterIndex)
    return ret if !KIF::Rand.mono_type || KIF::Rand.mono_ok?(ret)
    full = $PokemonGlobal.psuedoBSTHash[[1, 4, 7][starterIndex] || 7]
    return full || ret
  end
end

module KIF
  module Rand
    def self.mono_tick
      return unless mono_type
      return if pbMapInterpreterRunning? || ($game_temp && $game_temp.message_window_showing)
      return if $game_player && $game_player.moving?
      mono_sweep
    end
  end
end
Events.onMapUpdate += proc { |_sender, _e| KIF::Rand.mono_tick }
