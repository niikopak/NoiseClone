-- 05_menu.lua: Пресеты и интерфейс меню настроек мода
local nextMenuIndex = 0
local menuIdx = {}

local function reg_menu_idx(key)
    local idx = nextMenuIndex
    nextMenuIndex = nextMenuIndex + 1
    menuIdx[key] = idx
    return idx
end

function sync_menu_ui()
    if mod_menu_set_slider_value ~= nil then
        if menuIdx.musicVolume ~= nil then
            mod_menu_set_slider_value(menuIdx.musicVolume, math.floor(draft.musicVolume * 100 + 0.5))
        end
        if menuIdx.blackModeMinKicks ~= nil then
            mod_menu_set_slider_value(menuIdx.blackModeMinKicks, draft.blackModeMinKicks)
        end
        if menuIdx.blackModeMaxKicks ~= nil then
            mod_menu_set_slider_value(menuIdx.blackModeMaxKicks, draft.blackModeMaxKicks)
        end
        if menuIdx.blackCloneSpeed ~= nil then
            mod_menu_set_slider_value(menuIdx.blackCloneSpeed, math.floor(draft.blackCloneSpeed + 0.5))
        end
        if menuIdx.blackLungeSpeed ~= nil then
            mod_menu_set_slider_value(menuIdx.blackLungeSpeed, math.floor((draft.blackLungeSpeed or 36.0) + 0.5))
        end
        if menuIdx.blackLungeCooldown ~= nil then
            mod_menu_set_slider_value(menuIdx.blackLungeCooldown, draft.blackLungeCooldown or 140)
        end
        if menuIdx.blackLungeStunFrames ~= nil then
            mod_menu_set_slider_value(menuIdx.blackLungeStunFrames, draft.blackLungeStunFrames or 55)
        end
        if menuIdx.eyeWarningFrames ~= nil then
            mod_menu_set_slider_value(menuIdx.eyeWarningFrames, draft.eyeWarningFrames)
        end
        if menuIdx.eyeOpenFrames ~= nil then
            mod_menu_set_slider_value(menuIdx.eyeOpenFrames, math.floor((draft.eyeOpenFrames or 135) / 30 + 0.5))
        end
        if menuIdx.hallucinationEscalationSeconds ~= nil then
            mod_menu_set_slider_value(menuIdx.hallucinationEscalationSeconds, draft.hallucinationEscalationSeconds or 20)
        end
        if menuIdx.rageKickSpeedBonus ~= nil then
            mod_menu_set_slider_value(menuIdx.rageKickSpeedBonus, math.floor(draft.rageKickSpeedBonus * 100 + 0.5))
        end
        if menuIdx.kickStunFrames ~= nil then
            mod_menu_set_slider_value(menuIdx.kickStunFrames, draft.kickStunFrames)
        end
        if menuIdx.kickRagePenaltyFrames ~= nil then
            mod_menu_set_slider_value(menuIdx.kickRagePenaltyFrames, math.floor(draft.kickRagePenaltyFrames / 30 + 0.5))
        end
        if menuIdx.delayFrames ~= nil then
            mod_menu_set_slider_value(menuIdx.delayFrames, draft.delayFrames)
        end
        if menuIdx.killRadius ~= nil then
            mod_menu_set_slider_value(menuIdx.killRadius, draft.killRadius)
        end
        if menuIdx.baseSlowdown ~= nil then
            mod_menu_set_slider_value(menuIdx.baseSlowdown, math.floor(draft.baseSlowdown * 100 + 0.5))
        end
        if menuIdx.chaseExtraSpeed ~= nil then
            mod_menu_set_slider_value(menuIdx.chaseExtraSpeed, math.floor(draft.chaseExtraSpeed * 100 + 0.5))
        end
        if menuIdx.rageTimeFrames ~= nil then
            mod_menu_set_slider_value(menuIdx.rageTimeFrames, math.floor(draft.rageTimeFrames / 30 + 0.5))
        end
        if menuIdx.rageExtraSpeed ~= nil then
            mod_menu_set_slider_value(menuIdx.rageExtraSpeed, math.floor(draft.rageExtraSpeed * 100 + 0.5))
        end
        if menuIdx.waterSlowdown ~= nil then
            mod_menu_set_slider_value(menuIdx.waterSlowdown, math.floor(draft.waterSlowdown * 100 + 0.5))
        end
        if menuIdx.nerfSlowdownFactor ~= nil then
            mod_menu_set_slider_value(menuIdx.nerfSlowdownFactor,
                math.floor((draft.nerfSlowdownFactor or 0.72) * 100 + 0.5))
        end
        if menuIdx.shakeRadius ~= nil then
            mod_menu_set_slider_value(menuIdx.shakeRadius, draft.shakeRadius)
        end
        if menuIdx.staticNoiseRadius ~= nil then
            mod_menu_set_slider_value(menuIdx.staticNoiseRadius, draft.staticNoiseRadius)
        end
        if menuIdx.rainbowSpeed ~= nil then
            mod_menu_set_slider_value(menuIdx.rainbowSpeed, math.floor((draft.rainbowSpeed or 52.0) + 0.5))
        end
        if menuIdx.rainbowLungeSpeed ~= nil then
            mod_menu_set_slider_value(menuIdx.rainbowLungeSpeed, math.floor((draft.rainbowLungeSpeed or 48.0) + 0.5))
        end
        if menuIdx.rainbowLungeCooldown ~= nil then
            mod_menu_set_slider_value(menuIdx.rainbowLungeCooldown, draft.rainbowLungeCooldown or 105)
        end
        if menuIdx.rainbowBeamCooldown ~= nil then
            mod_menu_set_slider_value(menuIdx.rainbowBeamCooldown,
                math.floor((draft.rainbowBeamCooldown or 120) / 30 + 0.5))
        end
        if menuIdx.rainbowBeamCount ~= nil then
            mod_menu_set_slider_value(menuIdx.rainbowBeamCount, draft.rainbowBeamCount or 3)
        end
        if menuIdx.randomModeIntervalSec ~= nil then
            mod_menu_set_slider_value(menuIdx.randomModeIntervalSec, draft.randomModeIntervalSec or 20)
        end
        if menuIdx.stopSilhouetteDurationSec ~= nil then
            mod_menu_set_slider_value(menuIdx.stopSilhouetteDurationSec, draft.stopSilhouetteDurationSec or 12)
        end
        if menuIdx.cloneHeightOffset ~= nil then
            mod_menu_set_slider_value(menuIdx.cloneHeightOffset, draft.cloneHeightOffset or 50)
        end
    end

    if mod_menu_set_checkbox_value ~= nil then
        if menuIdx.cloneEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.cloneEnabled, draft.cloneEnabled)
        end
        if menuIdx.grabSilhouetteEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.grabSilhouetteEnabled, draft.grabSilhouetteEnabled)
        end
        if menuIdx.canKickClone ~= nil then
            mod_menu_set_checkbox_value(menuIdx.canKickClone, draft.canKickClone)
        end
        if menuIdx.groundPoundBuff ~= nil then
            mod_menu_set_checkbox_value(menuIdx.groundPoundBuff, draft.groundPoundBuff)
        end
        if menuIdx.blackModeEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.blackModeEnabled, draft.blackModeEnabled)
        end
        if menuIdx.perpetualBlackMode ~= nil then
            mod_menu_set_checkbox_value(menuIdx.perpetualBlackMode, draft.perpetualBlackMode)
        end
        if menuIdx.blackLungeEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.blackLungeEnabled, draft.blackLungeEnabled)
        end
        if menuIdx.rageAllowed ~= nil then
            mod_menu_set_checkbox_value(menuIdx.rageAllowed, draft.rageAllowed)
        end
        if menuIdx.perpetualRage ~= nil then
            mod_menu_set_checkbox_value(menuIdx.perpetualRage, draft.perpetualRage)
        end
        if menuIdx.ragePauses ~= nil then
            mod_menu_set_checkbox_value(menuIdx.ragePauses, draft.ragePauses)
        end
        if menuIdx.nerfCannons ~= nil then
            mod_menu_set_checkbox_value(menuIdx.nerfCannons, draft.nerfCannons)
        end
        if menuIdx.nerfWater ~= nil then
            mod_menu_set_checkbox_value(menuIdx.nerfWater, draft.nerfWater)
        end
        if menuIdx.nerfEyePush ~= nil then
            mod_menu_set_checkbox_value(menuIdx.nerfEyePush, draft.nerfEyePush)
        end
        if menuIdx.musicEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.musicEnabled, draft.musicEnabled)
        end
        if menuIdx.shakeEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.shakeEnabled, draft.shakeEnabled)
        end
        if menuIdx.staticNoiseEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.staticNoiseEnabled, draft.staticNoiseEnabled)
        end
        if menuIdx.duoProblemsEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.duoProblemsEnabled, draft.duoProblemsEnabled)
        end
        if menuIdx.duoProblemsRage ~= nil then
            mod_menu_set_checkbox_value(menuIdx.duoProblemsRage, draft.duoProblemsRage)
        end
        if menuIdx.rainbowModeEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.rainbowModeEnabled, draft.rainbowModeEnabled)
        end
        if menuIdx.randomModeEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.randomModeEnabled, draft.randomModeEnabled)
        end
    end
