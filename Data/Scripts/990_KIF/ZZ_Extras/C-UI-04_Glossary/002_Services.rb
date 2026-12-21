#===============================================================================
# Glossary – services: where to have something done. Checked by hand against the
# maps; :at is [map, event, what that event's script has], and kit test 471
# fails when an update moves or changes one.
#   :price / :needs are read while the game runs: a price from the Kuray Shop,
#   a KIF module (or a block) that has to be on. :item (or what :at sells or
#   gives) can be randomized: the row says so instead.
#===============================================================================
module KIF
  module Glossary
    SERVICES = [
      { :id => :nature, :name => "Natures", :words => ["nature", "natures", "change nature", "mint", "mints", "psychiatrist"] , :rows => [
        { :head => "Pokémon Psychiatrist", :text => "Cinnabar Island, in a house. $3,000 for a random nature.", :at => [207, 1, "poke.setNature(rand("] },
        { :head => "Mint", :text => "Pause menu > Kuray Shop, {price}. Pick any nature.", :price => :MINT, :needs => %w[F-ITEM-01_KurayShop F-POKE-02_ItemEffects] },
        { :head => "Fusing", :text => "The fusion keeps one of its two parts' natures. You pick which." }] },
      { :id => :ability, :name => "Changing abilities", :words => ["change ability", "change abilities", "changing ability", "ability change"], :rows => [
        { :head => "Ability Capsule", :text => "Sold in a house in Crimson City. Switches to another normal ability.", :at => [168, 4, "pbPokemonMart([:ABILITYCAPSULE"] },
        { :head => "Secret Capsule", :text => "Sprout Tower item. Also offers hidden abilities.", :at => [539, 11, "pbItemBall(PBItems::SECRETCAPSULE"] },
        { :head => "Fusing", :text => "Pick the fusion's ability from its two parts' abilities." }] },
      { :id => :ivs, :name => "IVs", :words => ["iv", "ivs", "individual values", "check ivs"], :rows => [
        { :head => "IV check", :text => "Saffron City, machines in a house. $1,000 each time.", :at => [196, 4, "poke.iv[:HP]"] },
        { :head => "Max IVs Mode", :setting => "Max IVs Mode" },
        { :head => "Summary IVs/EVs", :setting => "Summary IVs/EVs" }] },
      { :id => :evs, :name => "EVs", :words => ["ev", "evs", "effort values", "reset evs", "lower evs"], :rows => [
        { :head => "EV-lowering berries", :text => "Kin Island, in a house. $750 each.", :at => [626, 7, "pbPokemonMart([:POMEGBERRY"] },
        { :head => "EV Allocation", :setting => "EV Allocation" },
        { :head => "EVs Train Mode", :setting => "EVs Train Mode" },
        { :head => "No-EVs Mode", :setting => "No-EVs Mode" }] },
      { :id => :relearn, :name => "Move Relearner", :words => ["relearn", "relearner", "remember moves", "move teacher", "move reminder", "old moves"], :rows => [
        { :head => "Trade Center", :text => "Through a door in most Pokémon Centers. $1,000 a move.", :at => [129, 12, "can_relearn_move?"] },
        { :head => "Pokémon League", :text => "Indigo Plateau. $2,000 a move.", :at => [314, 12, "can_relearn_move?"] },
        { :head => "Knot Island", :text => "In a house. $1,000 a move.", :at => [765, 6, "can_relearn_move?"] }] },
      { :id => :eggmoves, :name => "Egg moves", :words => ["egg move", "egg moves", "egg move teacher", "egg move tutor"], :rows => [
        { :head => "Egg Move Teacher", :text => "Battle Factory, Prize Exchange. 3 Battle Tokens a move.", :at => [786, 1, "has_egg_move?"] },
        { :head => "Egg Moves", :setting => "Egg Moves" }] },
      { :id => :deleter, :name => "Move Deleter", :words => ["forget move", "forget moves", "delete move", "delete moves", "forget a move"], :rows => [
        { :head => "Move Deleter", :text => "Vermillion City, in a house. Free.", :at => [37, 6, "forget_move_at_index"] }] },
      { :id => :nickname, :name => "Nicknames", :words => ["nickname", "rename", "rename pokemon", "name rater"], :rows => [
        { :head => "Party menu", :text => "Pick the Pokémon, then Nickname. The PC has it too." },
        { :head => "Name Rater", :text => "Lavender Town, Nicknaming Club. Rates nicknames.", :at => [421, 1, "PBSpecies.getName"] }] },
      { :id => :daycare, :name => "Day Care", :words => ["daycare", "breed", "breeding", "eggs"], :rows => [
        { :head => "Day Care", :text => "Route 5. Leave two Pokémon; the man outside has the Egg.", :at => [13, 2, "pbDayCareDeposit"] },
        { :head => "Head Legendary Breeding", :setting => "Head Legendary Breeding" },
        { :head => "Fusion Egg Odds", :setting => "Fusion Egg Odds" }] },
      { :id => :fossils, :name => "Fossils", :words => ["fossil", "revive fossil", "old amber lab"], :rows => [
        { :head => "Cinnabar Lab", :text => "Cinnabar Island. Every fossil, Old Amber too. Free.", :at => [209, 1, "pbConvertItemToPokemon"] },
        { :head => "Pewter City Museum", :text => "Every fossil but Old Amber. Takes some time.", :at => [381, 1, "pbConvertItemToPokemon"] }] },
      { :id => :hiddenpower, :name => "Hidden Power type", :words => ["hidden power type", "change hidden power"], :rows => [
        { :head => "Hidden Chamber", :text => "Ruins of Alph. Teaches Hidden Power of the room's type.", :at => [677, 1, "poke.hiddenPower = pbGet(219)"] }] },
      { :id => :happiness, :name => "Friendship", :words => ["happiness", "friendship check"], :rows => [
        { :head => "Friendship check", :text => "Cerulean City, in a house. Reads your first Pokémon.", :at => [389, 3, "h=poke.happiness"] }] },
      { :id => :wondertrade, :name => "Wonder Trade", :words => ["wondertrade", "wonder trades"], :rows => [
        { :head => "Azalea Town", :text => "Pokémon Center. Each badge allows more trades.", :at => [339, 6, "pbWonderTrade(1"] },
        { :head => "Trade Center", :text => "Through a door in most Pokémon Centers. Online, uses tickets.", :at => [129, 9, "OnlineWondertrade"] }] },
      { :id => :fusing, :name => "Fusing and unfusing", :words => ["fuse", "fusing", "unfuse", "unfusing", "splicers", "swap head and body"], :rows => [
        { :head => "DNA Splicers", :text => "Sold in Poké Marts. Use from the Bag, or Fuse in the PC.", :item => [:DNASPLICERS, "shop"] },
        { :head => "Unfuse", :text => "Party or PC: pick the fusion, then Unfuse." },
        { :head => "DNA Reverser", :text => "Swaps head and body. Silph Co. sells it after Giovanni leaves.", :at => [121, 16, "setPrice(:DNAREVERSER"] }] },
      { :id => :expshare, :name => "Sharing EXP", :words => ["share exp", "exp all", "expall", "sharing exp"], :rows => [
        { :head => "Exp. Share", :text => "Cerulean City Pokémon Center. Fuse 5 times first.", :at => [80, 3, "pbReceiveItem(:EXPSHARE"] },
        { :head => "Exp. All", :text => "Gate between Fuchsia City and Route 15. Fuse 20 kinds first.", :at => [213, 5, "pbReceiveItem(:EXPALL"] },
        { :head => "ExpAll Redistribution", :setting => "ExpAll Redistribution" }] },
      { :id => :gender, :name => "Changing gender", :words => ["gender", "change gender"], :rows => [
        { :head => "Transgender Stone", :text => "Pause menu > Kuray Shop, {price}.", :price => :TRANSGENDERSTONE, :needs => %w[F-ITEM-01_KurayShop] }] },
      { :id => :damage, :name => "Seeing damage", :words => ["damage", "damage values", "damage numbers", "see damage"], :rows => [
        { :head => "Battle Info", :text => "In battle, press {ACTION}: stats, effects and a log of the battle." },
        { :head => "Move Effectiveness", :setting => "Move Effectiveness" }] }
    ].freeze

    # what players call a setting
    SETTING_WORDS = {
      "Battle Style" => ["set style", "shift style", "set mode"],
      "Move Effectiveness" => ["super effective", "effectiveness"],
      "Your Pokémon in gyms" => ["6 pokemon gym", "gym team size", "full team gym", "6 vs gym"],
      "Big Pokémon Icons" => ["party icons", "big icons"],
      "Auto-Battle" => ["fights by itself", "autobattle"],
      "EBDX Battles" => ["new battle ui", "new battle menu", "old battle ui", "old battle menu", "battle ui"],
      "Show Lv. in BSM" => ["bsm"]
    }.freeze

    # [item, how it's had] of a row, or nil
    def self.service_item(r)
      return r[:item] if r[:item]
      return nil unless r[:at] && r[:at][2] =~ /(ItemBall|ReceiveItem|PokemonMart|setPrice)\(\[?(?::|PBItems::)(\w+)/
      return [$2.to_sym, { "ItemBall" => "found", "ReceiveItem" => "given" }[$1] || "shop"]
    end

    def self.service(id)
      return { :id => id, :words => [], :rows => [{ :head => "Not in this game", :text => "" }] } if id.is_a?(Array)
      return SERVICES.find { |s| s[:id] == id }
    end
  end
end
