#===============================================================================
# F-POKE-02 – Item effect changes
# Source: KIF 0.20.7
#   052_AddOns/New Items effects.rb:1596-1599 Unfuse Traded (unfusetraded)
#   052_AddOns/New Items effects.rb:1133-1170 Transgender Stone (any gender)
#   052_AddOns/New Items effects.rb:1344-1353, :1371-1386, :1393-1396
#                                             Devolution Spray (pbForceDevo)
#   052_AddOns/New Balls.rb:64-68             Perfect Ball: two different IVs
#   052_AddOns/BattleLounge.rb:98-100         Rare Candy in the "multi" prizes
#   016_UI/015_UI_Options.rb:2298-2303        "Unfuse Traded" (default Off)
#
# 6.8.2 adaptations:
#   * Unfuse Traded: 6.8.2 checks pokemon.foreign?($Trainer) in
#     pokemonCanBeUnfused (Unfusing.rb:179) and unfusePokemonLegacy
#     (New Items effects.rb:1789). With the option On, foreign? answers false
#     only inside those two checks.
#   * Transgender Stone: KIF's 4th gender ("pizza") belongs to the KIF gender
#     feature; the stone ignores it until that is ported.
#   * Devolution Spray respects Evolution Lock (KIF did too).
#===============================================================================
KIF::Options.define(:unfusetraded, 0, :save)

KIF::Options.add(:battles, :save) {
  EnumOption.new(_INTL("Unfuse Traded"), [_INTL("Off"), _INTL("On")],
                 proc { $PokemonSystem.unfusetraded },
                 proc { |value| $PokemonSystem.unfusetraded = value },
                 [_INTL("You cannot unfuse traded Pokémon."),
                  _INTL("You can unfuse traded Pokémon.")])
}

#-------------------------------------------------------------------------------
# Unfuse Traded
#-------------------------------------------------------------------------------
module KIF
  @unfuse_check = false
  class << self
    attr_accessor :unfuse_check
  end

  def self.during_unfuse_check
    old = @unfuse_check
    @unfuse_check = true
    begin
      return yield
    ensure
      @unfuse_check = old
    end
  end
end

class Pokemon
  alias kif_items_foreign? foreign? unless method_defined?(:kif_items_foreign?)

  def foreign?(trainer)
    return false if KIF.unfuse_check && $PokemonSystem && $PokemonSystem.unfusetraded == 1
    return kif_items_foreign?(trainer)
  end
end

alias kif_items_pokemonCanBeUnfused pokemonCanBeUnfused unless defined?(kif_items_pokemonCanBeUnfused)

def pokemonCanBeUnfused(pokemon, scene)
  return KIF.during_unfuse_check { kif_items_pokemonCanBeUnfused(pokemon, scene) }
end

alias kif_items_unfusePokemonLegacy unfusePokemonLegacy unless defined?(kif_items_unfusePokemonLegacy)

def unfusePokemonLegacy(*args)
  return KIF.during_unfuse_check { kif_items_unfusePokemonLegacy(*args) }
end

#-------------------------------------------------------------------------------
# Transgender Stone: choose female / genderless / male
#-------------------------------------------------------------------------------
module KIF
  # 0 male, 1 female, 2 genderless (kept genderless by Head Legendary Breeding);
  # also used by F-UI-10 Shenanigans' stone
  def self.stone_gender(pokemon, g, scene)
    pokemon.instance_variable_set(:@gender, g)
    pokemon.instance_variable_set(:@kif_forced_genderless, g == 2)
    scene.pbRefresh
    scene.pbDisplay([_INTL("The Pokémon became male!"), _INTL("The Pokémon became female!"),
                     _INTL("The Pokémon became genderless!")][g])
  end
end

ItemHandlers::UseOnPokemon.add(:TRANSGENDERSTONE, proc { |item, pokemon, scene|
  commands = []
  cmdFemale = cmdGenderless = cmdMale = -1
  commands[cmdFemale = commands.length] = _INTL("Make female") if pokemon.gender != 1
  commands[cmdGenderless = commands.length] = _INTL("Make genderless") if pokemon.gender != 2
  commands[cmdMale = commands.length] = _INTL("Make male") if pokemon.gender != 0
  commands << _INTL("Cancel")
  choice = scene.pbShowCommands(_INTL("Transgender to which gender?"), commands)
  g = { cmdFemale => 1, cmdMale => 0, cmdGenderless => 2 }[choice]
  next false if g.nil? || choice < 0
  KIF.stone_gender(pokemon, g, scene)
  next true
})

#-------------------------------------------------------------------------------
# Devolution Spray
#-------------------------------------------------------------------------------
def getDevolvedSpecies(pokemon)
  return GameData::Species.get(pokemon.species).get_previous_species
end

# Fusions: when both head and body can devolve, ask which.
# Returns the new species, or nil if nothing can devolve / the player cancels.
def kif_devolution_target(pokemon, scene = nil)
  sp = pokemon.species_data
  unless sp.is_a?(GameData::FusedSpecies) && sp.head_pokemon && sp.body_pokemon
    target = getDevolvedSpecies(pokemon)
    return (target.nil? || target == pokemon.species) ? nil : target
  end
  head = sp.head_pokemon.species
  body = sp.body_pokemon.species
  head_prev = GameData::Species.get(head).get_previous_species
  body_prev = GameData::Species.get(body).get_previous_species
  options = []
  if head_prev && head_prev != head
    options << [_INTL("Head: {1} > {2}", GameData::Species.get(head).name, GameData::Species.get(head_prev).name),
                fusionOf(head_prev, body)]
  end
  if body_prev && body_prev != body
    options << [_INTL("Body: {1} > {2}", GameData::Species.get(body).name, GameData::Species.get(body_prev).name),
                fusionOf(head, body_prev)]
  end
  return nil if options.empty?
  return options[0][1] if options.length == 1
  labels = options.map { |o| o[0] } + [_INTL("Cancel")]
  text = _INTL("Devolve which part of {1}?", pokemon.name)
  if scene && scene.respond_to?(:pbShowCommands)
    choice = scene.pbShowCommands(text, labels)
  else
    choice = pbMessage(text, labels, labels.length)
  end
  return :cancel if choice.nil? || choice < 0 || choice >= options.length
  return options[choice][1]