end

-- Текстовые описания пресетов для всплывающего окна поверх меню DJUI
PRESET_INFO = {
    ["Easy"] = {
        title = "EASY MODE",
        desc = "Slow chase with strong nerfs on ledges, trees, and water.",
        disabled = "Disabled: Rage Mode, Black Mode Lunges, Random Black Mode"
    },
    ["Normal"] = {
        title = "NORMAL MODE",
        desc = "Balanced default settings. Rage triggers over time; Black Clone lunges occasionally.",
        disabled = "Disabled: Random Black Mode"
    },
    ["Hard"] = {
        title = "HARD MODE",
        desc = "Fast Rage buildup, shorter stuns, faster Black Mode lunges, weaker slowdown nerfs.",
        disabled = "Disabled: Random Black Mode"
    },
    ["Very Hard"] = {
        title = "VERY HARD MODE",
        desc = "Perpetual Rage Mode + aggressive Black Mode lunges with short recovery.",
        disabled = "Disabled: Ledge/Tree/Water Slowdowns"
    },
    ["Impossible"] = {
        title = "IMPOSSIBLE MODE",
        desc = "Perpetual Rage + Random Black Mode + relentless lunges.",
        disabled = "Disabled: Kicks/Stuns, Rage Pauses, All Slowdown Nerfs"
    },
    ["Custom"] = {
        title = "CUSTOM SETTINGS",
        desc = "Manually configured clone parameters.",
        disabled = "Check individual toggles in menu"
    }
}

