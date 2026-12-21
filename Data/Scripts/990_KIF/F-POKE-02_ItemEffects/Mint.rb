#===============================================================================
# Mint (player request, 2026-12-21) – sold in the Kuray Shop. Used on a
# Pokémon it opens a list of the natures and sets the chosen one (the real
# nature, as the Cinnabar nature change does). Cancel keeps the Mint.
# PIF has no mint items; this is one item instead of the 25 of the main games.
#===============================================================================
module KIF
  module Mint
    NAME = "Mint"
    DESC = "Changes a Pokémon's nature to one you choose."
    NUMBER = 1999   # bag, PC and network keep items by symbol; the number only names it

    def self.register
      return if GameData::Item.exists?(:MINT)
      used = {}
      GameData::Item.each { |i| used[i.id_number] = true }
      num = NUMBER
      num += 1 while used[num]
      GameData::Item.register({
        :id => :MINT, :id_number => num, :name => NAME, :name_plural => NAME + "s",
        :pocket => 1, :price => 10000, :description => DESC,
        :field_use => 1, :battle_use => 0, :type => 0, :move => nil
      })
      item = GameData::Item.get(:MINT)
      # read by the Item#name/description override in F-ITEM-02_KurayEggs
      item.instance_variable_set(:@kif_name, NAME)
      item.instance_variable_set(:@kif_name_plural, NAME + "s")
      item.instance_variable_set(:@kif_description, DESC)
      MessageTypes.set(MessageTypes::Items, num, NAME)
      MessageTypes.set(MessageTypes::ItemPlurals, num, NAME + "s")
      MessageTypes.set(MessageTypes::ItemDescriptions, num, DESC)
      # bought, not found: item randomizers leave it out
      INVALID_ITEMS.push(:MINT) if defined?(INVALID_ITEMS) && !INVALID_ITEMS.include?(:MINT)
    end

    # the shop only sells it while this file's handler runs (module Pokémon & Fusion)
    def self.usable?
      return !defined?(KIF::Modules) || KIF::Modules.active?("F-POKE-02_ItemEffects")
    end

    def self.label(n)
      up = n.stat_changes.find { |_s, v| v > 0 }
      down = n.stat_changes.find { |_s, v| v < 0 }
      return n.name unless up && down
      return _INTL("{1} (+{2} -{3})", n.name,
                   GameData::Stat.get(up[0]).name_brief, GameData::Stat.get(down[0]).name_brief)
    end

    def self.use(pkmn, scene)
      if pkmn.egg?
        scene.pbDisplay(_INTL("It won't have any effect."))
        return false
      end
      current = pkmn.nature.id
      list = []
      GameData::Nature.each { |n| list << n unless n.id == current }
      cmd = scene.pbShowCommands(_INTL("Change {1}'s nature to which one?", pkmn.name),
                                 list.map { |n| label(n) } + [_INTL("Cancel")])
      return false if cmd.nil? || cmd < 0 || cmd >= list.length
      pkmn.nature = list[cmd].id                                  # recalculates unless a stat nature is set
      pkmn.nature_for_stats = nil if pkmn.nature_for_stats_id     # clearing it recalculates
      scene.pbHardRefresh if scene.respond_to?(:pbHardRefresh)
      scene.pbDisplay(_INTL("{1}'s nature changed to {2}!", pkmn.name, list[cmd].name))
      return true
    end
  end
end

KIF::DataLoad.after_load_all("Mint item") { KIF::Mint.register }

ItemHandlers::UseOnPokemon.add(:MINT, proc { |item, pkmn, scene|
  next KIF::Mint.use(pkmn, scene)
})
