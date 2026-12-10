#===============================================================================
# C-FUSION-01 – Legendary Breeding
# Extras settings → Breeding & Fusion → "Legendary Breeding" (per save,
# default Off).
#
# With it On, a legendary (LEGENDARIES_LIST, or a fusion with a legendary
# head or body) can breed with any Pokémon that can breed: no egg-group or
# gender check for the pair. Baby Pokémon and Unown (also "Undiscovered")
# still can't breed, nor can Shadow Pokémon.
# The Egg: each parent gives one species (a fusion parent gives its
# head or body at random). If they differ, the Egg is 25% each: parent A,
# parent B, A-head/B-body fusion, B-head/A-body fusion – e.g. Mewtwo + Vulpix
# → Mewtwo, Vulpix, Mewpix or Vultwo. With Ditto, the Egg is the other
# parent's. The rest of the Egg (moves, forms, IVs) is 6.8.2's.
#
# Fusion Egg Odds (per save, default PIF): with Custom, Fusion Egg Chance
# (0-100) is the chance that an Egg is a fusion, whatever the parents. Two
# different species are needed; a fusion and a Ditto give that fusion (at
# its earliest stage). Otherwise the Egg is one part of the mother (of the
# non-Ditto parent).
#===============================================================================
KIF::Options.define(:kif_legendarybreed, 0, :save, was: :cody_legendarybreed)

KIF::Options.add(:kif_breeding, :save) {
  EnumOption.new(_INTL("Legendary Breeding"), [_INTL("Off"), _INTL("On")],
                 proc { $PokemonSystem.kif_legendarybreed },
                 proc { |value| $PokemonSystem.kif_legendarybreed = value },
                 [_INTL("Legendary Pokémon can't breed."),
                  _INTL("Legendary Pokémon can breed with any Pokémon.")])
}

KIF::Options.define(:kif_fusioneggs, 0, :save, was: :cody_fusioneggs)
KIF::Options.define(:kif_fusionegg_chance, 50, :save, was: :cody_fusionegg_chance)

KIF::Options.add(:kif_breeding, :save) {
  EnumOption.new(_INTL("Fusion Egg Odds"), [_INTL("PIF"), _INTL("Custom")],
                 proc { $PokemonSystem.kif_fusioneggs },
                 proc { |value| $PokemonSystem.kif_fusioneggs = value },
                 [_INTL("Eggs use PIF's own chance of being a fusion."),
                  _INTL("You choose the chance that an Egg is a fusion.")])
}

KIF::Options.add(:kif_breeding, :save) {
  SliderOption.new(_INTL("Fusion Egg Chance"), 0, 100, 1,
                   proc { $PokemonSystem.kif_fusionegg_chance },
                   proc { |value| $PokemonSystem.kif_fusionegg_chance = value },
                   _INTL("x% | Chance that an Egg is a fusion, when the parents have two different species"))
}

module KIF
  module LegendaryBreeding
    def self.on?
      return $PokemonSystem && $PokemonSystem.kif_legendarybreed.to_i == 1
    end

    def self.legendary_species?(sp)
      return defined?(LEGENDARIES_LIST) && LEGENDARIES_LIST.include?(sp)
    end

    def self.legendary?(pkmn)
      return false if !pkmn || pkmn.egg?
      sp = pkmn.species_data
      if sp.is_a?(GameData::FusedSpecies) && sp.head_pokemon && sp.body_pokemon
        return legendary_species?(sp.head_pokemon.species) || legendary_species?(sp.body_pokemon.species)
      end
      return legendary_species?(pkmn.species)
    end

    def self.ditto?(pkmn)
      return pkmn.species == :DITTO || (pbIsDitto?(pkmn) rescue false)
    end

    # Can this Pokémon breed at all (ignoring its partner)?
    def self.can_breed?(pkmn)
      return false if pkmn.shadowPokemon?
      return true if legendary?(pkmn)
      groups = Array(pkmn.species_data.egg_groups)
      return !groups.include?(:Undiscovered)
    end

    def self.custom_odds?
      return $PokemonSystem && $PokemonSystem.kif_fusioneggs.to_i == 1
    end

    def self.parts(pkmn)
      sp = pkmn.species_data
      return [sp.head_pokemon.species, sp.body_pokemon.species] if sp.is_a?(GameData::FusedSpecies) && sp.head_pokemon && sp.body_pokemon
      return [pkmn.species]
    end

    def self.custom_egg(father, mother)
      egg = rand(100) < $PokemonSystem.kif_fusionegg_chance.to_i ? fusion_egg(father, mother) : nil
      return egg if egg
      pool = parts(mother.species == :DITTO ? father : mother).reject { |s| s == :DITTO }
      pool = parts(father).reject { |s| s == :DITTO } if pool.empty?
      return pool.sample || mother.species
    end

    # nil when the parents have only one species between them
    def self.fusion_egg(father, mother)
      other = father.species == :DITTO ? mother : (mother.species == :DITTO ? father : nil)
      return other.isFusion? ? other.species : nil if other   # the fusion as it is, as older versions gave
      fp = parts(father).reject { |s| s == :DITTO }
      mp = parts(mother).reject { |s| s == :DITTO }
      pairs = fp.product(mp).reject { |x, y| x == y }
      return nil if pairs.empty?
      x, y = pairs.sample
      return rand(2) == 0 ? fusionOf(x, y) : fusionOf(y, x)
    end

    # One species from a parent: a fusion gives its head or body
    def self.parent_species(pkmn)
      sp = pkmn.species_data
      if sp.is_a?(GameData::FusedSpecies) && sp.head_pokemon && sp.body_pokemon
        return [sp.head_pokemon.species, sp.body_pokemon.species].sample
      end
      return pkmn.species
    end
  end
end

alias kif_legend_pbDayCareGetCompat pbDayCareGetCompat unless defined?(kif_legend_pbDayCareGetCompat)

def pbDayCareGetCompat
  return kif_legend_pbDayCareGetCompat unless KIF::LegendaryBreeding.on? && pbDayCareDeposited == 2
  pkmn1 = $PokemonGlobal.daycare[0][0]
  pkmn2 = $PokemonGlobal.daycare[1][0]
  lb = KIF::LegendaryBreeding
  return kif_legend_pbDayCareGetCompat unless lb.legendary?(pkmn1) || lb.legendary?(pkmn2)
  return 0 unless lb.can_breed?(pkmn1) && lb.can_breed?(pkmn2)
  ret = 1
  ret += 1 if pkmn1.species == pkmn2.species
  ret += 1 if pkmn1.owner.id != pkmn2.owner.id
  return ret
end

alias kif_legend_determineDayCareEggSpecies determineDayCareEggSpecies unless defined?(kif_legend_determineDayCareEggSpecies)

def determineDayCareEggSpecies(maleParent, femaleParent)
  lb = KIF::LegendaryBreeding
  return lb.custom_egg(maleParent, femaleParent) if lb.custom_odds?
  unless lb.on? && (lb.legendary?(maleParent) || lb.legendary?(femaleParent))
    return kif_legend_determineDayCareEggSpecies(maleParent, femaleParent)
  end
  return lb.parent_species(femaleParent) if lb.ditto?(maleParent)
  return lb.parent_species(maleParent) if lb.ditto?(femaleParent)
  a = lb.parent_species(maleParent)
  b = lb.parent_species(femaleParent)
  return a if a == b
  case rand(4)
  when 0 then return a
  when 1 then return b
  when 2 then return fusionOf(a, b)
  else        return fusionOf(b, a)
  end
end
