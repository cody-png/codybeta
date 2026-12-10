#===============================================================================
# SCOPE-02 - PIF fix: abilities and items that did not do what their text says
# - Symbiosis never shared: pbSymbiosis (011_Battle/001_Battler/
#   006_Battler_AbilityAndItem.rb:167-189) runs after the item is removed but
#   returned when the Pokemon had no item, and `b.opposes?` without an argument
#   only looked for allies of the player's side.
# - Sweet Veil kept only its holder awake, not its allies (no ally handler).
# - Red Card dragged out a Pokemon with Suction Cups or rooted by Ingrain
#   (now: card used up, attacker stays in).
# - Overcoat's and Safety Goggles' powder block and Infiltrator's Substitute
#   bypass were limited to MECHANICS_GENERATION >= 6; PIF runs 5, so none of
#   them worked.
# - Power Trick and Guard Split read Defense / Sp. Def through the readers that
#   Wonder Room swaps, so under Wonder Room they mixed the two stats up.
# Always on (bug fixes). Date: 2026-11-29.
#===============================================================================
KIF.guard_base("011_Battle/001_Battler/006_Battler_AbilityAndItem.rb", 1740748395,
               "PokeBattle_Battler#pbSymbiosis (AbilityItemFixes.rb)")
KIF.guard_base("011_Battle/002_Move/005_Move_Effects_000-07F.rb", 1929341062,
               "PokeBattle_Move_057/059 (AbilityItemFixes.rb)")

class PokeBattle_Battler
  def pbSymbiosis
    return if fainted? || self.item
    @battle.pbPriority(true).each do |b|
      next if b.index == @index || b.opposes?(self)
      next if !b.hasActiveAbility?(:SYMBIOSIS)
      next if !b.item || b.unlosableItem?(b.item)
      next if unlosableItem?(b.item)
      @battle.pbShowAbilitySplash(b)
      if PokeBattle_SceneConstants::USE_ABILITY_SPLASH
        @battle.pbDisplay(_INTL("{1} shared its {2} with {3}!",
           b.pbThis, b.itemName, pbThis(true)))
      else
        @battle.pbDisplay(_INTL("{1}'s {2} let it share its {3} with {4}!",
           b.pbThis, b.abilityName, b.itemName, pbThis(true)))
      end
      self.item = b.item
      b.item = nil
      b.effects[PBEffects::Unburden] = true
      @battle.pbHideAbilitySplash(b)
      pbHeldItemTriggerCheck
      break
    end
  end

  # Overcoat and Safety Goggles against powder moves, as PIF does from gen 6
  def kif_aif_powder_block
    return nil if Settings::MECHANICS_GENERATION >= 6 || fainted?
    return nil if pbHasType?(:GRASS) && Settings::MORE_TYPE_EFFECTS   # PIF handles Grass
    return :ability if hasActiveAbility?(:OVERCOAT) && !@battle.moldBreaker
    return :item if hasActiveItem?(:SAFETYGOGGLES)
    return nil
  end

  alias kif_aif_affectedByPowder? affectedByPowder? unless method_defined?(:kif_aif_affectedByPowder?)
  def affectedByPowder?(showMsg = false)
    why = kif_aif_powder_block
    return kif_aif_affectedByPowder?(showMsg) if !why
    if showMsg && why == :ability
      @battle.pbShowAbilitySplash(self)
      if PokeBattle_SceneConstants::USE_ABILITY_SPLASH
        @battle.pbDisplay(_INTL("{1} is unaffected!", pbThis))
      else
        @battle.pbDisplay(_INTL("{1} is unaffected because of its {2}!", pbThis, abilityName))
      end
      @battle.pbHideAbilitySplash(self)
    elsif showMsg
      @battle.pbDisplay(_INTL("{1} is unaffected because of its {2}!", pbThis, itemName))
    end
    return false
  end

  # After PIF's own checks (Protect, Magic Coat, Grass...), as its gen-6 code;
  # only its Substitute check comes before this now, and both just block.
  alias kif_aif_pbSuccessCheckAgainstTarget pbSuccessCheckAgainstTarget unless method_defined?(:kif_aif_pbSuccessCheckAgainstTarget)
  def pbSuccessCheckAgainstTarget(move, user, target)
    return false if !kif_aif_pbSuccessCheckAgainstTarget(move, user, target)
    why = move.powderMove? && target.kif_aif_powder_block
    return true if !why
    if why == :ability
      @battle.pbShowAbilitySplash(target)
      if PokeBattle_SceneConstants::USE_ABILITY_SPLASH
        @battle.pbDisplay(_INTL("It doesn't affect {1}...", target.pbThis(true)))
      else
        @battle.pbDisplay(_INTL("It doesn't affect {1} because of its {2}.", target.pbThis(true), target.abilityName))
      end
      @battle.pbHideAbilitySplash(target)
    else
      @battle.pbDisplay(_INTL("It doesn't affect {1}...", target.pbThis(true)))
    end
    return false
  end