end

def pbForceDevo(pokemon, scene = nil)
  return false if pokemon.respond_to?(:kif_evo_locked?) && pokemon.kif_evo_locked?
  evolution = kif_devolution_target(pokemon, scene)
  return nil if evolution == :cancel
  return false if evolution.nil? || evolution == pokemon.species
  old_species = pokemon.species
  # PIF's own scene even with EBDX battles on: EBDX's has no "reversing" mode
  evo = PokemonEvolutionScene.respond_to?(:ebdx_original_new) ? PokemonEvolutionScene.ebdx_original_new : PokemonEvolutionScene.new
  evo.pbStartScreen(pokemon, evolution)
  begin
    evo.pbEvolution(false, true)   # like PIF's DNA Reverser: can't be cancelled, no "evolved" after-effects
  ensure
    evo.pbEndScreen   # the scene is closed even when the evolution raises
  end
  return pokemon.species != old_species   # the Spray is only used up when something changed
end

ItemHandlers::UseOnPokemon.add(:DEVOLUTIONSPRAY, proc { |item, pokemon, scene|
  next false if pokemon.egg?
  result = pbForceDevo(pokemon, scene)
  next true if result
  scene.pbDisplay(_INTL("It won't have any effect.")) if result == false
  next false
})

#-------------------------------------------------------------------------------
# Perfect Ball: two *different* IVs become 31 (PIF could roll the same one
# twice, New Balls.rb:66-69)
#-------------------------------------------------------------------------------
BallHandlers::OnCatch.add(:PERFECTBALL, proc { |ball, battle, pokemon|
  perfects = [:ATTACK, :SPECIAL_ATTACK, :SPECIAL_DEFENSE, :SPEED, :DEFENSE, :HP].sample(2)
  pokemon.iv[perfects[0]] = 31
  pokemon.iv[perfects[1]] = 31
  pokemon.calc_stats
})

#-------------------------------------------------------------------------------
# Battle Lounge: Rare Candy can also be a multi-item prize
#-------------------------------------------------------------------------------
if defined?(GENERIC_PRIZES_MULTI) && GENERIC_PRIZES_MULTI.is_a?(Array) &&
   !GENERIC_PRIZES_MULTI.frozen? && !GENERIC_PRIZES_MULTI.include?(:RARECANDY)
  GENERIC_PRIZES_MULTI.push(:RARECANDY)
end

#-------------------------------------------------------------------------------
# Mist Stone: choose the evolution (port addition)
# 6.8.2 (New Items effects.rb:1559) picks a random one when there are several
# (Eevee, or a fusion whose head and body can both evolve). Now, like the
# Devolution Spray, the player chooses: "Head: Kabuto > Kabutops", "Body: ...",
# or the species name. One possible evolution: no question. Cancel keeps the
# stone. Evolution Lock still blocks it.
#-------------------------------------------------------------------------------
def kif_evo_choice_label(pokemon, target)
  cur = pokemon.species_data
  new = GameData::Species.get(target)
  if cur.is_a?(GameData::FusedSpecies) && new.is_a?(GameData::FusedSpecies) &&
     cur.head_pokemon && cur.body_pokemon && new.head_pokemon && new.body_pokemon
    if cur.head_pokemon.species != new.head_pokemon.species
      return _INTL("Head: {1} > {2}", cur.head_pokemon.name, new.head_pokemon.name)
    elsif cur.body_pokemon.species != new.body_pokemon.species
      return _INTL("Body: {1} > {2}", cur.body_pokemon.name, new.body_pokemon.name)
    end
  end
  return new.name
end

# Species to evolve into, :cancel, or nil (no evolution)
def kif_mist_stone_target(pokemon, scene = nil)
  targets = getEvolvedSpecies(pokemon).map { |e| (GameData::Species.get(e[0]).species rescue nil) }
  targets = targets.compact.uniq - [pokemon.species]
  return nil if targets.empty?
  return targets[0] if targets.length == 1
  labels = targets.map { |t| kif_evo_choice_label(pokemon, t) } + [_INTL("Cancel")]
  text = _INTL("Evolve {1} into which?", pokemon.name)
  if scene && scene.respond_to?(:pbShowCommands)
    choice = scene.pbShowCommands(text, labels)
  else
    choice = pbMessage(text, labels, labels.length)
  end
  return :cancel if choice.nil? || choice < 0 || choice >= targets.length
  return targets[choice]
end

ItemHandlers::UseOnPokemon.add(:MISTSTONE, proc { |item, pokemon, scene|
  next false if pokemon.egg?
  if pokemon.respond_to?(:kif_evo_locked?) && pokemon.kif_evo_locked?
    scene.pbDisplay(_INTL("It won't have any effect."))
    next false
  end
  target = kif_mist_stone_target(pokemon, scene)
  next false if target == :cancel
  if target.nil?
    scene.pbDisplay(_INTL("It won't have any effect."))
    next false
  end
  old_species = pokemon.species
  evo = PokemonEvolutionScene.new
  evo.pbStartScreen(pokemon, target)
  begin
    evo.pbEvolution
  ensure
    evo.pbEndScreen
  end
  scene.pbRefresh if scene.respond_to?(:pbRefresh)
  next pokemon.species != old_species   # cancelled with B: the stone is kept
})
