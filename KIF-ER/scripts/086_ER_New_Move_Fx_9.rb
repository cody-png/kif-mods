#===============================================================================
# KIF: Elite Redux - effects for Elite Redux moves PIF doesn't have, batch 9
# (the ER-only moves PIF species learn from ER 2.65-final)
#   Clear Skies     - ends the weather; no new weather for 5 turns
#   Concoction      - hits, then the user gets a random Berry's effect
#   Eclipse         - the user loses its Dark type (fails without it)
#   Fetch           - the user gets its lost item back and switches out
#   Glaive Rush     - the next foe move that hits the user does double damage
#                     (gone once the user moves again)
#   Incite          - adds the Dark type to the target and enrages it
#   Party Favors    - hits; the user and its ally recover 1/4 HP
#   Septic Switch   - suppresses the target's abilities, the user switches out
#   Tangling Husk   - Protect against non-Fire moves; contact: Speed -1
#   Terror Locks    - x1.5 against a bleeding target; its chance bleeds
#   Toxic Terrain   - sets Toxic Terrain (033)
#   Hacksaw         - super effective against Steel
#   Vexing Void     - its chance Sp. Def -1; never misses in fog
#   Waterlog        - the target moves last; 20% drench, 50% in rain
#   Magic Powder    - makes the target Psychic; a powder move
#   Ice Wall        - hits both foes, Speed -1 each
#   PIF / earlier classes: Atomic Fire, Psycho Wave 0FC; Seismic Slam 0FB;
#   Chloroblast (Steel Beam); Rain Flush 03C; Pocket Sand 047; Shot Put 044;
#   Rumble Kick 042; Spread Bomb 00A; Ball Toss 00F; Obscured Shot 116;
#   Five-Star Fury 0C0; Supersonic Shot 0A0; Dragon Dash, Godspeed, Sky Quake.
#   Battle AI (both): each is scored as the PIF move it works like.
#===============================================================================
module KIFER
  module NewMoveFx9
    AI_AS = { "KERF01" => "000", "KERF02" => "000", "KERF03" => "000", "KERF04" => "0EE",
              "KERF05" => "000", "KERF06" => "000", "KERF07" => "000", "KERF08" => "068",
              "KERF09" => "0AA", "KERF10" => "000", "KERF11" => "000", "KERF12" => "000",
              "KERF13" => "046", "KERF14" => "11E", "KERF15" => "061" }

    BERRIES = [:SITRUSBERRY, :LUMBERRY, :LIECHIBERRY, :GANLONBERRY, :SALACBERRY,
               :PETAYABERRY, :APICOTBERRY, :LANSATBERRY, :STARFBERRY]
    CLEAR_TURNS = 5

    module_function

    def clear_turns(battle)
      return battle.instance_variable_get(:@kifer_mv9_clear) || 0
    end

    # the item the user had and lost (used up, knocked off or stolen)
    def lost_item(battle, user)
      return nil if user.item
      item = user.recycleItem || battle.initialItems[user.index & 1][user.pokemonIndex]
      return item ? GameData::Item.get(item).id : nil   # Thief stores the object
    end

    def refresh_types(battle, b)
      shown = b.pbOwnedByPlayer? ? $PokemonSystem.type_icons_player : $PokemonSystem.type_icons_opponent
      battle.scene.pbRefreshOne(b.index) if shown
    end

    # the battle AI: damage its own estimate can't see
    def ai_damage(ret, move, user, target)
      return ret if !ret.is_a?(Numeric) || !target
      return 0 if move.function == "KERF03" && !user.pbHasType?(:DARK)
      ret = (ret * 1.5).floor if move.function == "KERF10" && target.bleeding?
      ret *= 2 if target.instance_variable_get(:@kifer_mv9_open) && user.opposes?(target)
      return ret
    end

    # the battle AI: a move that can't work
    def useless?(move, user, target)
      battle = user.battle
      return true if move.is_a?(PokeBattle_WeatherMove) && clear_turns(battle) > 0
      case move.function
      when "KERF01" then return clear_turns(battle) > 0
      when "KERF03" then return !user.pbHasType?(:DARK)
      when "KERF04" then return !lost_item(battle, user) && !battle.pbCanChooseNonActive?(user.index)
      when "KERF08"
        return !!target && !battle.pbCanChooseNonActive?(user.index) &&
               (target.unstoppableAbility? || target.effects[PBEffects::GastroAcid])
      when "KERF06" then return !!target && target.pbHasType?(:DARK)
      when "KERF11" then return !KIFER.feature_on?(:toxic_terrain) || battle.field.terrain == :Toxic
      end
      return false
    end
  end
