#===============================================================================
# F-POKE-09 – Unobtainable Pokémon (2026-12-07)
# A per-save list of Pokémon the player can't get, for tier runs ("beat the
# game with weak Pokémon only"). They still show up in the wild, on trainers
# and in the randomizer, but:
#   * a Poké Ball can't be thrown at one (the ball isn't used); the Safari
#     Zone's Ball command is refused the same way
#   * the player's Pokémon don't evolve into one (like an Everstone), with a
#     message when a level-up, Rare Candy or evolution item would have done it
#   * an Egg of one doesn't hatch; a gift Egg of one isn't given
#   * gift and traded Pokémon of one are refused
# Fusions: unobtainable when either part is (any of a triple fusion's three).
# Fusing two obtainable Pokémon always gives an obtainable one.
# Only the player's party is held back from evolving: trainers' Pokémon
# (rematch teams) still evolve into listed ones.
# Not covered: the player's first Pokémon (the starter) is never refused, so
# the story can start; Day-Care Eggs are still given (they don't hatch);
# Pokémon added without a message (Mystery Gift, the PC Porygon, Day-Care
# withdrawals), PC imports and multiplayer trades; the Bug-Catching Contest
# throws the ball (the catch is refused when the contest ends). Unfusing never
# refuses a half. A refused gift shows PIF's "obtained" line first, and the
# event still counts it as given (Nuzlocke's area, the Pokédex "seen").
#
# Always on (no module): an empty list changes nothing. The list is in the
# save ($PokemonGlobal.kif_unobtainable). Settings > Challenges >
# Unobtainable Pokémon, and Randomizer > Exclusions. "Save lists" writes it,
# with the randomizer's banned Pokémon/moves/abilities, to LISTS_FILE in the
# save folder, which every save can load.
#===============================================================================
class PokemonGlobalMetadata
  attr_writer :kif_unobtainable
  def kif_unobtainable
    @kif_unobtainable ||= []
    return @kif_unobtainable
  end
end

