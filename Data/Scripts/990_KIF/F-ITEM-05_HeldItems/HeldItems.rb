#===============================================================================
# F-ITEM-05 - Held items (player request, 2026-12-21)
#
# Seven held items of the main games that PIF lacks, plus one named by a
# player, and their shop: "Held Items" in the pause menu, the Kuray Shop's
# screen and prices (KIF::KurayShop.open). Bought, not found. Same module as
# the Kuray Shop: Off = not sold and no effect.
#
# Rules as in generation 9, checked against pokeemerald-expansion 1.17.1:
#   * Heavy-Duty Boots: a grounded Poison type still absorbs Toxic Spikes.
#   * Loaded Dice: 4 or 5 hits, evenly; Skill Link's 5 stay 5. Triple Kick
#     checks accuracy only for its first hit.
#   * Throat Spray / Blunder Policy: at the end of the move, also with Sheer
#     Force, not when the holder has switched out. Throat Spray needs the move
#     to have worked and the battle to go on. Blunder Policy: not for one-hit
#     KO moves, a foe out of reach (Fly, Dig), or a later hit that misses.
# KIF: Elite Redux's own lists of punching and sound moves count too.
#===============================================================================
module KIF
  module HeldItems
    FEATURE = "F-ITEM-05_HeldItems"
    PRICE = [6000, 3000]
    FIRST_NUMBER = 1980   # bag, PC and network keep items by symbol; the number only names it
    # id => [name, plural, description], in shop order
    ITEMS = {
      :HEAVYDUTYBOOTS => ["Heavy-Duty Boots", "Heavy-Duty Boots", "The holder is not affected by entry hazards like Spikes and Stealth Rock."],
      :COVERTCLOAK    => ["Covert Cloak", "Covert Cloaks", "Protects the holder from the added effects of moves."],
      :CLEARAMULET    => ["Clear Amulet", "Clear Amulets", "Other Pokémon can't lower the holder's stats."],
      :THISGUNIFOUND  => ["This Gun I Found", "This Gun I Found", "Boosts the power of ball and bomb moves."],
      :PUNCHINGGLOVE  => ["Punching Glove", "Punching Gloves", "Boosts punching moves and keeps them from making contact."],
      :LOADEDDICE     => ["Loaded Dice", "Loaded Dice", "Moves that hit 2 to 5 times hit 4 or 5 times."],
      :THROATSPRAY    => ["Throat Spray", "Throat Sprays", "Raises Sp. Atk after the holder uses a sound move. Used up."],
      :BLUNDERPOLICY  => ["Blunder Policy", "Blunder Policies", "Sharply raises Speed when the holder's move misses. Used up."]
    }

    def self.register
      used = {}
      GameData::Item.each { |i| used[i.id_number] = true }
      num = FIRST_NUMBER
      ITEMS.each do |id, (name, plural, desc)|
        next if GameData::Item.exists?(id)
        num += 1 while used[num]
        used[num] = true
        GameData::Item.register({
          :id => id, :id_number => num, :name => name, :name_plural => plural,
          :pocket => 1, :price => PRICE[0], :description => desc,
          :field_use => 0, :battle_use => 0, :type => 0, :move => nil
        })
        item = GameData::Item.get(id)
        # read by the Item#name/description override in F-ITEM-02_KurayEggs
        item.instance_variable_set(:@kif_name, name)
        item.instance_variable_set(:@kif_name_plural, plural)
        item.instance_variable_set(:@kif_description, desc)
        MessageTypes.set(MessageTypes::Items, num, name)
        MessageTypes.set(MessageTypes::ItemPlurals, num, plural)
        MessageTypes.set(MessageTypes::ItemDescriptions, num, desc)
        # bought, not found: item randomizers leave them out
        INVALID_ITEMS.push(id) if defined?(INVALID_ITEMS) && !INVALID_ITEMS.include?(id)
      end
    end

    def self.shop_rows
      return ITEMS.keys.map { |id| [id, *PRICE] }
    end

    # For code outside this folder (the battle AI): does the item work for this
    # battler or party Pokemon?
    def self.works?(holder, id)
      return false if defined?(KIF::Modules) && !KIF::Modules.active?(FEATURE)
      return holder.is_a?(Pokemon) ? holder.item_id == id : holder.hasActiveItem?(id)
    end

    def self.punch?(move)
      return move.punchingMove? || (defined?(::KIFER) && ::KIFER.respond_to?(:punch_move?) && ::KIFER.punch_move?(move))
    end

    def self.sound?(move)
      return move.soundMove? || (defined?(::KIFER) && ::KIFER.respond_to?(:sound_move?) && ::KIFER.sound_move?(move))
    end

    # Loaded Dice decides this move's hits (Skill Link and Ash-Greninja's Water
    # Shuriken have a fixed number)
    def self.dice?(user, move)
      return false if !user.hasActiveItem?(:LOADEDDICE) || user.hasActiveAbility?(:SKILLLINK)
      return !(move.id == :WATERSHURIKEN && user.isSpecies?(:GRENINJA) && user.form == 2)
    end

    # Throat Spray, Blunder Policy
    def self.after_move(battle, user, move, num_hits)
      missed = user.kif_missed_move.equal?(move)
      user.kif_missed_move = nil
      if user.hasActiveItem?(:THROATSPRAY)
        return if num_hits == 0 || !sound?(move)
        return if battle.decision > 0 || battle.pbAllFainted?(user.idxOpposingSide)
        stat, stages = :SPECIAL_ATTACK, 1
      elsif user.hasActiveItem?(:BLUNDERPOLICY)
        return if !missed || (num_hits > 0 && move.multiHitMove?)
        stat, stages = :SPEED, 2
      else
        return
      end
      return if !user.pbCanRaiseStatStage?(stat, user)
      battle.pbCommonAnimation("UseItem", user)
      user.pbRaiseStatStageByCause(stat, stages, user, user.itemName)
      user.pbHeldItemTriggered(user.item)
    end
  end