end

class PokeBattle_Move_KERF01 < PokeBattle_Move   # Clear Skies
  def pbMoveFailed?(user, targets)
    return false if KIFER::NewMoveFx9.clear_turns(@battle) == 0
    @battle.pbDisplay(_INTL("But it failed!"))
    return true
  end

  def pbEffectGeneral(user)
    @battle.instance_variable_set(:@kifer_mv9_clear, KIFER::NewMoveFx9::CLEAR_TURNS)
    @battle.field.weather = :None
    @battle.field.weatherDuration = 0
    @battle.pbDisplay(_INTL("The sky became clear!"))
    @battle.eachBattler { |b| b.pbCheckFormOnWeatherChange }
  end
end

class PokeBattle_Move_KERF02 < PokeBattle_Move   # Concoction
  def pbEffectAfterAllHits(user, target)
    return if user.fainted? || target.damageState.unaffected
    berries = KIFER::NewMoveFx9::BERRIES.select { |i| GameData::Item.exists?(i) }
    item = berries[@battle.pbRandom(berries.length)]
    @battle.pbDisplay(_INTL("{1} mixed up the effect of a {2}!", user.pbThis, GameData::Item.get(item).name))
    user.pbHeldItemTriggerCheck(item, false)
  end
end

class PokeBattle_Move_KERF03 < PokeBattle_Move   # Eclipse
  def pbMoveFailed?(user, targets)
    return false if user.pbHasType?(:DARK)
    @battle.pbDisplay(_INTL("But it failed!"))
    return true
  end

  def pbEffectAfterAllHits(user, target)
    return if user.fainted? || target.damageState.unaffected
    user.instance_variable_set(:@kifer_mv9_nodark, true)
    user.effects[PBEffects::Type3] = nil if user.effects[PBEffects::Type3] == :DARK   # from Incite
    KIFER::NewMoveFx9.refresh_types(@battle, user)
    @battle.pbDisplay(_INTL("{1} used up all its darkness!", user.pbThis))
  end
end

class PokeBattle_Move_KERF04 < PokeBattle_Move   # Fetch
  def pbMoveFailed?(user, targets)
    return false if KIFER::NewMoveFx9.lost_item(@battle, user) || @battle.pbCanChooseNonActive?(user.index)
    @battle.pbDisplay(_INTL("But it failed!"))
    return true
  end

  def pbEffectGeneral(user)
    item = KIFER::NewMoveFx9.lost_item(@battle, user)
    return if !item
    # taken back from whoever stole it (a used-up item is in no one's hands)
    if !user.recycleItem
      @battle.eachBattler do |b|
        next if b.index == user.index || !b.item || b.item.id != item
        own = @battle.initialItems[b.index & 1][b.pokemonIndex]
        next if own && GameData::Item.get(own).id == item
        b.item = nil
      end
    end
    user.item = item
    user.setInitialItem(item) if @battle.wildBattle? && !user.initialItem   # kept after the battle, as with Recycle
    user.setRecycleItem(nil)
    user.effects[PBEffects::PickupItem] = nil
    user.effects[PBEffects::PickupUse]  = 0
    @battle.pbDisplay(_INTL("{1} retrieved its {2}!", user.pbThis, user.itemName))
    user.pbHeldItemTriggerCheck
  end

  def pbEndOfMoveUsageEffect(user, targets, numHits, switchedBattlers)
    return if numHits == 0
    KIFER::Fx.switch_out(@battle, user, switchedBattlers)
  end
end

class PokeBattle_Move_KERF15 < PokeBattle_Move   # Magic Powder
  def pbFailsAgainstTarget?(user, target)
    return false if target.canChangeType? && target.pbHasOtherType?(:PSYCHIC)
    @battle.pbDisplay(_INTL("But it failed!"))
    return true
  end

  def pbEffectAgainstTarget(user, target)
    target.pbChangeTypes(:PSYCHIC)
    @battle.pbDisplay(_INTL("{1} transformed into the {2} type!", target.pbThis, GameData::Type.get(:PSYCHIC).name))
  end
end

class PokeBattle_Move_KERF05 < PokeBattle_Move   # Glaive Rush
  def pbEffectAfterAllHits(user, target)
    return if user.fainted? || target.damageState.unaffected
    user.instance_variable_set(:@kifer_mv9_open, true)
  end
end

