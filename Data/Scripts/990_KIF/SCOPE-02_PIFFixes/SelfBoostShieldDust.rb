#===============================================================================
# SCOPE-02 - PIF fix: Shield Dust only guards its holder
# pbAdditionalEffectChance (011_Battle/002_Move/003_Move_Usage_Calculations.rb:
# 466-474) returned 0 whenever the TARGET had Shield Dust, which also cancelled
# a damaging move's boost to the user's own stats (Power-Up Punch, Flame
# Charge, Ancient Power...). As in the main games (gen 7+), those boosts now
# happen; effects on the target are still blocked.
# Always on (bug fix). Date: 2026-12-06.
#===============================================================================
KIF.guard_base("011_Battle/002_Move/003_Move_Usage_Calculations.rb", 1637283329,
               "PokeBattle_Move#pbAdditionalEffectChance (SelfBoostShieldDust.rb)")

class PokeBattle_Move
  alias kif_sbsd_pbAdditionalEffectChance pbAdditionalEffectChance unless method_defined?(:kif_sbsd_pbAdditionalEffectChance)

  # a damaging move whose added effect raises the user's own stats
  def kif_self_boost_effect?
    return is_a?(PokeBattle_StatUpMove) || is_a?(PokeBattle_MultiStatUpMove) ||
           ["KERE05", "KERE12"].include?(@function)   # KIF-ER: Torch Song; Mystical Power, Banished Power
  end

  def pbAdditionalEffectChance(user, target, effectChance = 0)
    unless kif_self_boost_effect? && target.hasActiveAbility?(:SHIELDDUST) && !@battle.moldBreaker
      return kif_sbsd_pbAdditionalEffectChance(user, target, effectChance)
    end
    # the rest of PIF's method, without its Shield Dust line
    ret = (effectChance > 0) ? effectChance : @addlEffect
    if Settings::MECHANICS_GENERATION >= 6 || @function != "0A4"   # Secret Power
      ret *= 2 if user.hasActiveAbility?(:SERENEGRACE) ||
                  user.pbOwnSide.effects[PBEffects::Rainbow] > 0
    end
    ret = 100 if $DEBUG && Input.press?(Input::CTRL)
    return ret
  end
end