end

KIF::DataLoad.after_load_all("Held items") { KIF::HeldItems.register }

KIF::PauseMenu.add(:kif_held_shop, "Held Items", icon: "menuIcons/BAG", order: 31,
  condition: KIF::KurayShop::MENU_CONDITION,
  handler: proc { |scene| KIF::KurayShop.open_from_menu(scene) { KIF::KurayShop.open(KIF::HeldItems.shop_rows) } })

#-------------------------------------------------------------------------------
# Damage (the battle AI asks these handlers too)
#-------------------------------------------------------------------------------
BattleHandlers::DamageCalcUserItem.add(:PUNCHINGGLOVE,
  proc { |item, user, target, move, mults, baseDmg, type|
    mults[:base_damage_multiplier] *= 1.1 if KIF::HeldItems.punch?(move)
  }
)

BattleHandlers::DamageCalcUserItem.add(:THISGUNIFOUND,
  proc { |item, user, target, move, mults, baseDmg, type|
    mults[:base_damage_multiplier] *= 1.2 if move.bombMove?
  }
)

#-------------------------------------------------------------------------------
# Moves
#-------------------------------------------------------------------------------
class PokeBattle_Move
  alias kif_held_contactMove? contactMove? unless method_defined?(:kif_held_contactMove?)
  alias kif_held_pbAdditionalEffectChance pbAdditionalEffectChance unless method_defined?(:kif_held_pbAdditionalEffectChance)
  alias kif_held_pbFlinchChance pbFlinchChance unless method_defined?(:kif_held_pbFlinchChance)
  alias kif_held_pbAccuracyCheck pbAccuracyCheck unless method_defined?(:kif_held_pbAccuracyCheck)

  # Punching Glove. Tough Claws, Fluffy, Poison Touch and Pickpocket ask this
  # without naming the user: it is the battler that knows the move or, for a
  # move called by another one (Metronome), the last to use a move.
  def contactMove?
    return false unless kif_held_contactMove?
    return true if !@battle || !KIF::HeldItems.punch?(self)
    list = @battle.battlers || []
    user = list.find { |b| b && b.moves.any? { |m| m.equal?(self) } }
    user ||= list[@battle.lastMoveUser] if @battle.lastMoveUser >= 0
    return !(user && user.hasActiveItem?(:PUNCHINGGLOVE))
  end

  # Covert Cloak
  def pbAdditionalEffectChance(user, target, effectChance = 0)
    return 0 if target.hasActiveItem?(:COVERTCLOAK) && !kif_self_boost_effect?
    return kif_held_pbAdditionalEffectChance(user, target, effectChance)
  end

  def pbFlinchChance(user, target)
    return 0 if target.hasActiveItem?(:COVERTCLOAK)
    return kif_held_pbFlinchChance(user, target)
  end

  # Blunder Policy: only a failed accuracy roll counts as a miss (one-hit KO
  # moves have their own check). Kept with the move, for the end of its use.
  def pbAccuracyCheck(user, target)
    ret = kif_held_pbAccuracyCheck(user, target)
    user.kif_missed_move = self if !ret
    return ret
  end
end