class PokeBattle_Move_KERF06 < PokeBattle_Move   # Incite
  def pbFailsAgainstTarget?(user, target)
    return false if !target.pbHasType?(:DARK) && target.canChangeType?
    @battle.pbDisplay(_INTL("But it failed!"))
    return true
  end

  def pbEffectAgainstTarget(user, target)
    target.effects[PBEffects::Type3] = :DARK
    KIFER::NewMoveFx9.refresh_types(@battle, target)
    @battle.pbDisplay(_INTL("{1} transformed into the {2} type!", target.pbThis, GameData::Type.get(:DARK).name))
    KIFER::TerrainEnrage.enrage(target)
  end
end

class PokeBattle_Move_KERF07 < PokeBattle_Move   # Party Favors
  def healingMove?; return true; end

  def pbEffectAfterAllHits(user, target)
    return if target.damageState.unaffected
    KIFER::Fx.with_allies(user).each do |b|
      next if b.fainted? || !b.canHeal?
      b.pbRecoverHP((b.totalhp / 4.0).round)
      @battle.pbDisplay(_INTL("{1}'s HP was restored.", b.pbThis))
    end
  end
end

class PokeBattle_Move_KERF08 < PokeBattle_Move   # Septic Switch
  def kifer_suppress?(target)
    return !target.unstoppableAbility? && !target.effects[PBEffects::GastroAcid]
  end

  def pbFailsAgainstTarget?(user, target)
    return false if kifer_suppress?(target) || @battle.pbCanChooseNonActive?(user.index)
    @battle.pbDisplay(_INTL("But it failed!"))
    return true
  end

  def pbEffectAgainstTarget(user, target)
    return if !kifer_suppress?(target)
    target.effects[PBEffects::GastroAcid] = true
    target.effects[PBEffects::Truant] = false
    @battle.pbDisplay(_INTL("{1}'s Ability was suppressed!", target.pbThis))
    target.pbOnAbilityChanged(target.ability)
  end

  def pbEndOfMoveUsageEffect(user, targets, numHits, switchedBattlers)
    return if numHits == 0
    KIFER::Fx.switch_out(@battle, user, switchedBattlers)
  end
end

class PokeBattle_Move_KERF09 < PokeBattle_Move_KERD72   # Tangling Husk
  def kifer_guard; return :silk; end   # contact: Speed -1 (074)

  def pbEffectGeneral(user)
    super
    user.instance_variable_set(:@kifer_mv9_husk, @battle.turnCount)
  end
end

class PokeBattle_Move_KERF10 < PokeBattle_Move   # Terror Locks
  def pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    super
    multipliers[:final_damage_multiplier] *= 1.5 if target.bleeding?
  end

  def pbAdditionalEffect(user, target)
    return if target.damageState.substitute || !KIFER.feature_on?(:bleeding)
    target.pbBleed(user) if target.pbCanBleed?(user, false, self)
  end
end

class PokeBattle_Move_KERF11 < PokeBattle_Move   # Toxic Terrain
  def pbMoveFailed?(user, targets)
    return false if KIFER.feature_on?(:toxic_terrain) && @battle.field.terrain != :Toxic
    @battle.pbDisplay(_INTL("But it failed!"))
    return true
  end

  def pbEffectGeneral(user)
    @battle.pbStartTerrain(user, :Toxic)
  end
end

class PokeBattle_Move_KERF12 < PokeBattle_Move   # Hacksaw
  def pbCalcTypeModSingle(moveType, defType, user, target)
    return Effectiveness::SUPER_EFFECTIVE_ONE if defType == :STEEL
    return super
  end
end

class PokeBattle_Move_KERF13 < PokeBattle_Move_046   # Vexing Void
  def pbBaseAccuracy(user, target)
    return 0 if KIFER::Fog.active?(@battle)
    return super
  end
end

class PokeBattle_Move_KERF14 < PokeBattle_Move_11E   # Waterlog
  def pbFailsAgainstTarget?(user, target); return false; end

  def pbEffectAgainstTarget(user, target)
    later = @battle.choices[target.index][0] == :UseMove && !target.movedThisRound?
    super if later
    rain = [:Rain, :HeavyRain].include?(@battle.pbWeather)
    wet = KIFER::Drench.on_hit(user, target, nil, pbAdditionalEffectChance(user, target, rain ? 50 : 20))
    @battle.pbDisplay(_INTL("But it failed!")) if !later && !wet
  end
end

