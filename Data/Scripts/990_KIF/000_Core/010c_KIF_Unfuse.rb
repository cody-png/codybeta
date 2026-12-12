# Before the module snapshot so Nuzlocke, Unobtainable and item hooks
# still wrap the same entry points. The two originals are live objects:
# unfuseCore returns the held item and grants experience immediately.
KIF.guard_base("052_InfiniteFusion/Fusion/Fusing_Unfusing/Unfusing.rb", 1780065581, "pbUnfuse, unfusePokemonFromParty, unfusePokemonFromPC")
KIF.guard_base("052_InfiniteFusion/Gameplay/Items/New Items effects.rb", 17645813, "unfusePokemonLegacy")

module KIF
  module Unfuse
    # A shared Transfer Box write also saves the game. Never use it as
    # scratch space for one half of an unfinished operation.
    def self.free_cell
      storage = $PokemonStorage
      ([storage.currentBox] + (0...storage.maxBoxes).to_a).uniq.each do |box|
        next if box < 0 || box >= storage.maxBoxes
        next if storage[box].is_a?(StorageTransferBox) && storage[box].can_use_transfer_box?
        storage.maxPokemon(box).times { |i| return [box, i] if storage[box, i].nil? }
      end
      nil
    end

    def self.no_room(scene)
      scene.pbDisplay(_INTL("Please make room in a regular PC box before unfusing."))
      false
    end

    def self.split(pokemon, scene, pos, from_pc)
      box, index = pos
      party = box == -1
      return false unless $PokemonStorage[box, index].equal?(pokemon)
      return no_room(scene) if !party && $PokemonStorage[box].is_a?(StorageTransferBox) && $PokemonStorage[box].can_use_transfer_box?
      return false unless pokemonCanBeUnfused(pokemon, scene)
      return false unless pbConfirmMessage(_INTL("Should {1} be unfused?", pokemon.name))

      keep_body = release = false
      if party && $Trainer.party_full? && !from_pc
        release = isOnPinkanIsland()
        question = release ? _INTL("Select a Pokémon to keep in your party. The other will be released.") :
                             _INTL("Select a Pokémon to keep in your party.")
        # unfuseCore applies evolutions after this choice. Preview the
        # current species without changing the originals on cancellation.
        data = pokemon.species_data
        head = pokemon.original_head.nicknamed? ? pokemon.original_head.name : data.head_pokemon.name
        body = pokemon.original_body.nicknamed? ? pokemon.original_body.name : data.body_pokemon.name
        if head == body
          head = _INTL("{1} (Head)", head)
          body = _INTL("{1} (Body)", body)
        end
        choice = pbMessage(question, [head, body, _INTL("Cancel")], 3)
        return false unless choice == 0 || choice == 1
        keep_body = choice == 1
      end

      # Reserve both locations before the first mutation to Pokémon, bag
      # or Pokédex. The source slot holds one half, so only one more is needed.
      second = nil
      unless release
        second = party && !$Trainer.party_full? ? [-1, $Trainer.party.length] : free_cell
        return no_room(scene) unless second
      end
      first_part, second_part = pokemon.original_head, pokemon.original_body
      first_part, second_part = second_part, first_part if keep_body
      placed = false
      begin
        if second
          $PokemonStorage[*second] = second_part
          return no_room(scene) unless $PokemonStorage[*second].equal?(second_part)
        end
        $PokemonStorage[box, index] = first_part
        return no_room(scene) unless $PokemonStorage[box, index].equal?(first_part)
        unfuseCore(pokemon)
        placed = true
      ensure
        unless placed
          $PokemonStorage[box, index] = pokemon if $PokemonStorage[box, index].equal?(first_part)
          if second && $PokemonStorage[*second].equal?(second_part)
            if second[0] == -1
              $Trainer.party.delete_at(second[1])
            else
              $PokemonStorage[*second] = nil
            end
          end
        end
      end
      if second && second[0] == -1
        $Trainer.pokedex.register(second_part)
        second_part.record_first_moves
      end
      pbSEPlay("Minimize")
      pbMessage(_INTL("Unfusing...\\....\\....\\....\\wtnp[5]"))
      pbSEPlay("Voltorb Flip Point")
      scene.pbHardRefresh unless from_pc
      pbMessage(_INTL("Your Pokémon were successfully unfused!"))
      true
    end
  end