module KIF
  module Unobtainable
    LISTS_FILE = "KIF_exclusion_lists.txt"
    # file key => [save key (nil = this list), data kind]
    FILE_LISTS = [["unobtainable", nil, :species], ["banned_pokemon", :ban_pokemon, :species],
                  ["banned_moves", :ban_moves, :move], ["banned_abilities", :ban_abilities, :ability]]
    BST_PICKS = [580, 501]

    class << self
      attr_accessor :raw   # true: evolution checks ignore the list (to find what it stopped)
    end

    def self.list
      return [] unless $PokemonGlobal
      return $PokemonGlobal.kif_unobtainable
    end

    def self.active?
      return $PokemonGlobal && !$PokemonGlobal.kif_unobtainable.empty?
    end

    # what: a Pokémon, species symbol or dex number (fusions and triples too)
    def self.blocked?(what)
      return false unless active?
      return false if what.nil?
      what = what.species if what.is_a?(Pokemon)
      return in_list?(list, what)
    rescue => e
      KIF.log("Unobtainable check failed for #{what.inspect}: #{e.class}: #{e.message}")
      return false
    end

    def self.in_list?(l, sp)
      n = sp.is_a?(Integer) ? sp : (GameData::Species.get(sp).id_number rescue nil)
      return false unless n
      if n >= Settings::ZAPMOLCUNO_NB
        return (get_triple_fusion_components(n) || []).any? { |p| in_list?(l, p) }
      end
      if n > NB_POKEMON
        body = getBodyID(n)
        return in_list?(l, body) || in_list?(l, getHeadID(n, body))
      end
      s = (GameData::Species.get(n).species rescue nil)
      return s ? l.include?(s) : false
    end

    def self.name_of(sp)
      return (GameData::Species.get(sp).name rescue sp.to_s)
    end

    #---------------------------------------------------------------------------
    # Evolution: what the list stopped (nil = nothing). The block runs the
    # check once as usual and once ignoring the list.
    #---------------------------------------------------------------------------
    def self.stopped_evolution
      return nil unless active?
      got = yield
      return nil if got && !(got.is_a?(Array) && got.empty?)
      self.raw = true
      begin
        was = yield
      ensure
        self.raw = false
      end
      was = was.first if was.is_a?(Array)
      return was
    end

    def self.level_stop(pkmn)
      return nil if !pkmn || pkmn.egg?
      return stopped_evolution { pkmn.check_evolution_on_level_up(false) }
    end

    def self.say_stopped(pkmn, species, scene = nil)
      msg = _INTL("{1} can't evolve into {2}. It's on the Unobtainable list.", pkmn.name, name_of(species))
      (scene && scene.respond_to?(:pbDisplay)) ? scene.pbDisplay(msg) : pbMessage(msg)
    end

    # Gifts and trades: the first Pokémon is never refused (the story needs it)
    def self.refuse?(pkmn)
      return false unless active? && $Trainer
      return false if $Trainer.party.empty? || @unfusing
      return blocked?(pkmn)
    end

    #---------------------------------------------------------------------------
    # Catching: the Pokémon a ball thrown by this battler would aim at, worked
    # out as pbThrowPokeBall does
    #---------------------------------------------------------------------------
    def self.ball_target(battle, battler)
      return nil unless battle && battler && battle.respond_to?(:battlers)
      idx = battler.index
      t = battle.opposes?(idx) ? battle.battlers[idx] : battle.battlers[idx].pbDirectOpposing(true)
      if t && t.fainted?
        t.eachAlly { |b| t = b; break }
      end
      return (t && !t.fainted?) ? t : nil
    rescue => e   # a battle-like object (co-op mirror) without these
      KIF.log("Unobtainable ball target unknown: #{e.class}: #{e.message}")
      return nil
    end

    # only the player's party is held back: trainers' Pokémon (rematch teams) still evolve
    def self.filters?(pkmn)
      return false if raw || !active? || !$Trainer
      return $Trainer.party.any? { |p| p.equal?(pkmn) }
    end

    def self.catch_refusal(pkmn)
      return nil unless pkmn && blocked?(pkmn)
      return _INTL("{1} is on the Unobtainable list. It can't be caught!", pkmn.speciesName)
    end

    #---------------------------------------------------------------------------
    # Lists
    #---------------------------------------------------------------------------
    def self.species_entries
      @species_entries ||= (1..NB_POKEMON).map { |i| GameData::Species.get(i) rescue nil }.compact.uniq
                                          .map { |sp| [sp.species, sprintf("%03d %s", sp.id_number, sp.real_name)] }
    end

    # every base Pokémon with a base stat total of at least min (this save's stats)
    def self.species_with_bst(min)
      return species_entries.map(&:first).select { |sp| calcBaseStatsSum(sp) >= min }
    end

    def self.fill_bst(min)
      list.replace(species_with_bst(min))
    end

    def self.lists_path
      return File.join(KIF.save_dir, LISTS_FILE)
    end

    def self.valid_id?(kind, id)
      case kind
      when :species then return species_entries.any? { |e| e[0] == id }   # (Species.exists? takes any name)
      when :move    then return GameData::Move.exists?(id)
      else               return GameData::Ability.exists?(id)
      end
    end

    # the randomizer's settings in the save (read directly: works with its module Off)
    def self.rand_data
      return $PokemonGlobal.instance_variable_get(:@kif_rand) || $PokemonGlobal.instance_variable_set(:@kif_rand, {})
    end

    def self.save_lists
      rand = rand_data
      File.open(lists_path, "wb") do |f|
        f.write("# KIF exclusion lists: Settings > Challenges > Unobtainable Pokémon > Load lists.\r\n")
        FILE_LISTS.each do |key, save_key, _kind|
          ids = save_key ? (rand[save_key] || []) : list
          f.write("#{key}: #{ids.join(' ')}\r\n")
        end
      end
      return true
    rescue => e
      KIF.log("Exclusion lists not saved: #{e.class}: #{e.message}")
      return false
    end

    # ids that no longer exist (another data version, a removed mod) are skipped
    def self.load_lists
      return false unless File.file?(lists_path)
      read = {}
      File.read(lists_path, :mode => "rb").force_encoding("UTF-8").scrub.split(/\r?\n/).each do |line|
        key, ids = line.split(":", 2)
        read[key.strip] = ids.split if ids && !key.start_with?("#")
      end
      return false if read.empty?
      rand = rand_data
      FILE_LISTS.each do |key, save_key, kind|
        next unless read[key]
        ids = read[key].map(&:to_sym).select { |id| valid_id?(kind, id) }.uniq
        save_key ? (rand[save_key] = ids) : list.replace(ids)
      end
      return true
    rescue => e
      KIF.log("Exclusion lists not read: #{e.class}: #{e.message}")
      return false
    end

    #---------------------------------------------------------------------------
    # Screens
    #---------------------------------------------------------------------------
    # USE: add / remove   JUMPUP/JUMPDOWN: page   ACTION: clear all   BACK: done
    def self.picker(label, entries, list, tag)
      rows = proc { entries.map { |id, name| list.include?(id) ? "#{name}  [#{tag}]" : name } }
      vp = Viewport.new(0, 0, Graphics.width, Graphics.height)
      vp.z = 999999
      bg = Sprite.new(vp)   # an opaque backdrop: the windows let the page behind show through
      bg.bitmap = Bitmap.new(Graphics.width, Graphics.height)
      bg.bitmap.fill_rect(0, 0, Graphics.width, Graphics.height, Color.new(0, 0, 0))
      head = Window_UnformattedTextPokemon.newWithSize(label, 0, 0, Settings::SCREEN_WIDTH, 64, vp)
      win = Window_CommandPokemon.newWithSize(rows.call, 0, 64, Settings::SCREEN_WIDTH, Graphics.height - 64, vp)
      win.index = 0
      loop do
        Graphics.update
        Input.update
        win.update
        if Input.trigger?(Input::USE)
          id = entries[win.index][0]
          list.include?(id) ? list.delete(id) : list << id
          pbPlayDecisionSE
          i = win.index
          win.commands = rows.call
          win.index = i
        elsif Input.trigger?(Input::ACTION)
          if !list.empty? && pbConfirmMessage(_INTL("Clear this whole list?"))
            list.clear
            win.commands = rows.call
          end
        elsif Input.repeat?(Input::JUMPUP)
          win.index = [win.index - 10, 0].max
        elsif Input.repeat?(Input::JUMPDOWN)
          win.index = [win.index + 10, entries.length - 1].min
        elsif Input.trigger?(Input::BACK)
          pbPlayCancelSE
          break
        end
      end
      win.dispose
      head.dispose
      bg.bitmap.dispose
      bg.dispose
      vp.dispose
      # the screen behind reads the same frame's Back press otherwise
      Graphics.update
      Input.update
    end

    def self.edit_list
      picker(_INTL("Unobtainable: {1} add/remove, {2}/{3} page",
                   KIF::Keys.name(Input::USE), KIF::Keys.name(Input::JUMPUP), KIF::Keys.name(Input::JUMPDOWN)),
             species_entries, list, _INTL("unobtainable"))
    end

    def self.ask_fill_bst
      cmds = BST_PICKS.map { |n| _INTL("{1} and up", n) } + [_INTL("Other number"), _INTL("Cancel")]
      i = pbMessage(_INTL("Make every Pokémon with at least this base stat total unobtainable?"), cmds, cmds.length)
      return if i < 0 || i >= cmds.length - 1
      min = BST_PICKS[i]
      if !min
        params = ChooseNumberParams.new
        params.setRange(1, 999)
        params.setMaxDigits(3)
        params.setInitialValue(BST_PICKS[0])
        params.setCancelValue(0)
        min = pbMessageChooseNumber(_INTL("Lowest base stat total that's unobtainable (1-999)?"), params)
        return if min <= 0
      end
      n = species_with_bst(min).length
      return unless pbConfirmMessage(_INTL("Replace the list with the {1} Pokémon with a base stat total of {2} or more?", n, min))
      fill_bst(min)
      pbMessage(_INTL("{1} Pokémon are unobtainable now. Edit list changes single ones.", n))
    end

    def self.menu
      loop do
        cmds = [_INTL("Edit list"), _INTL("Fill by base stat total"), _INTL("Save lists"), _INTL("Load lists"), _INTL("Done")]
        i = pbMessage(_INTL("Unobtainable: {1} Pokémon. No catching, hatching, getting or evolving into them.", list.length),
                      cmds, cmds.length)
        case i
        when 0 then edit_list
        when 1 then ask_fill_bst
        when 2
          next if File.file?(lists_path) && !pbConfirmMessage(_INTL("Replace the lists saved before?"))
          pbMessage(save_lists ? _INTL("Saved. Any save can load them now (Unobtainable and banned lists).") : _INTL("Couldn't save the lists."))
        when 3
          if !File.file?(lists_path)
            pbMessage(_INTL("No lists saved yet."))
          elsif pbConfirmMessage(_INTL("Replace this save's Unobtainable and banned lists with the saved ones?"))
            pbMessage(load_lists ? _INTL("Loaded. {1} Pokémon are unobtainable.", list.length) : _INTL("The saved lists couldn't be read."))
          end
        else
          break
        end
      end
    end
  end