class PokeBattle_Move
  # Glaive Rush's user takes double from the foe's move
  alias kifer_mv9_pbCalcDamageMultipliers pbCalcDamageMultipliers unless method_defined?(:kifer_mv9_pbCalcDamageMultipliers)
  def pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    kifer_mv9_pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    if target.instance_variable_get(:@kifer_mv9_open) && user.opposes?(target)
      multipliers[:final_damage_multiplier] *= 2
    end
  end
end

class PokeBattle_WeatherMove
  alias kifer_mv9_wm_pbMoveFailed? pbMoveFailed? unless method_defined?(:kifer_mv9_wm_pbMoveFailed?)
  def pbMoveFailed?(user, targets)
    if KIFER::NewMoveFx9.clear_turns(@battle) > 0
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return kifer_mv9_wm_pbMoveFailed?(user, targets)
  end
end

class PokeBattle_Battler
  alias kifer_mv9_pbTypes pbTypes unless method_defined?(:kifer_mv9_pbTypes)
  def pbTypes(withType3 = false)
    ret = kifer_mv9_pbTypes(withType3)
    return ret if !@kifer_mv9_nodark
    return ret if withType3 && @effects[PBEffects::Type3] == :DARK   # Incite
    return ret - [:DARK]
  end

  # a new typing ends "used up its type" (Eclipse; 072's Double Shock), as with Burn Up
  alias kifer_mv9_pbChangeTypes pbChangeTypes unless method_defined?(:kifer_mv9_pbChangeTypes)
  def pbChangeTypes(newType)
    @kifer_mv9_nodark = false
    @kifer_nm5_shocked = false
    kifer_mv9_pbChangeTypes(newType)
  end

  alias kifer_mv9_pbInitEffects pbInitEffects unless method_defined?(:kifer_mv9_pbInitEffects)
  def pbInitEffects(batonPass)
    kifer_mv9_pbInitEffects(batonPass)
    @kifer_mv9_nodark = false
    @kifer_mv9_open = false
    @kifer_mv9_husk = nil
  end

  alias kifer_mv9_pbUseMove pbUseMove unless method_defined?(:kifer_mv9_pbUseMove)
  def pbUseMove(choice, specialUsage = false)
    @kifer_mv9_open = false if !specialUsage
    kifer_mv9_pbUseMove(choice, specialUsage)
  end

  alias kifer_mv9_pbEffectsAfterMove pbEffectsAfterMove unless method_defined?(:kifer_mv9_pbEffectsAfterMove)
  def pbEffectsAfterMove(user, targets, move, numHits)
    if move.damagingMove?
      targets.each do |b|
        next if !b.opposes?(user) || b.damageState.unaffected
        b.instance_variable_set(:@kifer_mv9_open, false)
      end
    end
    kifer_mv9_pbEffectsAfterMove(user, targets, move, numHits)
  end

  # Tangling Husk lets Fire moves through
  alias kifer_mv9_pbSuccessCheckAgainstTarget pbSuccessCheckAgainstTarget unless method_defined?(:kifer_mv9_pbSuccessCheckAgainstTarget)
  def pbSuccessCheckAgainstTarget(move, user, target)
    unless target.instance_variable_get(:@kifer_mv9_husk) == @battle.turnCount &&
           target.effects[PBEffects::Protect] && move.calcType == :FIRE
      return kifer_mv9_pbSuccessCheckAgainstTarget(move, user, target)
    end
    target.effects[PBEffects::Protect] = false
    begin
      return kifer_mv9_pbSuccessCheckAgainstTarget(move, user, target)
    ensure
      target.effects[PBEffects::Protect] = true
    end
  end
end

class PokeBattle_Battle
  # Clear Skies: nothing starts a weather
  alias kifer_mv9_pbStartWeather pbStartWeather unless method_defined?(:kifer_mv9_pbStartWeather)
  def pbStartWeather(user, newWeather, fixedDuration = false, showAnim = true)
    if newWeather != :None && KIFER::NewMoveFx9.clear_turns(self) > 0
      pbHideAbilitySplash(user) if user
      return
    end
    kifer_mv9_pbStartWeather(user, newWeather, fixedDuration, showAnim)
  end

  alias kifer_mv9_pbEndOfRoundPhase pbEndOfRoundPhase unless method_defined?(:kifer_mv9_pbEndOfRoundPhase)
  def pbEndOfRoundPhase
    kifer_mv9_pbEndOfRoundPhase
    return if KIFER::NewMoveFx9.clear_turns(self) == 0
    @kifer_mv9_clear -= 1
    # the area's own weather comes back
    pbStartWeather(nil, @field.defaultWeather) if @kifer_mv9_clear == 0 && @field.defaultWeather != :None
  end
end