end

class PokeBattle_Move
  alias kif_aif_ignoresSubstitute? ignoresSubstitute? unless method_defined?(:kif_aif_ignoresSubstitute?)
  def ignoresSubstitute?(user)
    return true if user && user.hasActiveAbility?(:INFILTRATOR)
    return kif_aif_ignoresSubstitute?(user)
  end
end

BattleHandlers::StatusImmunityAllyAbility.add(:SWEETVEIL,
  proc { |ability, battler, status|
    next true if status == :SLEEP
  }
)

# Red Card: still held up and used up against Suction Cups or Ingrain, but the
# attacker stays in (as in the main games)
$kif_aif_redcard ||= BattleHandlers::TargetItemAfterMoveUse[:REDCARD]   # kept on a reload: the second read would be this handler itself
BattleHandlers::TargetItemAfterMoveUse.add(:REDCARD,
  proc { |item, battler, user, move, switched, battle|
    anchored = user.hasActiveAbility?(:SUCTIONCUPS) || user.effects[PBEffects::Ingrain]
    next $kif_aif_redcard.call(item, battler, user, move, switched, battle) if !anchored
    next if user.fainted? || switched.include?(user.index)
    next if !battle.pbCanChooseNonActive?(user.index)   # Ingrain makes pbCanSwitch? fail
    battle.pbCommonAnimation("UseItem", battler)
    battle.pbDisplay(_INTL("{1} held up its {2} against {3}!",
       battler.pbThis, battler.itemName, user.pbThis(true)))
    battler.pbConsumeItem
    if user.hasActiveAbility?(:SUCTIONCUPS)
      battle.pbShowAbilitySplash(user)
      if PokeBattle_SceneConstants::USE_ABILITY_SPLASH
        battle.pbDisplay(_INTL("{1} anchors itself!", user.pbThis))
      else
        battle.pbDisplay(_INTL("{1} anchors itself with {2}!", user.pbThis, user.abilityName))
      end
      battle.pbHideAbilitySplash(user)
    else
      battle.pbDisplay(_INTL("{1} anchored itself with its roots!", user.pbThis))
    end
  }
)

# Power Trick: swap the real Attack and Defense, not Sp. Def under Wonder Room
class PokeBattle_Move_057 < PokeBattle_Move
  def pbEffectGeneral(user)
    user.attack, user.defense = user.instance_variable_get(:@defense), user.attack
    user.effects[PBEffects::PowerTrick] = !user.effects[PBEffects::PowerTrick]
    @battle.pbDisplay(_INTL("{1} switched its Attack and Defense!", user.pbThis))
  end
end

# Guard Split: average the real Defense and Sp. Def
class PokeBattle_Move_059 < PokeBattle_Move
  def pbEffectAgainstTarget(user, target)
    df = ->(b) { b.instance_variable_get(:@defense) }
    sd = ->(b) { b.instance_variable_get(:@spdef) }
    newdef = (df.(user) + df.(target)) / 2
    newspdef = (sd.(user) + sd.(target)) / 2
    user.defense = target.defense = newdef
    user.spdef = target.spdef = newspdef
    @battle.pbDisplay(_INTL("{1} shared its guard with the target!", user.pbThis))
  end
end