function load_preset_into_draft(presetKey)
    for k, v in pairs(DEFAULT_CFG) do
        draft[k] = v
    end

    if presetKey == "easy" then
        selectedPresetName = "Easy"
        draft.delayFrames = 85
        draft.baseSlowdown = 0.30
        draft.chaseExtraSpeed = 0.25
        draft.rageAllowed = false
        draft.perpetualRage = false
        draft.canKickClone = true
        draft.kickStunFrames = 75
        draft.blackLungeEnabled = false
        draft.nerfCannons = true
        draft.nerfWater = true
        draft.nerfEyePush = true
        draft.waterSlowdown = 0.65
        draft.nerfSlowdownFactor = 0.88
        draft.randomBlackModeChance = 0.0

    elseif presetKey == "normal" then
        selectedPresetName = "Normal"
        draft.blackLungeEnabled = true
        draft.blackLungeSpeed = 34.0
        draft.blackLungeCooldown = 150
        draft.blackLungeStunFrames = 65

    elseif presetKey == "hard" then
        selectedPresetName = "Hard"
        draft.delayFrames = 48
        draft.baseSlowdown = 0.0
        draft.chaseExtraSpeed = 0.60
        draft.rageAllowed = true
        draft.perpetualRage = false
        draft.rageTimeFrames = 360
        draft.rageExtraSpeed = 0.70
        draft.rageKickSpeedBonus = 0.14
        draft.ragePauseMult = 0.65
        draft.canKickClone = true
        draft.kickStunFrames = 28
        draft.eyeWarningFrames = 32
        draft.blackLungeEnabled = true
        draft.blackCloneSpeed = 85.0
        draft.blackLungeSpeed = 95.0
        draft.blackLungeCooldown = 85
        draft.blackLungeStunFrames = 35
        draft.nerfCannons = true
        draft.nerfWater = true
        draft.nerfEyePush = true
        draft.waterSlowdown = 0.25
        draft.nerfSlowdownFactor = 0.35
        draft.randomBlackModeChance = 0.0

    elseif presetKey == "very_hard" then
        selectedPresetName = "Very Hard"
        draft.delayFrames = 38
        draft.baseSlowdown = 0.0
        draft.rageAllowed = true
        draft.perpetualRage = true
        draft.rageExtraSpeed = 0.85
        draft.rageKickSpeedBonus = 0.18
        draft.ragePauseMult = 0.40
        draft.canKickClone = true
        draft.kickStunFrames = 25
        draft.blackModeMinKicks = 2
        draft.blackModeMaxKicks = 4
        draft.eyeWarningFrames = 26
        draft.blackLungeEnabled = true
        draft.blackCloneSpeed = 110.0
        draft.blackLungeSpeed = 120.0
        draft.blackLungeCooldown = 55
        draft.blackLungeStunFrames = 24
        draft.nerfCannons = true
        draft.nerfWater = false
        draft.nerfEyePush = true
        draft.waterSlowdown = 0.0
        draft.nerfSlowdownFactor = 0.0
        draft.randomBlackModeChance = 0.0

    elseif presetKey == "impossible" then
        selectedPresetName = "Impossible"
        draft.delayFrames = 30
        draft.baseSlowdown = 0.0
        draft.rageAllowed = true
        draft.perpetualRage = true
        draft.rageExtraSpeed = 1.05
        draft.ragePauses = false
        draft.ragePauseMult = 0.25
        draft.blackModeEnabled = true
        draft.randomBlackModeChance = 0.05
        draft.eyeWarningFrames = 20
        draft.blackLungeEnabled = true
        draft.blackCloneSpeed = 130.0
        draft.blackLungeSpeed = 150.0
        draft.blackLungeCooldown = 35 -- Почти без передышек между наскоками (~1.1 сек)
        draft.blackLungeStunFrames = 15 -- Очень быстрое восстановление после пинка (0.5 сек)
        draft.canKickClone = false
        draft.nerfCannons = true
        draft.nerfWater = false
        draft.nerfEyePush = false
        draft.waterSlowdown = 0.0
        draft.nerfSlowdownFactor = 0.0
    end
    sync_menu_ui()
    local info = PRESET_INFO[selectedPresetName]
    if info ~= nil and djui_popup_create ~= nil then
        djui_popup_create(string.format("[%s] - Press [APPLY SETTINGS]\n%s\n%s", info.title, info.desc, info.disabled),
            4)
    end
