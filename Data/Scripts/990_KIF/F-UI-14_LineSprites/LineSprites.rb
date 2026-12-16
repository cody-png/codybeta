#===============================================================================
# F-UI-14 – Evolution line sprites (new in KIF, player request, 2026-10-26)
# Not in KIF 0.20.7 or PIF 6.8.2.
#
# Summary > Pokédex > Sprites lists the Pokémon's own sprites only. Here a
# fusion also lists the sprites of every head x body pair of its two
# evolution lines, in both orders (B6H9 also gets B9H6, B4H7, B7H4...).
# An unfused Pokémon keeps its own sprites only.
# A Pokémon fused with itself also lists its unfused sprites (player request, 2026-12-15).
# Picking one sets only that Pokémon's pif_sprite: PIF's swap would also set the whole
# species' sprite (alt_sprite_substitutions) to the other species' sprite, so
# that entry is put back. PIF already draws a pif_sprite of another species everywhere
# (it does so for its shared-sprite species).
#   Random Sprites Off: PIF draws one sprite per species and ignores
#   pif_sprite. A pick made here marks the Pokémon (kif_ls_pick) and PIF's
#   lookup then uses its pif_sprite as if Random Sprites were On, for that
#   Pokémon only. Picking the species' own sprite keeps PIF's behaviour (the
#   species-wide sprite, no mark); that and any other change of pif_sprite
#   (evolving...) clears the mark. The blacklist (Down) is On only.
#   The main Pokédex and the catch prompt (a species is passed) are unchanged.
#   Evolving still picks a new sprite of the new species (PIF).
# A label over the sprites names the group (This fusion, Swapped, Evolution
# line). Only the look changes. When the species changes (unfuse, reverse,
# fuse) a pick that isn't one of the new species' is dropped.
# Evolution Sprites (default Hidden, they spoil what a fusion becomes): Hidden
# lists this fusion and Swapped only. A pick already made stays.
#===============================================================================
KIF::Options.define(:kif_line_sprites, 0, :global)

KIF::Options.add(:others, :global) {
  EnumOption.new(_INTL("Evolution Sprites"), [_INTL("Hidden"), _INTL("Shown")],
                 proc { $PokemonSystem.kif_line_sprites },
                 proc { |value| $PokemonSystem.kif_line_sprites = value },
                 [_INTL("A fusion's sprite list has only its own and swapped sprites."),
                  _INTL("A fusion's sprite list also has its evolution lines' sprites.")])
}

module KIF
  module LineSprites
    # ancestors, the species, then what it evolves into (its own branch only)
    def self.line(sp)
      data = GameData::Species.get(sp)
      ret = [data.species]
      cur = data
      10.times do
        prev = cur.get_previous_species
        break if prev == cur.species
        ret.unshift(prev)
        cur = GameData::Species.get(prev)
      end
      return (ret + data.get_family_evolutions.map { |e| e[1] }).uniq
    end

    def self.nums(dex)
      line(GameData::Species.get(dex).species).map { |s| GameData::Species.get(s).id_number }
    end

    # the other species whose sprites this Pokémon (or species) may use, in
    # list order: swapped, then the lines' fusions (both orders); none unfused
    def self.others(pkmn, line = true)
      sp = pkmn.is_a?(Pokemon) ? pkmn.species : GameData::Species.get(pkmn).species
      dex = GameData::Species.get(sp).id_number
      return [] unless isFusion(dex)   # an unfused or triple Pokémon: its own sprites only
      body = getBodyID(sp)
      head = getHeadID(sp, body)
      pairs = line ? nums(body).product(nums(head)) : []
      ret = ([[head, body]] + pairs + pairs.map(&:reverse)).map { |b, h| getFusedPokemonIdFromDexNum(b, h) }
      ret << GameData::Species.get(head).species if head == body   # fused with itself: its unfused sprites too
      return ret.uniq - [sp]
    end

    # the label of a listed sprite's group (only fusions list other species)
    def self.group(pkmn, sp)
      own = pkmn.species
      return _INTL("Unfused") if sp != own && !isFusion(GameData::Species.get(sp).id_number)
      return _INTL("Swapped") if sp != own && sp == GameData::Species.get(reverseFusionSpecies(own)).species
      return _INTL("Evolution line") if sp != own && others(pkmn).include?(sp)
      return _INTL("This fusion")
    end

    # Random Sprites Off: a Pokémon whose sprite was picked here is drawn as with On
    def self.as_picked(pkmn)
      return yield if $PokemonSystem.random_sprites || !(pkmn.is_a?(Pokemon) && pkmn.kif_ls_pick && pkmn.pif_sprite)
      begin
        $PokemonSystem.random_sprites = true
        return yield
      ensure
        $PokemonSystem.random_sprites = false
      end
    end
  end
end

class Pokemon
  attr_accessor :kif_ls_pick   # pif_sprite was picked on the Sprites page

  alias kif_ls_pif_sprite_set pif_sprite= unless method_defined?(:kif_ls_pif_sprite_set) || private_method_defined?(:kif_ls_pif_sprite_set)

  def pif_sprite=(value)
    @kif_ls_pick = nil
    return kif_ls_pif_sprite_set(value)
  end

  alias kif_ls_species_set species= unless method_defined?(:kif_ls_species_set) || private_method_defined?(:kif_ls_species_set)

  # a pick of another species stays only while it is one the new species may use
  def species=(species_id)
    old = @species
    ret = kif_ls_species_set(species_id)
    ps = @pif_sprite
    if ps && old != @species && ps.species != @species
      @pif_sprite = @kif_ls_pick = nil unless (KIF::LineSprites.others(@species).include?(ps.species) rescue false)
    end
    return ret
  end