class PokeBattle_AI
  alias kifer_mv9_pbGetMoveScoreFunctionCode pbGetMoveScoreFunctionCode unless method_defined?(:kifer_mv9_pbGetMoveScoreFunctionCode)
  def pbGetMoveScoreFunctionCode(score, move, user, target, skill = 100)
    if move && KIFER::NewMoveFx9.useless?(move, user, target)
      return KIFER::AI.demice_on? ? -score : 0
    end
    return kifer_mv9_pbGetMoveScoreFunctionCode(score, move, user, target, skill)
  end

  alias kifer_mv9_pbRoughDamage pbRoughDamage unless method_defined?(:kifer_mv9_pbRoughDamage)
  def pbRoughDamage(move, user, target, *args)
    ret = kifer_mv9_pbRoughDamage(move, user, target, *args)
    return KIFER::NewMoveFx9.ai_damage(ret, move, user, target)
  end

  # Hacksaw's matchup (as 068 does for :super_vs)
  alias kifer_mv9_pbCalcTypeModSingle pbCalcTypeModSingle unless method_defined?(:kifer_mv9_pbCalcTypeModSingle)
  def pbCalcTypeModSingle(moveType, defType, user, target)
    m = defined?(KIFER::AIInnates) ? KIFER::AIInnates.current_move : nil
    return Effectiveness::SUPER_EFFECTIVE_ONE if m && m.function == "KERF12" && defType == :STEEL
    return kifer_mv9_pbCalcTypeModSingle(moveType, defType, user, target)
  end
end

KIFER::AIAs.add(KIFER::NewMoveFx9::AI_AS)   # AI scoring and Enrage wrap (069)

# Magic Powder (its ER data names Soak's effect: Water, no powder)
KIFER::Moves.coded(:MAGICPOWDER, function_code: "KERF15", flags: "bcel")
KIFER::Moves.coded(:CLEARSKIES, function_code: "KERF01")
KIFER::Moves.coded(:CONCOCTION, function_code: "KERF02")
KIFER::Moves.coded(:ECLIPSE, function_code: "KERF03", chance: 0)   # no added effect (Sheer Force)
KIFER::Moves.coded(:FETCH, function_code: "KERF04", target: :User, category: 2)   # power 0: it never deals damage
KIFER::Moves.coded(:GLAIVERUSH, function_code: "KERF05", chance: 0)
KIFER::Moves.coded(:INCITE, function_code: "KERF06")
KIFER::Moves.coded(:PARTYFAVORS, function_code: "KERF07")
KIFER::Moves.coded(:SEPTICSWITCH, function_code: "KERF08", flags: "be")   # ER: Magic Coat and Magic Bounce don't return it
KIFER::Moves.coded(:TANGLINGHUSK, function_code: "KERF09")
KIFER::Moves.coded(:TERRORLOCKS, function_code: "KERF10")
KIFER::Moves.coded(:TOXICTERRAIN, function_code: "KERF11")
KIFER::Moves.coded(:UNSCREW, function_code: "KERF12")
KIFER::Moves.coded(:VEXINGVOID, function_code: "KERF13")
KIFER::Moves.coded(:WATERLOG, function_code: "KERF14", chance: 0)   # rolls its own (50% in rain)
KIFER::Moves.coded(:ICEWALL, function_code: "044", target: :AllNearFoes)   # ER final: Speed -1, both foes
KIFER::Moves.coded(:ATOMICFIRE, :PSYCHOWAVE, function_code: "0FC")
KIFER::Moves.coded(:SEISMICSLAM, function_code: "0FB")
KIFER::Moves.coded(:CHLOROBLAST, function_code: "KERD24")
KIFER::Moves.coded(:RAINFLUSH, function_code: "03C", chance: 0)
KIFER::Moves.coded(:POCKETSAND, function_code: "047")
KIFER::Moves.coded(:SHOTPUT, function_code: "044")
KIFER::Moves.coded(:RUMBLEKICK, function_code: "042")
KIFER::Moves.coded(:SPREADBOMB, function_code: "00A")
KIFER::Moves.coded(:BALLTOSS, function_code: "00F")
KIFER::Moves.coded(:OBSCUREDSHOT, function_code: "116")
KIFER::Moves.coded(:FIVESTARFURY, function_code: "0C0")
KIFER::Moves.coded(:SUPERSONICSHOT, function_code: "0A0")
KIFER::Moves.coded(:DRAGONDASH, :GODSPEED, :SKYQUAKE, function_code: "000")
KIFER::NewMoves.register   # in the game now (064)