end
-- 1. Кнопки пресетов
if hook_mod_menu_button ~= nil then
    reg_menu_idx("presetEasy")
    hook_mod_menu_button("Preset: Easy", function()
        load_preset_into_draft("easy")
    end)
    reg_menu_idx("presetNormal")
    hook_mod_menu_button("Preset: Normal", function()
        load_preset_into_draft("normal")
    end)
    reg_menu_idx("presetHard")
    hook_mod_menu_button("Preset: Hard", function()
        load_preset_into_draft("hard")
    end)
    reg_menu_idx("presetVeryHard")
    hook_mod_menu_button("Preset: Very Hard", function()
        load_preset_into_draft("very_hard")
    end)
    reg_menu_idx("presetImpossible")
    hook_mod_menu_button("Preset: Impossible", function()
        load_preset_into_draft("impossible")
    end)
    reg_menu_idx("applyTop")
    hook_mod_menu_button(">>> APPLY SETTINGS <<<", function()
        apply_draft_settings()
    end)
end
-- 2. Чекбоксы
if hook_mod_menu_checkbox ~= nil then
    reg_menu_idx("cloneEnabled")
    hook_mod_menu_checkbox("Enable Noise Clone", draft.cloneEnabled, function(_, val)
        draft.cloneEnabled = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("grabSilhouetteEnabled")
    hook_mod_menu_checkbox("Grab Animation & Blue STOP Silhouette (All Players)", draft.grabSilhouetteEnabled, function(_, val)
        draft.grabSilhouetteEnabled = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("cloneHeightOffset")
    hook_mod_menu_slider("Model Height Offset (50=Default, 0=Feet)", draft.cloneHeightOffset or 50, 0, 100, function(_, val)
        draft.cloneHeightOffset = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("canKickClone")
    hook_mod_menu_checkbox("Allow Kicking Clone", draft.canKickClone, function(_, val)
        draft.canKickClone = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("rageAllowed")
    hook_mod_menu_checkbox("Allow Rage Mode", draft.rageAllowed, function(_, val)
        draft.rageAllowed = val
        selectedPresetName = "Custom"
        if not val and draft.perpetualRage then
            draft.perpetualRage = false
            if mod_menu_set_checkbox_value ~= nil then
                mod_menu_set_checkbox_value(menuIdx.perpetualRage, false)
            end
        end
    end)
    reg_menu_idx("perpetualRage")
    hook_mod_menu_checkbox("Perpetual Rage Mode (Always Red)", draft.perpetualRage, function(_, val)
        draft.perpetualRage = val
        selectedPresetName = "Custom"
        if val and not draft.rageAllowed then
            draft.rageAllowed = true
            if mod_menu_set_checkbox_value ~= nil then
                mod_menu_set_checkbox_value(menuIdx.rageAllowed, true)
            end
        end
    end)
    reg_menu_idx("blackModeEnabled")
    hook_mod_menu_checkbox("Allow Black Mode (Rage Kicks + Eye)", draft.blackModeEnabled, function(_, val)
        draft.blackModeEnabled = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("perpetualBlackMode")
    hook_mod_menu_checkbox("Perpetual Black Mode (Always Dark + Eye)", draft.perpetualBlackMode, function(_, val)
        draft.perpetualBlackMode = val
        selectedPresetName = "Custom"
        if val and not draft.blackModeEnabled then
            draft.blackModeEnabled = true
            if mod_menu_set_checkbox_value ~= nil then
                mod_menu_set_checkbox_value(menuIdx.blackModeEnabled, true)
            end
        end
    end)
    reg_menu_idx("rainbowModeEnabled")
    hook_mod_menu_checkbox("Rainbow Mode (Star Power + Flight + Ground Beams)", draft.rainbowModeEnabled,
        function(_, val)
            draft.rainbowModeEnabled = val
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("randomModeEnabled")
    hook_mod_menu_checkbox("Chaos Randomize Mode (Mutate All Settings)", draft.randomModeEnabled, function(_, val)
        draft.randomModeEnabled = val
    end)
    reg_menu_idx("blackLungeEnabled")
    hook_mod_menu_checkbox("Black Mode: Lunge Attacks (Closed Eye)", draft.blackLungeEnabled, function(_, val)
        draft.blackLungeEnabled = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("duoProblemsEnabled")
    hook_mod_menu_checkbox("Black Mode: Duo Problems (2nd Clone)", draft.duoProblemsEnabled, function(_, val)
        draft.duoProblemsEnabled = val
        selectedPresetName = "Custom"
    end)

    reg_menu_idx("duoProblemsRage")
    hook_mod_menu_checkbox("Duo Problems: 2nd Clone in Rage Mode", draft.duoProblemsRage, function(_, val)
        draft.duoProblemsRage = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("groundPoundBuff")
    hook_mod_menu_checkbox("Ground Pound Buff (Rising Miss Chance)", draft.groundPoundBuff, function(_, val)
        draft.groundPoundBuff = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("ragePauses")
    hook_mod_menu_checkbox("Rage Mode Brief Pauses", draft.ragePauses, function(_, val)
        draft.ragePauses = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("nerfCannons")
    hook_mod_menu_checkbox("Nerf: No Damage in Cannons", draft.nerfCannons, function(_, val)
        draft.nerfCannons = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("nerfWater")
    hook_mod_menu_checkbox("Nerf: Slowdown in Water", draft.nerfWater, function(_, val)
        draft.nerfWater = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("nerfEyePush")
    hook_mod_menu_checkbox("Nerf: Ignore External Push (Eye)", draft.nerfEyePush, function(_, val)
        draft.nerfEyePush = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("musicEnabled")
    hook_mod_menu_checkbox("Stage Chase Music (normal/rage/black)", draft.musicEnabled, function(_, val)
        draft.musicEnabled = val
    end)
    reg_menu_idx("shakeEnabled")
    hook_mod_menu_checkbox("Proximity Camera Shake", draft.shakeEnabled, function(_, val)
        draft.shakeEnabled = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("staticNoiseEnabled")
    hook_mod_menu_checkbox("Proximity Screen Static Noise", draft.staticNoiseEnabled, function(_, val)
        draft.staticNoiseEnabled = val
        selectedPresetName = "Custom"
    end)
end
-- 3. Ползунки
if hook_mod_menu_slider ~= nil then
    reg_menu_idx("musicVolume")
    hook_mod_menu_slider("Music Volume (%)", math.floor(draft.musicVolume * 100), 0, 100, function(_, val)
        draft.musicVolume = val / 100.0
    end)
    reg_menu_idx("blackModeMinKicks")
    hook_mod_menu_slider("Black Mode Min Rage Kicks", draft.blackModeMinKicks, 1, 20, function(_, val)
        draft.blackModeMinKicks = val
        if draft.blackModeMaxKicks < val then
            draft.blackModeMaxKicks = val
            if mod_menu_set_slider_value ~= nil then
                mod_menu_set_slider_value(menuIdx.blackModeMaxKicks, val)
            end
        end
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("blackModeMaxKicks")
    hook_mod_menu_slider("Black Mode Max Rage Kicks", draft.blackModeMaxKicks, 1, 20, function(_, val)
        draft.blackModeMaxKicks = val
        if draft.blackModeMinKicks > val then
            draft.blackModeMinKicks = val
            if mod_menu_set_slider_value ~= nil then
                mod_menu_set_slider_value(menuIdx.blackModeMinKicks, val)
            end
        end
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("blackCloneSpeed")
    hook_mod_menu_slider("Black Clone Run Speed", math.floor(draft.blackCloneSpeed), 20, 150, function(_, val)
        draft.blackCloneSpeed = val * 1.0
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("blackLungeSpeed")
    hook_mod_menu_slider("Black Mode Lunge Speed", math.floor(draft.blackLungeSpeed or 36), 15, 150, function(_, val)
        draft.blackLungeSpeed = val * 1.0
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("blackLungeCooldown")
    hook_mod_menu_slider("Black Mode Lunge Cooldown (Frames)", draft.blackLungeCooldown or 140, 20, 300,
        function(_, val)
            draft.blackLungeCooldown = val
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("blackLungeStunFrames")
    hook_mod_menu_slider("Black Mode Lunge Recovery (Frames)", draft.blackLungeStunFrames or 55, 10, 150,
        function(_, val)
            draft.blackLungeStunFrames = val
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("eyeWarningFrames")
    hook_mod_menu_slider("Eye Warning Time (Frames, 30=1s)", draft.eyeWarningFrames, 15, 90, function(_, val)
        draft.eyeWarningFrames = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("eyeOpenFrames")
    hook_mod_menu_slider("Eye Open Duration (Seconds)", math.floor((draft.eyeOpenFrames or 135) / 30 + 0.5), 1, 10,
        function(_, val)
            draft.eyeOpenFrames = val * 30
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("hallucinationEscalationSeconds")
    hook_mod_menu_slider("Black Mode: Hallucinations Every (Sec)", draft.hallucinationEscalationSeconds or 20, 5, 90,
        function(_, val)
            draft.hallucinationEscalationSeconds = val
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("rageKickSpeedBonus")
    hook_mod_menu_slider("Rage Kick Speed Bonus (%)", math.floor(draft.rageKickSpeedBonus * 100), 0, 40,
        function(_, val)
            draft.rageKickSpeedBonus = val / 100.0
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("kickStunFrames")
    hook_mod_menu_slider("Kick Stun Duration (Frames, 30=1s)", draft.kickStunFrames, 15, 180, function(_, val)
        draft.kickStunFrames = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("kickRagePenaltyFrames")
    hook_mod_menu_slider("Kick Rage Timer Reduction (Seconds)", math.floor(draft.kickRagePenaltyFrames / 30), 0, 30,
        function(_, val)
            draft.kickRagePenaltyFrames = val * 30
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("delayFrames")
    hook_mod_menu_slider("Spawn Delay (Frames, 30=1s)", draft.delayFrames, 0, 180, function(_, val)
        draft.delayFrames = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("killRadius")
    hook_mod_menu_slider("Kill Radius", draft.killRadius, 30, 150, function(_, val)
        draft.killRadius = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("baseSlowdown")
    hook_mod_menu_slider("Base Slowdown (%)", math.floor(draft.baseSlowdown * 100), 0, 60, function(_, val)
        draft.baseSlowdown = val / 100.0
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("chaseExtraSpeed")
    hook_mod_menu_slider("Blue Chase Extra Speed (%)", math.floor(draft.chaseExtraSpeed * 100), 0, 100, function(_, val)
        draft.chaseExtraSpeed = val / 100.0
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("rageTimeFrames")
    hook_mod_menu_slider("Rage Time (Seconds)", math.floor(draft.rageTimeFrames / 30), 5, 180, function(_, val)
        draft.rageTimeFrames = val * 30
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("rageExtraSpeed")
    hook_mod_menu_slider("Rage Extra Speed (%)", math.floor(draft.rageExtraSpeed * 100), 0, 120, function(_, val)
        draft.rageExtraSpeed = val / 100.0
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("waterSlowdown")
    hook_mod_menu_slider("Water Slowdown (%)", math.floor(draft.waterSlowdown * 100), 0, 75, function(_, val)
        draft.waterSlowdown = val / 100.0
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("nerfSlowdownFactor")
    hook_mod_menu_slider("Nerfs Slowdown % (0 = Off)", math.floor((draft.nerfSlowdownFactor or 0.72) * 100), 0, 95,
        function(_, val)
            draft.nerfSlowdownFactor = val / 100.0
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("shakeRadius")
    hook_mod_menu_slider("Camera Shake Radius", draft.shakeRadius, 100, 2000, function(_, val)
        draft.shakeRadius = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("staticNoiseRadius")
    hook_mod_menu_slider("Static Noise Radius", draft.staticNoiseRadius, 100, 2500, function(_, val)
        draft.staticNoiseRadius = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("rainbowSpeed")
    hook_mod_menu_slider("Rainbow Mode Run Speed", math.floor(draft.rainbowSpeed or 52), 20, 150, function(_, val)
        draft.rainbowSpeed = val * 1.0
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("rainbowLungeSpeed")
    hook_mod_menu_slider("Rainbow Mode Lunge Speed", math.floor(draft.rainbowLungeSpeed or 48), 15, 150,
        function(_, val)
            draft.rainbowLungeSpeed = val * 1.0
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("rainbowLungeCooldown")
    hook_mod_menu_slider("Rainbow Mode Lunge Cooldown (Frames)", draft.rainbowLungeCooldown or 105, 20, 300,
        function(_, val)
            draft.rainbowLungeCooldown = val
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("rainbowBeamCooldown")
    hook_mod_menu_slider("Rainbow Ground Beams Interval (Sec)",
        math.floor((draft.rainbowBeamCooldown or 120) / 30 + 0.5), 2, 15, function(_, val)
            draft.rainbowBeamCooldown = val * 30
            selectedPresetName = "Custom"
        end)
    reg_menu_idx("rainbowBeamCount")
    hook_mod_menu_slider("Rainbow Ground Beams Count", draft.rainbowBeamCount or 3, 1, 8, function(_, val)
        draft.rainbowBeamCount = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("randomModeIntervalSec")
    hook_mod_menu_slider("Chaos Randomize Interval (Seconds)", draft.randomModeIntervalSec or 20, 5, 120, function(_, val)
        draft.randomModeIntervalSec = val
    end)
    reg_menu_idx("stopSilhouetteDurationSec")
    hook_mod_menu_slider("Blue STOP Silhouette Duration (Seconds)", draft.stopSilhouetteDurationSec or 12, 3, 45, function(_, val)
        draft.stopSilhouetteDurationSec = val
        selectedPresetName = "Custom"
    end)
end
-- 4. Кнопки снизу
if hook_mod_menu_button ~= nil then
    reg_menu_idx("applyBottom")
    hook_mod_menu_button(">>> APPLY SETTINGS <<<", function()
        apply_draft_settings()
    end)
    reg_menu_idx("resetPos")
    hook_mod_menu_button("Reset Clone Position", function()
        reset_clone()
    end)
    reg_menu_idx("restartMusic")
    hook_mod_menu_button("Restart Stage Music", function()
        restart_current_stream()
    end)
    reg_menu_idx("resetSettings")
    hook_mod_menu_button("Reset All Settings to Default", function()
        if reset_settings_to_default ~= nil then
            reset_settings_to_default()
        end
    end)
end