end

module GameData
  class Species
    class << self
      alias kif_ls_front_sprite_bitmap_pokemon front_sprite_bitmap_pokemon unless method_defined?(:kif_ls_front_sprite_bitmap_pokemon) || private_method_defined?(:kif_ls_front_sprite_bitmap_pokemon)

      # every Pokémon sprite (summary, party, PC, battle front/back, EBDX) comes through here
      def front_sprite_bitmap_pokemon(pokemon)
        return KIF::LineSprites.as_picked(pokemon) { kif_ls_front_sprite_bitmap_pokemon(pokemon) }
      end
    end
  end
end

class PokemonPokedexInfo_Scene
  alias kif_ls_pbGetAvailableForms pbGetAvailableForms unless method_defined?(:kif_ls_pbGetAvailableForms) || private_method_defined?(:kif_ls_pbGetAvailableForms)

  def pbGetAvailableForms(species = nil)
    ret = kif_ls_pbGetAvailableForms(species)
    return ret unless species.nil? && @pokemon && !@pokemon.egg?
    begin
      KIF::LineSprites.others(@pokemon, $PokemonSystem.kif_line_sprites.to_i == 1).each { |sp| ret += kif_ls_pbGetAvailableForms(sp) }
      ret = ret.uniq { |s| [s.species, s.alt_letter] }
    rescue StandardError => e
      KIF.log("Line sprites: #{e.class}: #{e.message}")
    end
    return ret
  end

  alias kif_ls_set_displayed_to_current_alt set_displayed_to_current_alt unless method_defined?(:kif_ls_set_displayed_to_current_alt) || private_method_defined?(:kif_ls_set_displayed_to_current_alt)

  # PIF matches the letter only: with line-mates listed, also match the species
  def set_displayed_to_current_alt(alts)
    cur = @pokemon && @pokemon.pif_sprite
    i = cur && alts.index { |s| s.species == cur.species && s.alt_letter == cur.alt_letter }
    return @selected_index = @selected_index + i if i
    return kif_ls_set_displayed_to_current_alt(alts)
  end

  alias kif_ls_pbChooseAlt pbChooseAlt unless method_defined?(:kif_ls_pbChooseAlt) || private_method_defined?(:kif_ls_pbChooseAlt)

  # Blacklist mode (Down on the Sprites page) sets which sprites the species
  # gets at random, by letter: it lists PIF's own sprites only (Up from there
  # picks from those too, until the page is opened again)
  def pbChooseAlt(*args)
    full = @available
    mates = (@selecting_blacklist && @pokemon && full) ? KIF::LineSprites.others(@pokemon) : []
    own = full.reject { |s| mates.include?(s.species) } unless mates.empty?
    return kif_ls_pbChooseAlt(*args) if own.nil? || own.empty? || own.length == full.length
    sel = full[@selected_index]
    begin
      @available = own
      @selected_index = own.index { |s| s.equal?(sel) } || 0
      update_displayed
      return kif_ls_pbChooseAlt(*args)
    ensure
      sel = @available[@selected_index]
      @available = full
      @selected_index = full.index { |s| s.equal?(sel) } || 0
      update_displayed
    end
  end

  alias kif_ls_swap_main_sprite swap_main_sprite unless method_defined?(:kif_ls_swap_main_sprite) || private_method_defined?(:kif_ls_swap_main_sprite)

  def swap_main_sprite(*args)
    pick = @selected_pif_sprite
    unless @pokemon && pick && KIF::LineSprites.others(@pokemon).include?(pick.species)
      return kif_ls_swap_main_sprite(*args)
    end
    subs = $PokemonSystem.alt_sprite_substitutions
    id = get_substitution_id(dexNum(@species))
    had = subs.has_key?(id)
    old = subs[id]
    ret = kif_ls_swap_main_sprite(*args)
    had ? subs[id] = old : subs.delete(id)   # a line-mate's sprite is for this Pokemon only
    @pokemon.kif_ls_pick = true unless $PokemonSystem.random_sprites   # Off: drawn for this Pokemon only
    return ret
  end

  alias kif_ls_is_main_sprite is_main_sprite unless method_defined?(:kif_ls_is_main_sprite) || private_method_defined?(:kif_ls_is_main_sprite)

  def is_main_sprite(*args)
    return KIF::LineSprites.as_picked(@pokemon) { kif_ls_is_main_sprite(*args) }
  end
end

class PokemonPokedexInfo_Scene
  alias kif_ls_update_displayed update_displayed unless method_defined?(:kif_ls_update_displayed) || private_method_defined?(:kif_ls_update_displayed)

  # names the selected sprite's group over it (Summary, with other species listed)
  def update_displayed(*args)
    ret = kif_ls_update_displayed(*args)
    begin
      ov = @creditsOverlay
      sel = @available && @available[@selected_index]
      return ret unless @pokemon && sel && ov && !ov.disposed?
      return ret if @available.all? { |s| s.species == @pokemon.species }
      ov.fill_rect(140, 36, 232, 56, Color.new(0, 0, 0, 0))
      pbDrawTextPositions(ov, [[KIF::LineSprites.group(@pokemon, sel.species), Settings::SCREEN_WIDTH / 2, 50, 2,
                                Color.new(88, 88, 80), Color.new(168, 184, 184)]])
    rescue StandardError => e
      KIF.log("Line sprites: #{e.class}: #{e.message}")
    end
    return ret
  end
end