# Triple Kick
class PokeBattle_Move_0BF
  alias kif_held_pbOnStartUse pbOnStartUse unless method_defined?(:kif_held_pbOnStartUse)

  def pbOnStartUse(user, targets)
    kif_held_pbOnStartUse(user, targets)
    @accCheckPerHit = false if user.hasActiveItem?(:LOADEDDICE)
  end
end

# 2 to 5 hits
class PokeBattle_Move_0C0
  alias kif_held_pbNumHits pbNumHits unless method_defined?(:kif_held_pbNumHits)

  def pbNumHits(user, targets)
    ret = kif_held_pbNumHits(user, targets)
    ret = 4 + @battle.pbRandom(2) if ret < 4 && KIF::HeldItems.dice?(user, self)
    return ret
  end
end

# Fling's effect is an added effect too
class PokeBattle_Move_0F7
  alias kif_held_pbEffectAgainstTarget pbEffectAgainstTarget unless method_defined?(:kif_held_pbEffectAgainstTarget)

  def pbEffectAgainstTarget(user, target)
    kif_held_pbEffectAgainstTarget(user, target) unless target.hasActiveItem?(:COVERTCLOAK)
  end
end

# Covert Cloak stops Poison Touch, as Shield Dust does
module KIF
  module HeldItems
    POISON_TOUCH = BattleHandlers::UserAbilityOnHit[:POISONTOUCH] unless const_defined?(:POISON_TOUCH)
  end
end

BattleHandlers::UserAbilityOnHit.add(:POISONTOUCH,
  proc { |ability, user, target, move, battle|
    next if target.hasActiveItem?(:COVERTCLOAK)
    KIF::HeldItems::POISON_TOUCH.call(ability, user, target, move, battle)
  }
)

#-------------------------------------------------------------------------------
# Battlers
#-------------------------------------------------------------------------------
class PokeBattle_Battler
  attr_accessor :kif_missed_move

  alias kif_held_pbCanLowerStatStage? pbCanLowerStatStage? unless method_defined?(:kif_held_pbCanLowerStatStage?)
  alias kif_held_pbEffectsAfterMove pbEffectsAfterMove unless method_defined?(:kif_held_pbEffectsAfterMove)

  # Clear Amulet
  def pbCanLowerStatStage?(stat, user = nil, move = nil, showFailMsg = false, ignoreContrary = false)
    return false if !kif_held_pbCanLowerStatStage?(stat, user, move, showFailMsg, ignoreContrary)
    return true if (user && user.index == @index) || !hasActiveItem?(:CLEARAMULET)
    return true if hasActiveAbility?(:CONTRARY) && !ignoreContrary && !@battle.moldBreaker   # it would go up
    @battle.pbDisplay(_INTL("{1}'s {2} keeps its stats from being lowered!", pbThis, itemName)) if showFailMsg
    return false
  end

  def pbEffectsAfterMove(user, targets, move, numHits)
    pkmn = user.pokemon
    kif_held_pbEffectsAfterMove(user, targets, move, numHits)
    KIF::HeldItems.after_move(@battle, user, move, numHits) if user.pokemon.equal?(pkmn)   # not after a switch
  end
end

# Heavy-Duty Boots: the hazards are out of sight while the holder comes in
class PokeBattle_Battle
  alias kif_held_pbOnActiveOne pbOnActiveOne unless method_defined?(:kif_held_pbOnActiveOne)

  def pbOnActiveOne(battler)
    return kif_held_pbOnActiveOne(battler) if !battler.hasActiveItem?(:HEAVYDUTYBOOTS)
    side = battler.pbOwnSide.effects
    none = { PBEffects::StealthRock => false, PBEffects::Spikes => 0, PBEffects::StickyWeb => false }
    none[PBEffects::ToxicSpikes] = 0 if !battler.pbHasType?(:POISON)   # a Poison type absorbs them
    kept = none.keys.map { |k| [k, side[k]] }
    begin
      none.each { |k, v| side[k] = v }
      return kif_held_pbOnActiveOne(battler)
    ensure
      kept.each { |k, v| side[k] = v }
    end
  end
end

#-------------------------------------------------------------------------------
# Battle AI (both): 4.5 hits on average with Loaded Dice
#-------------------------------------------------------------------------------
class PokeBattle_AI
  alias kif_held_pbMoveBaseDamage pbMoveBaseDamage unless method_defined?(:kif_held_pbMoveBaseDamage)

  def pbMoveBaseDamage(move, user, target, skill)
    if skill >= PBTrainerAI.mediumSkill && move.is_a?(PokeBattle_Move_0C0) && KIF::HeldItems.dice?(user, move)
      return (move.baseDamage * 9 / 2).floor
    end
    return kif_held_pbMoveBaseDamage(move, user, target, skill)
  end
end