end

def pbUnfuse(pokemon, scene, partyPosition = nil, pcPosition = nil)
  if pokemon.original_body && pokemon.original_head
    result = KIF::Unfuse.split(pokemon, scene, pcPosition || [-1, partyPosition], !pcPosition.nil?)
  else
    result = unfusePokemonLegacy(pokemon, scene, false, pcPosition)
  end
  return false unless result
  $PokemonTemp.unfuse_count_today = $PokemonTemp.unfuse_count_today.to_i + 1
  checkUnfuseChallenges(pokemon)
  true
end

# Wild / legacy fusions have no stored originals. Keep PIF's generation
# rules, but ask before changing the fusion and reserve the second cell.
def unfusePokemonLegacy(pokemon, scene, supersplicers, pcPosition = nil)
  if pokemon.species_data.id_number > (NB_POKEMON * NB_POKEMON) + NB_POKEMON # triple fusion
    scene.pbDisplay(_INTL("{1} cannot be unfused.", pokemon.name))
    return false
  end
  if pokemon.owner.name == "RENTAL"
    scene.pbDisplay(_INTL("You cannot unfuse a rental pokémon!"))
    return
  end

  bodyPoke = getBasePokemonID(pokemon.species_data.id_number, true)
  headPoke = getBasePokemonID(pokemon.species_data.id_number, false)

  if pokemon.foreign?($Trainer) # && !canunfuse
    scene.pbDisplay(_INTL("You can't unfuse a Pokémon obtained in a trade!"))
    return false
  else
    if Kernel.pbConfirmMessageSerious(_INTL("Should {1} be unfused?", pokemon.name))
      keepInParty = 0
      if $Trainer.party.length >= 6 && !pcPosition

        message = _INTL("Your party is full! Keep which Pokémon in party?")
        message = _INTL("Your party is full! Keep which Pokémon in party? The other will be released.") if isOnPinkanIsland()
        scene.pbDisplay(_INTL(message))
        selectPokemonMessage = _INTL("Select a Pokémon to keep in your party.")
        selectPokemonMessage = _INTL("Select a Pokémon to keep in your party. The other will be released") if isOnPinkanIsland()
        choice = Kernel.pbMessage(selectPokemonMessage, ["#{PBSpecies.getName(bodyPoke)}", "#{PBSpecies.getName(headPoke)}", _INTL("Cancel")], 3)
        unless choice == 0 || choice == 1
          return false
        else
          keepInParty = choice
        end
      end

      release = !pcPosition && $Trainer.party_full? && isOnPinkanIsland()
      if pcPosition && pcPosition[0] >= 0
        box = $PokemonStorage[pcPosition[0]]
        return KIF::Unfuse.no_room(scene) if box.is_a?(StorageTransferBox) && box.can_use_transfer_box?
      end
      if !release && (pcPosition || $Trainer.party_full?)
        cell = KIF::Unfuse.free_cell
        return KIF::Unfuse.no_room(scene) unless cell
      end
      pbSEPlay("Minimize")
      pbMessage(_INTL("Unfusing...\\....\\....\\....\\wtnp[5]"))
      pbSEPlay("Voltorb Flip Point")

      if pokemon.exp_when_fused_head == nil || pokemon.exp_when_fused_body == nil
        new_level = calculateUnfuseLevelOldMethod(pokemon, supersplicers)
        body_level = new_level
        head_level = new_level
        poke1 = Pokemon.new(bodyPoke, body_level)
        poke2 = Pokemon.new(headPoke, head_level)
      else
        exp_body = pokemon.exp_when_fused_body + pokemon.exp_gained_since_fused
        exp_head = pokemon.exp_when_fused_head + pokemon.exp_gained_since_fused

        poke1 = Pokemon.new(bodyPoke, pokemon.level)
        poke2 = Pokemon.new(headPoke, pokemon.level)
        poke1.exp = exp_body
        poke2.exp = exp_head
      end
      if cell
        other = keepInParty == 1 ? poke1 : poke2
        $PokemonStorage[*cell] = other
        return KIF::Unfuse.no_room(scene) unless $PokemonStorage[*cell].equal?(other)
      end
      pokemon.spriteform_body = nil
      pokemon.spriteform_head = nil

      pokemon.exp_gained_since_fused = 0
      pokemon.exp_when_fused_head = nil
      pokemon.exp_when_fused_body = nil

      pokemon.pif_sprite = nil
      poke1.pif_sprite=nil
      poke2.pif_sprite = nil

      if pokemon.shiny?
        pokemon.shiny = false
        if pokemon.bodyShiny? && pokemon.headShiny?
          pokemon.shiny = true
          poke2.shiny = true
          pokemon.natural_shiny = true if pokemon.natural_shiny && !pokemon.debug_shiny
          poke2.natural_shiny = true if pokemon.natural_shiny && !pokemon.debug_shiny
        elsif pokemon.bodyShiny?
          pokemon.shiny = true
          poke2.shiny = false
          pokemon.natural_shiny = true if pokemon.natural_shiny && !pokemon.debug_shiny
        elsif pokemon.headShiny?
          poke2.shiny = true
          pokemon.shiny = false
          poke2.natural_shiny = true if pokemon.natural_shiny && !pokemon.debug_shiny
        else
          # shiny was obtained already fused
          if rand(2) == 0
            pokemon.shiny = true
            pokemon.natural_shiny = true if pokemon.natural_shiny && !pokemon.debug_shiny
          else
            poke2.shiny = true
            poke2.natural_shiny = true if pokemon.natural_shiny && !pokemon.debug_shiny
          end
        end
      end

      fused_pokemon_learned_moved = pokemon.learned_moves
      fused_pokemon_learned_moved = [] if !fused_pokemon_learned_moved
      pokemon.moves.each do |move|
        fused_pokemon_learned_moved << move.id unless fused_pokemon_learned_moved.include?(move.id)
      end
      fused_pokemon_learned_moved.each do |move|
        pokemon.add_learned_move(move)
        poke2.add_learned_move(move)
      end

      pokemon.ability_index = pokemon.body_original_ability_index if pokemon.body_original_ability_index
      poke2.ability_index = pokemon.head_original_ability_index if pokemon.head_original_ability_index

      pokemon.debug_shiny = true if pokemon.debug_shiny && pokemon.body_shiny
      poke2.debug_shiny = true if pokemon.debug_shiny && poke2.head_shiny

      pokemon.body_shiny = false
      pokemon.head_shiny = false

      if !pokemon.shiny?
        pokemon.debug_shiny = false
      end
      if !poke2.shiny?
        poke2.debug_shiny = false
      end

      if keepInParty == 1
        # Keep the generated head's attributes when it replaces the body.
        poke1, poke2 = poke2, poke1
        poke2.shiny = pokemon.shiny?
        poke2.natural_shiny = pokemon.natural_shiny
        poke2.debug_shiny = pokemon.debug_shiny
        poke2.ability_index = pokemon.ability_index
        fused_pokemon_learned_moved.each { |move| poke2.add_learned_move(move) }
        pokemon.shiny = poke1.shiny?
        pokemon.natural_shiny = poke1.natural_shiny
        pokemon.debug_shiny = poke1.debug_shiny
        pokemon.ability_index = poke1.ability_index
      end
      if release
        scene.pbDisplay(_INTL("{1} was released.", poke2.name))
      elsif cell
        scene.pbDisplay(_INTL("{1} was sent to the PC.", poke2.name)) unless pcPosition
      else
        Kernel.pbAddPokemonSilent(poke2, poke2.level)
      end

      # Record both species only after placement.
      $Trainer.pokedex.set_seen(poke1.species)
      $Trainer.pokedex.set_owned(poke1.species)
      $Trainer.pokedex.set_seen(poke2.species)
      $Trainer.pokedex.set_owned(poke2.species)

      pokemon.species = poke1.species
      pokemon.level = poke1.level
      pokemon.name = poke1.name
      pokemon.moves = poke1.moves
      pokemon.obtain_method = 0
      poke1.obtain_method = 0

      scene.pbHardRefresh
      pbMessage(_INTL("Your Pokémon were successfully unfused!"))
      return true
    end
  end
end