end

KIF::Options.add(:challenges, :save) {
  next nil unless $PokemonGlobal
  ButtonOption.new(_INTL("Unobtainable Pokémon"), proc { KIF::Unobtainable.menu },
                   _INTL("Pokémon you can't catch, hatch, receive or evolve into. Fill by base stat total for tier runs."))
}

#-------------------------------------------------------------------------------
# Hooks
#-------------------------------------------------------------------------------
class Pokemon
  alias kif_unob_check_evolution_internal check_evolution_internal unless method_defined?(:kif_unob_check_evolution_internal)

  # an unobtainable target is skipped, so a branched line keeps its others
  def check_evolution_internal(*args, &block)
    return kif_unob_check_evolution_internal(*args, &block) if !block || !KIF::Unobtainable.filters?(self)
    return kif_unob_check_evolution_internal(*args) { |*a|
      r = block.call(*a)
      (r && KIF::Unobtainable.blocked?(r)) ? nil : r
    }
  end
end

# Mist Stone (and PIF's pbForceEvo)
alias kif_unob_getEvolvedSpecies getEvolvedSpecies unless defined?(kif_unob_getEvolvedSpecies)

def getEvolvedSpecies(pokemon, *args)
  ret = kif_unob_getEvolvedSpecies(pokemon, *args)
  return ret if !KIF::Unobtainable.filters?(pokemon) || !ret.is_a?(Array)
  return ret.reject { |e| KIF::Unobtainable.blocked?(e.is_a?(Array) ? e[0] : e) }
