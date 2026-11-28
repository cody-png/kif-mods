#===============================================================================
# KIF: Elite Redux – Multi-hit abilities also add extra hits to multi-hit moves
# (e.g. Twineedle, Double Kick, Fury Attack, Bullet Seed, Triple Kick)
#
# Single-hit moves are handled by each ability's own PokeBattle_Move#pbNumHits
# hook. Multi-hit move subclasses override pbNumHits directly without calling
# super, so this wraps those subclasses after all move classes have loaded:
#   - Extra hit(s) are added on top of the move's rolled hit count (base_n).
#   - Normal hits (0...base_n) deal full damage (or x0.7 for Dual Wield).
#   - Extra hits (base_n...) use the ability's reduced-damage multiplier and
#     suppress flinch where the ability does.
#   - Beat Up (0C1) is skipped because each hit shifts from @beatUpList.
#===============================================================================
module KIFER
  module MultiHit
    module_function

    # Returns [extra_hits, extra_mults, all_mult, no_flinch] or nil.
    def bonus_for(move, user, targets)
      return nil unless move.pbDamagingMove? && !move.chargingTurnMove? && targets.length == 1
      return nil if defined?(PokeBattle_Move_0C1) && move.is_a?(PokeBattle_Move_0C1)
      if user.hasActiveAbility?(:PARENTALBOND)
        return [1, [0.25], nil, false]
      elsif user.hasActiveAbility?(:HYPERAGGRESSIVE)
        return [1, [0.25], nil, true]
      elsif defined?(KIFER::BatchH) && KIFER::BatchH.has?(user, :RAGINGBOXER) && KIFER.punch_move?(move)
        return [1, [0.4], nil, true]
      elsif defined?(KIFER::BatchE) && user.hasActiveAbility?(:MULTIHEADED)
        heads = KIFER::BatchE.heads(user)
        return [heads - 1, heads == 2 ? [0.25] : [0.2, 0.15], nil, true] if heads >= 2
      elsif defined?(KIFER::BatchF) && user.hasActiveAbility?(:DUALWIELD) && KIFER::BatchF.dual_wield_move?(move)
        return [1, nil, 0.7, true]
      elsif defined?(KIFER::BatchJ) && KIFER::BatchJ.has?(user, :FAMILIABOND)
        return [1, [0.5], nil, false]
      elsif user.hasActiveAbility?(:PRIMALMAW) && KIFER.bite_move?(move)
        return [1, [0.4], nil, true]
      elsif defined?(KIFER::BatchL) && user.hasActiveAbility?(:WITCHBROOM) && !KIFER::BatchL.blocked?(user, targets[0])
        return [1, [0.25], nil, true]
      end
      return nil
    end

    def wrap_subclasses
      ObjectSpace.each_object(Class) do |klass|
        next unless klass < PokeBattle_Move
        next unless klass.instance_methods(false).include?(:pbNumHits)
        next if klass.method_defined?(:kifer_mh_pbNumHits)
        klass.class_eval do
          alias_method :kifer_mh_pbNumHits, :pbNumHits
          define_method(:pbNumHits) do |user, targets|
            @kifer_mh_base = nil
            @kifer_mh_mults = nil
            @kifer_mh_all_mult = nil
            @kifer_mh_no_flinch = false
            n = kifer_mh_pbNumHits(user, targets)
            if n > 1
              b = KIFER::MultiHit.bonus_for(self, user, targets)
              if b
                @kifer_mh_base = n
                @kifer_mh_mults = b[1]
                @kifer_mh_all_mult = b[2]
                @kifer_mh_no_flinch = b[3]
                return n + b[0]
              end
            end
            return n
          end
        end
      end
    end
  end
end

class PokeBattle_Move
  alias kifer_mh_pbCalcDamageMultipliers pbCalcDamageMultipliers unless method_defined?(:kifer_mh_pbCalcDamageMultipliers)
  def pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    kifer_mh_pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    return unless @kifer_mh_base
    if @kifer_mh_all_mult
      multipliers[:final_damage_multiplier] *= @kifer_mh_all_mult
    elsif @kifer_mh_mults
      hit = user.instance_variable_get(:@kifer_f_hit).to_i
      if hit >= @kifer_mh_base
        m = @kifer_mh_mults[hit - @kifer_mh_base] || @kifer_mh_mults.last
        multipliers[:final_damage_multiplier] *= m if m
      end
    end
  end

  alias kifer_mh_pbFlinchChance pbFlinchChance unless method_defined?(:kifer_mh_pbFlinchChance)
  def pbFlinchChance(user, target)
    if @kifer_mh_no_flinch && @kifer_mh_base && user.instance_variable_get(:@kifer_f_hit).to_i >= @kifer_mh_base
      return 0
    end
    return kifer_mh_pbFlinchChance(user, target)
  end

  alias kifer_mh_pbAdditionalEffectChance pbAdditionalEffectChance unless method_defined?(:kifer_mh_pbAdditionalEffectChance)
  def pbAdditionalEffectChance(user, target, effectChance = 0)
    if @kifer_mh_no_flinch && @kifer_mh_base && flinchingMove? &&
       user.instance_variable_get(:@kifer_f_hit).to_i >= @kifer_mh_base
      return 0
    end
    return kifer_mh_pbAdditionalEffectChance(user, target, effectChance)
  end
end

KIFER::MultiHit.wrap_subclasses
