# ruby Tools/kif_regression.rb (standalone only; synthetic data, no game,
# real save directory, network, or disk writes)
abort "Run standalone" unless $PROGRAM_NAME == __FILE__
ROOT = File.expand_path("../Data/Scripts", __dir__)
K = ROOT + "/990_KIF"
def check(value, label)
  raise label unless value
  $checks += 1
end
$checks = 0
def _INTL(text, *); text; end
def pbMessage(text, choices = nil, cancel = 0)
  $messages << text
  return unless choices
  $last_choices = choices
  $choice == :back ? cancel - 1 : $choice
end
def pbConfirmMessage(text); $messages << text; $confirm; end
def pbSEPlay(*); end
def echoln(*); end
def openUrlInBrowser(*); end
def checkUnfuseChallenges(*); end
def isOnPinkanIsland; $pinkan; end
module KIF
  def self.guard_base(*); end
  def self.log(*); end
  module Net
    TYPES, TYPE_MAX, TYPE_NODES = {}, {}, {}
    def self.log(*); end
  end
end
module Events
  def self.onMapUpdate; self; end
  def self.+(v); self; end
  def self.onMapUpdate=(v); end
end
$messages = []
$confirm = true
# Pull just one real method from a file whose other top-level code boots
# graphics or the game. Fail if a signature changes or a method is missing.
def excerpt(owner, file, name)
  path = File.join(ROOT, file)
  lines = File.readlines(path, encoding: 'UTF-8')
  i = lines.index { |l| l =~ /^\s*def #{Regexp.escape(name)}(?:\(|$)/ } or raise name
  ending = lines[i][/^\s*/] + 'end'
  j = (i+1...lines.size).find { |n| lines[n].chomp == ending } or raise name
  owner.module_eval(lines[i..j].join, path, i + 1)
end
module SaveData
  MANUAL_SLOTS = ["File A", "File B"]
  def self.valid?(v); !!v[:player]; end
  def self.read_from_file(path); $read = path; Marshal.load($imported); end
  def self.get_full_path(slot); slot; end
  def self.save_to_file(slot); $files[slot] = Marshal.dump({player: $Trainer}); end
end
module Game
  def self.backup_savefile(*); end
end
module Graphics
  def self.frame_reset; end
end
module Deprecation
  def self.warn_method(*); end
end
class PokemonLoadScreen
  def optionsMenu(*); $selection; end
  def formatSaveDate(s); s; end
  def load_save_file(path); try_load_backup(path); end
end
load K + '/SCOPE-02_PIFFixes/SaveRobustness.rb'
load K + '/ZZ_Extras/C-SYS-05_SaveFolder/SaveFolder.rb'
excerpt(Game, '052_InfiniteFusion/System/MultiSaves.rb', 'self.save')
excerpt(Object, '016_UI/014_UI_Save.rb', 'pbSave')
excerpt(Object, '052_InfiniteFusion/System/Autosave.rb', 'Kernel.Autosave')
excerpt(Object, '052_InfiniteFusion/System/Autosave.rb', 'Kernel.tryAutosave')
AUTOSAVE_ENABLED_SWITCH = 48
$game_switches = {48 => true}
$game_system = Struct.new(:save_count, :magic_number).new(0)
$data_system = $game_system
$PokemonGlobal = Struct.new(:safesave).new
Player = Struct.new(:save_slot, :last_time_saved, :party, :pokedex) do
  def party_full?; party.length >= 6; end
end
# Synthetic directory listing. Never open a real save.
module FakeDirectory
  def exist?(dir); dir == "fake/backups/File B" || super; end
  def children(dir)
    return super unless dir == "fake/backups/File B"
    %w[File_B_20261201000000_1st.rxdata File_B_20261203000000_new.rxdata File_B_20261202000000.rxdata].map { |s| s.sub('_',' ') }
  end
end
Dir.singleton_class.prepend(FakeDirectory)
screen = PokemonLoadScreen.new
$imported = Marshal.dump({player: Player.new("File A")})
$files = {"File A" => "keep", "File B" => $imported}
$selection = 2
$Trainer = screen.load_specific_backup('fake/File B.rxdata')[:player]
check($read.end_with?('_1st.rxdata'), "numbered milestone wrong position")
Kernel.tryAutosave
check($files['File A'] == "keep" && Marshal.load($files['File B'])[:player].save_slot == "File B", "auto saved wrong slot")
check(Marshal.load($imported)[:player].save_slot == "File A", "changed imported bytes")
check(screen.load_save_file('fake/File B.rxdata')[:player].save_slot == "File B" && $read.end_with?('_new.rxdata'), "fallback ordering or slot")
$selection = 3
check(screen.load_specific_backup('fake/File B.rxdata').nil?, "cancelled restore")
# Real trade bookkeeping with a stubbed save result and no connection.
load K + '/F-NET-01_Multiplayer/NetTrade.rb'
module KIF::Trade
  def self.save_game; $writes.shift; end
  def self.post(*msg); $sent << msg; end
  def self.fingerprint(p); p; end
end
trade = KIF::Trade
$sent = []
trade.st = {done: true, id: 7, theirs: :received}
trade.book[7] = [:pending, :given, nil, nil, 'peer', nil, Time.now.to_i]
$writes = [false, true]
trade.finish
check($writes.empty? && $sent == [['tr_done', {'id'=>7}]], "save retry must acknowledge once")
$sent.clear
$confirm = false
trade.st = {done: true, id: 8, theirs: :received}
trade.book[8] = [:pending, :given, nil, nil, 'peer', nil, Time.now.to_i]
trade.finish
2.times { trade.on_connect }
check($sent.empty? && $messages.last.include?("reconnect"), "failed save advertised")
$game_system.save_count += 1
2.times { trade.on_connect; trade.sync("0000000700000008", "peer") }
check(trade.book == {7=>:done, 8=>:done} && $sent.size == 2, "trade reconciliation")
$Trainer.save_slot = nil
trade.run
check($messages.last.include?("before trading"), "first save guard")

# Real PIF custom candidate loop and route builder with small typed tables.
NB_POKEMON = 4
SWITCH_LEGENDARY_MODE, SWITCH_RANDOM_WILD_EGG_GROUP, SWITCH_RANDOM_WILD_LEGENDARIES = 1, 2, 3
module Settings
  RIVAL_STARTER_PLACEHOLDER_SPECIES, ZAPMOLCUNO_NB = 99, 100
end
class Pokemon; end
module GameData
  Species = Struct.new(:species, :type1, :type2, :egg_groups) do
    def self.get(d); new(d, d.even? ? :FIRE : :WATER, nil, [d]); end
  end
end
def dexNum(d); d; end
def calcBaseStatsSum(d); 100; end
def is_legendary_num(d); false; end
def obtainRandomizedStarter(*); end
def getSpecies(d); GameData::Species.get(d); end
def Kernel.pbShuffleDex; end
def Kernel.randomizeWildPokemonByRoute(*args); randomizePokemonList(*args); end
module KIF::Rand
  DATA_KEYS, DATA_SETTINGS = [], []
  def self.dget(k); 2; end
  def self.data; @data ||= {}; end
  def self.species_banned?(d); d == 8; end
  def self.dynamic_species(*); end
  def self.reroll_tables(*args); randomizePokemonList(*args); end
  def self.radar_rare; end
  def self.trade_result; end
end
%w[legendaryOk legendaryOk_cached egg_group_ok_cached bstNotOk_cached getNewSpecies new_bst_cache new_egg_group_cache new_legendary_cache getNewCustomSpecies].each do |name|
  excerpt(Object, '025-Randomizer/randomizer gym leader edit.rb', name)
end
excerpt(Object, '025-Randomizer/randomizer - encounters.rb', 'randomizePokemonList')
load K + '/ZZ_Extras/C-RAND-01_Randomizer/021_RandMonotype.rb'
rows = Array.new(12) { [10, 1, 1, 3] }
pool = [5, 6, 7, 8].freeze
srand(7)
[false, true].each do |egg|
  $game_switches[SWITCH_RANDOM_WILD_EGG_GROUP] = egg
  args = [rows, 20, 20, true, pool]
  [Kernel.randomizeWildPokemonByRoute(*args), KIF::Rand.reroll_tables(*args)].each do |result|
    check(result.size == rows.size && result.all? { |r| r[1] == 6 }, "wrong monotype or banned custom")
  end
end
check(getNewCustomSpecies(1, [5], 20, false, true, false) == 5, "unrelated trainer restricted")
check(Kernel.randomizeWildPokemonByRoute(rows, 20, 20, true, [5]).all? { |r| [2,4].include?(r[1]) }, "empty custom fallback")

# Party, PC and Pinkan. Use the original unfuseCore and party splicer
# consumption code, with in-memory Pokémon and refusal-capable storage.
class Pokemon
  attr_accessor :original_head, :original_body, :item, :exp_gained_since_fused,
                :exp_gained_with_player, :exp, :evolve_from_party, :species, :name,
                :spriteform_body, :spriteform_head, :exp_when_fused_body, :exp_when_fused_head,
                :pif_sprite, :shiny, :natural_shiny, :debug_shiny, :head_shiny, :body_shiny,
                :ability_index, :head_original_ability_index, :body_original_ability_index,
                :level, :moves, :obtain_method
  def initialize(name, level = 10)
    @species = @name = name
    @level, @exp, @moves = level, 100, []
  end
  attr_writer :species_data
  def species_data; @species_data || Struct.new(:head_pokemon,:body_pokemon,:id_number).new(original_head, original_body, 6); end
  def nicknamed?; name != species; end
  def owner; self; end
  def foreign?(*); false; end
  def shiny?; shiny; end
  def headShiny?; head_shiny; end
  def bodyShiny?; body_shiny; end
  def learned_moves; []; end
  def calc_stats; end
  def record_first_moves; end
end
class StorageTransferBox < Array
  def can_use_transfer_box?; true; end
end
class Store
  attr_accessor :boxes, :refuse
  def currentBox; 0; end
  def maxBoxes; boxes.length; end
  def maxPokemon(i); boxes[i].size; end
  def [](b, i = nil)
    box = b == -1 ? $Trainer.party : boxes[b]
    i.nil? ? box : box[i]
  end
  def []=(b, i, p)
    self[b][i] = p unless refuse == [b,i]
  end
end
class Scene
  def pbDisplay(text); $messages << text; end
  def pbHardRefresh; end
end
class PartyScreen
  def initialize; @scene = Scene.new; end
  def selectSplicer; :DNASPLICERS; end
end
class Dex
  def set_owned(*); end
  def set_seen(*); end
  def register(*); end
end
class Bag < Hash
  def pbStoreItem(i,n); self[i] += n; end
  def pbDeleteItem(i,n); self[i] -= n; end
end
def pokemonCanBeUnfused(*); true; end
def getBasePokemonID(i, body); body ? 'body' : 'head'; end
def calculateUnfuseLevelOldMethod(*); 10; end
module PBSpecies
  def self.getName(s); s; end
end
def Kernel.pbConfirmMessageSerious(text); $confirm; end
def Kernel.pbMessage(*args); Object.new.send(:pbMessage, *args); end
excerpt(Object, '052_InfiniteFusion/Fusion/Fusing_Unfusing/Unfusing.rb', 'unfuseCore')
excerpt(PartyScreen, '016_UI/005_UI_Party.rb', 'unfuseFromParty')
load K + '/000_Core/010c_KIF_Unfuse.rb'
TempState = Struct.new(:unfuse_count_today)
def setup_party
  $PokemonBag = Bag.new(0)
  $PokemonBag[:DNASPLICERS] = 1
  $PokemonTemp = TempState.new(0)
  p = Pokemon.new('fusion')
  p.original_head, p.original_body = Pokemon.new('head'), Pokemon.new('body')
  p.exp_gained_since_fused, p.item = 25, :BERRY
  $Trainer = Player.new('File B', nil, [p] + Array.new(5) { Pokemon.new('other') }, Dex.new)
  $PokemonStorage = Store.new
  $PokemonStorage.boxes = [[nil], StorageTransferBox.new(1)]
  p
end
[false,true].each do |pinkan|
  $pinkan = pinkan
  [:no, :back, 2, 0, 1].each do |choice|
    $confirm, $choice = choice != :no, choice
    p = setup_party
    before = Marshal.dump([$Trainer, $PokemonBag, $PokemonStorage, $PokemonTemp])
    PartyScreen.new.unfuseFromParty(p,0)
    if [0,1].include?(choice)
      check($Trainer.party.first.name == %w[head body][choice], "party choice")
      check($PokemonStorage[0,0]&.name == (pinkan ? nil : %w[body head][choice]), "box choice")
      check($PokemonBag[:DNASPLICERS] == 0 && $PokemonBag[:BERRY] == 1 && $PokemonTemp.unfuse_count_today == 1, "charge")
      check(p.original_head.exp == 125 && p.original_body.exp == 125, "XP once")
    else
      check(before == Marshal.dump([$Trainer, $PokemonBag, $PokemonStorage, $PokemonTemp]), "cancel changed state")
    end
  end
end
# Pinkan releases the other half. Preview the species unfuseCore will
# produce without applying the evolution until after confirmation.
$pinkan, $confirm, $choice = true, true, :back
p = setup_party
p.original_body.name = "Buddy"
data = p.species_data
data.head_pokemon, data.body_pokemon = Pokemon.new("evolved head"), Pokemon.new("evolved body")
p.species_data = data
$last_choices = nil
PartyScreen.new.unfuseFromParty(p,0)
check($last_choices == ["evolved head", "Buddy", "Cancel"], "evolved species and nickname preview")
check(p.original_head.species == "head" && p.original_body.species == "body", "preview evolved originals")
p.original_body.name = "evolved head"
PartyScreen.new.unfuseFromParty(p,0)
check($last_choices[0].include?("(Head)") && $last_choices[1].include?("(Body)"), "identical names distinguished")
p.original_body.name = "body"
$choice = 1
PartyScreen.new.unfuseFromParty(p,0)
check($last_choices == ["evolved head", "evolved body", "Cancel"] &&
      $Trainer.party.first.species == "evolved body", "Pinkan kept advertised evolution")
$pinkan = false
[:full, :refuse_second, :refuse_first, :room].each do |condition|
  p = setup_party
  $PokemonStorage.boxes[0] = [p, condition == :full ? Pokemon.new("other") : nil]
  $PokemonStorage.refuse = [0,1] if condition == :refuse_second
  $PokemonStorage.refuse = [0,0] if condition == :refuse_first
  $Trainer.party.shift
  before = Marshal.dump([$Trainer, $PokemonBag, $PokemonStorage, $PokemonTemp])
  ok = pbUnfuse(p, Scene.new, nil, [0,0])
  if condition == :room
    check(ok && $PokemonStorage[0].map(&:name) == %w[head body], "PC with one extra slot")
  else
    check(!ok && before == Marshal.dump([$Trainer, $PokemonBag, $PokemonStorage, $PokemonTemp]), "PC rollback #{condition}")
  end
end
[:back,2,1].each do |choice|
  p = setup_party
  p.original_body = p.original_head = nil
  p.shiny = p.head_shiny = true
  $choice = choice
  before = Marshal.dump([$Trainer, $PokemonBag, $PokemonStorage, $PokemonTemp])
  PartyScreen.new.unfuseFromParty(p,0)
  if choice == 1
    check(p.shiny? && p.species == 'head' && $PokemonStorage[0,0].species == 'body', 'wild head shiny')
  else
    check(before == Marshal.dump([$Trainer, $PokemonBag, $PokemonStorage, $PokemonTemp]), "wild cancellation")
  end
end
p = setup_party
$Trainer.party.pop
check(pbUnfuse(p, Scene.new, 0) && $Trainer.party.length == 6 && $Trainer.party.last.name == "body", "party with room")
p = setup_party
$choice = 0
$PokemonStorage.boxes[0][0] = :occupied
before = Marshal.dump([$Trainer, $PokemonBag, $PokemonStorage, $PokemonTemp])
PartyScreen.new.unfuseFromParty(p,0)
check(before == Marshal.dump([$Trainer, $PokemonBag, $PokemonStorage, $PokemonTemp]), "full PC and shared box only")
$PokemonStorage.boxes[0][0] = nil
p.original_body = p.original_head = nil
$PokemonStorage.refuse = [0,0]
before = Marshal.dump([$Trainer, $PokemonBag, $PokemonStorage, $PokemonTemp])
PartyScreen.new.unfuseFromParty(p,0)
check(before == Marshal.dump([$Trainer, $PokemonBag, $PokemonStorage, $PokemonTemp]), "wild storage refusal")
puts "#{$checks} checks passed"