end

# After a battle
alias kif_unob_pbEvolutionCheck pbEvolutionCheck unless defined?(kif_unob_pbEvolutionCheck)

def pbEvolutionCheck(currentLevels, *args)
  stops = []
  if KIF::Unobtainable.active?
    currentLevels.each_with_index do |lv, i|
      pkmn = $Trainer.party[i]
      next if !pkmn || (pkmn.hp == 0 && !Settings::CHECK_EVOLUTION_FOR_FAINTED_POKEMON)
      next if lv && pkmn.level == lv
      next if pkmn.evolve_from_party
      sp = KIF::Unobtainable.level_stop(pkmn)
      stops << [pkmn, sp] if sp
    end
  end
  ret = kif_unob_pbEvolutionCheck(currentLevels, *args)
  stops.each { |pkmn, sp| KIF::Unobtainable.say_stopped(pkmn, sp) }
  return ret
end

# Rare Candy and other level changes
alias kif_unob_pbChangeLevel pbChangeLevel unless defined?(kif_unob_pbChangeLevel)

def pbChangeLevel(pkmn, newlevel, scene, *args)
  old = pkmn.level
  ret = kif_unob_pbChangeLevel(pkmn, newlevel, scene, *args)
  if pkmn.level > old && !pkmn.evolve_from_party
    sp = KIF::Unobtainable.level_stop(pkmn)
    KIF::Unobtainable.say_stopped(pkmn, sp) if sp
  end
  return ret
end

module ItemHandlers
  class << self
    # Evolution items: refused with a message, the item is kept
    alias kif_unob_triggerUseOnPokemon triggerUseOnPokemon unless method_defined?(:kif_unob_triggerUseOnPokemon)

    def triggerUseOnPokemon(item, pkmn, scene)
      if pkmn.is_a?(Pokemon) && !pkmn.egg? && KIF::Unobtainable.active?
        id = (GameData::Item.get(item).id rescue item)
        sp = KIF::Unobtainable.stopped_evolution {
          id == :MISTSTONE ? getEvolvedSpecies(pkmn).map { |e| e.is_a?(Array) ? e[0] : e } : pkmn.check_evolution_on_use_item(id)
        }
        if sp
          KIF::Unobtainable.say_stopped(pkmn, sp, scene)
          return false
        end
      end
      return kif_unob_triggerUseOnPokemon(item, pkmn, scene)
    end

    # Poké Balls: refused before the ball is used
    alias kif_unob_triggerCanUseInBattle triggerCanUseInBattle unless method_defined?(:kif_unob_triggerCanUseInBattle)

    def triggerCanUseInBattle(item, pkmn, battler, move, firstAction, battle, scene, showMessages = true)
      if KIF::Unobtainable.active? && GameData::Item.get(item).is_poke_ball?
        target = KIF::Unobtainable.ball_target(battle, battler)
        msg = target && KIF::Unobtainable.catch_refusal(target.pokemon)
        if msg
          scene.pbDisplay(msg) if showMessages
          return false
        end
      end
      return kif_unob_triggerCanUseInBattle(item, pkmn, battler, move, firstAction, battle, scene, showMessages)
    end
  end
end

# Safari Zone: the Ball command is refused (no Safari Ball used)
class PokeBattle_Scene
  alias kif_unob_pbSafariCommandMenu pbSafariCommandMenu unless method_defined?(:kif_unob_pbSafariCommandMenu)

  def pbSafariCommandMenu(index)
    loop do
      cmd = kif_unob_pbSafariCommandMenu(index)
      foe = (cmd == 0 && @battle && @battle.battlers[1]) ? @battle.battlers[1].pokemon : nil
      msg = KIF::Unobtainable.catch_refusal(foe)
      return cmd unless msg
      pbDisplayMessage(msg)
    end
  end
end

# Unfusing on Pinkan Island adds a half with pbAddPokemon: the player's own, never refused
alias kif_unob_pbUnfuse pbUnfuse unless defined?(kif_unob_pbUnfuse)

def pbUnfuse(pokemon, scene, *args)
  was = KIF::Unobtainable.instance_variable_get(:@unfusing)
  KIF::Unobtainable.instance_variable_set(:@unfusing, true)
  begin
    return kif_unob_pbUnfuse(pokemon, scene, *args)
  ensure
    KIF::Unobtainable.instance_variable_set(:@unfusing, was)
  end
end

# Eggs: one that would hatch into an unobtainable Pokémon stays an Egg
alias kif_unob_pbHatch pbHatch unless defined?(kif_unob_pbHatch)

def pbHatch(pokemon, *args)
  if KIF::Unobtainable.blocked?(pokemon)
    pokemon.steps_to_hatch = [pokemon.species_data.hatch_steps, 1].max
    pbMessage(_INTL("The Egg isn't hatching. {1} is on the Unobtainable list.", pokemon.speciesName))
    return false
  end
  return kif_unob_pbHatch(pokemon, *args)
end

# Gifts. pbAddPokemon / pbAddToParty / pbAddPokemonID (and K-Eggs, triple
# fusions) store through pbNicknameAndStore after the randomizer picked the
# species, so the check sits there
alias kif_unob_pbNicknameAndStore pbNicknameAndStore unless defined?(kif_unob_pbNicknameAndStore)
alias kif_unob_pbAddForeignPokemon pbAddForeignPokemon unless defined?(kif_unob_pbAddForeignPokemon)
alias kif_unob_pbGenerateEgg pbGenerateEgg unless defined?(kif_unob_pbGenerateEgg)
alias kif_unob_pbStartTrade pbStartTrade unless defined?(kif_unob_pbStartTrade)

def pbNicknameAndStore(pkmn, *args)
  if KIF::Unobtainable.refuse?(pkmn)
    pbMessage(_INTL("But {1} is on the Unobtainable list, so it can't join you.", pkmn.speciesName))
    return false
  end
  return kif_unob_pbNicknameAndStore(pkmn, *args)
end

def pbAddForeignPokemon(pkmn, *args)
  if pkmn && KIF::Unobtainable.refuse?(pkmn)
    pbMessage(_INTL("{1} is on the Unobtainable list, so it can't join you.", pkmn.is_a?(Pokemon) ? pkmn.speciesName : KIF::Unobtainable.name_of(pkmn)))
    return false
  end
  return kif_unob_pbAddForeignPokemon(pkmn, *args)
end

def pbGenerateEgg(pkmn, *args)
  if pkmn && KIF::Unobtainable.refuse?(pkmn)
    pbMessage(_INTL("It's an Egg of {1}, which is on the Unobtainable list, so it can't be taken.", pkmn.is_a?(Pokemon) ? pkmn.speciesName : KIF::Unobtainable.name_of(pkmn)))
    return false
  end
  return kif_unob_pbGenerateEgg(pkmn, *args)
end
alias pbAddEgg pbGenerateEgg
alias pbGenEgg pbGenerateEgg

# In-game trades (the randomizer's wrapper picks the species first)
def pbStartTrade(pokemonIndex, newpoke, *args)
  if KIF::Unobtainable.refuse?(newpoke)
    pbMessage(_INTL("{1} is on the Unobtainable list, so the trade is off.", newpoke.is_a?(Pokemon) ? newpoke.speciesName : KIF::Unobtainable.name_of(newpoke)))
    return nil
  end
  return kif_unob_pbStartTrade(pokemonIndex, newpoke, *args)
end
