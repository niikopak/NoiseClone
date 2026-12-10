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
        if menuIdx.eyeWarningFrames ~= nil then
            mod_menu_set_slider_value(menuIdx.eyeWarningFrames, draft.eyeWarningFrames)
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
    end

    if mod_menu_set_checkbox_value ~= nil then
        if menuIdx.cloneEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.cloneEnabled, draft.cloneEnabled)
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
        if menuIdx.rageAllowed ~= nil then
            mod_menu_set_checkbox_value(menuIdx.rageAllowed, draft.rageAllowed)
        end
        if menuIdx.perpetualRage ~= nil then
            mod_menu_set_checkbox_value(menuIdx.perpetualRage, draft.perpetualRage)
        end
        if menuIdx.ragePauses ~= nil then
            mod_menu_set_checkbox_value(menuIdx.ragePauses, draft.ragePauses)
        end
        if menuIdx.nerfTrees ~= nil then
            mod_menu_set_checkbox_value(menuIdx.nerfTrees, draft.nerfTrees)
        end
        if menuIdx.nerfCannons ~= nil then
            mod_menu_set_checkbox_value(menuIdx.nerfCannons, draft.nerfCannons)
        end
        if menuIdx.nerfDoorsDialogs ~= nil then
            mod_menu_set_checkbox_value(menuIdx.nerfDoorsDialogs, draft.nerfDoorsDialogs)
        end
        if menuIdx.nerfWater ~= nil then
            mod_menu_set_checkbox_value(menuIdx.nerfWater, draft.nerfWater)
        end
        if menuIdx.musicEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.musicEnabled, draft.musicEnabled)
        end
        if menuIdx.perpetualBlackMode ~= nil then
            mod_menu_set_checkbox_value(menuIdx.perpetualBlackMode, draft.perpetualBlackMode)
        end
        if menuIdx.nerfEyePush ~= nil then
            mod_menu_set_checkbox_value(menuIdx.nerfEyePush, draft.nerfEyePush)
        end
        if menuIdx.shakeEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.shakeEnabled, draft.shakeEnabled)
        end
        if menuIdx.shakeRadius ~= nil then
            mod_menu_set_slider_value(menuIdx.shakeRadius, draft.shakeRadius)
        end
        if menuIdx.staticNoiseEnabled ~= nil then
            mod_menu_set_checkbox_value(menuIdx.staticNoiseEnabled, draft.staticNoiseEnabled)
        end
        if menuIdx.staticNoiseRadius ~= nil then
            mod_menu_set_slider_value(menuIdx.staticNoiseRadius, draft.staticNoiseRadius)
        end
    end

    if mod_menu_set_inputbox_value ~= nil and menuIdx.playlistText ~= nil then
        mod_menu_set_inputbox_value(menuIdx.playlistText, draft.playlistText or "")
    end
end

local function load_preset_into_draft(presetKey, label)
    selectedPresetName = label

    if presetKey == "easy" then
        -- Лёгкий: большая задержка, сильные нёрфы, медленный клон, без Rage и без Black Mode
        draft.cloneEnabled = true
        draft.canKickClone = true
        draft.groundPoundBuff = true
        draft.blackModeEnabled = false
        draft.perpetualBlackMode = false
        draft.blackModeMinKicks = 8
        draft.blackModeMaxKicks = 12
        draft.blackCloneSpeed = 28.0
        draft.eyeWarningFrames = 55
        draft.rageKickSpeedBonus = 0.05
        draft.kickStunFrames = 90
        draft.kickRagePenaltyFrames = 60
        draft.rageAllowed = false
        draft.perpetualRage = false
        draft.ragePauses = true
        draft.nerfTrees = true
        draft.nerfCannons = true
        draft.nerfDoorsDialogs = true
        draft.nerfWater = true
        draft.nerfEyePush = true
        draft.delayFrames = 110
        draft.killRadius = 60
        draft.chaseRadius = 1600
        draft.catchupRadius = 550
        draft.baseSlowdown = 0.25
        draft.chaseExtraSpeed = 0.12
        draft.rageTimeFrames = 2400
        draft.rageExtraSpeed = 0.30
        draft.waterSlowdown = 0.45
    elseif presetKey == "normal" then
        -- Нормальный: стандартный баланс, все нёрфы активны, Black Mode после 5-10 пинков
        draft.cloneEnabled = true
        draft.canKickClone = true
        draft.groundPoundBuff = true
        draft.blackModeEnabled = true
        draft.perpetualBlackMode = false
        draft.blackModeMinKicks = 5
        draft.blackModeMaxKicks = 10
        draft.blackCloneSpeed = 40.0
        draft.eyeWarningFrames = 36
        draft.rageKickSpeedBonus = 0.12
        draft.kickStunFrames = 55
        draft.kickRagePenaltyFrames = 150
        draft.rageAllowed = true
        draft.perpetualRage = false
        draft.ragePauses = true
        draft.nerfTrees = true
        draft.nerfCannons = true
        draft.nerfDoorsDialogs = true
        draft.nerfWater = true
        draft.nerfEyePush = true
        draft.delayFrames = 60
        draft.killRadius = 75
        draft.chaseRadius = 1200
        draft.catchupRadius = 450
        draft.baseSlowdown = 0.0
        draft.chaseExtraSpeed = 0.35
        draft.rageTimeFrames = 1350
        draft.rageExtraSpeed = 0.55
        draft.waterSlowdown = 0.25
    elseif presetKey == "hard" then
        -- Сложный: короткая задержка, быстрый вход в Rage (15 сек), Black Mode через 3-6 пинков, часть нёрфов отключена
        draft.cloneEnabled = true
        draft.canKickClone = true
        draft.groundPoundBuff = true
        draft.blackModeEnabled = true
        draft.perpetualBlackMode = false
        draft.blackModeMinKicks = 3
        draft.blackModeMaxKicks = 6
        draft.blackCloneSpeed = 50.0
        draft.eyeWarningFrames = 26
        draft.rageKickSpeedBonus = 0.18
        draft.kickStunFrames = 35
        draft.kickRagePenaltyFrames = 240
        draft.rageAllowed = true
        draft.perpetualRage = false
        draft.ragePauses = true
        draft.nerfTrees = true
        draft.nerfCannons = false
        draft.nerfDoorsDialogs = true
        draft.nerfWater = false
        draft.nerfEyePush = true
        draft.delayFrames = 35
        draft.killRadius = 85
        draft.chaseRadius = 850
        draft.catchupRadius = 320
        draft.baseSlowdown = 0.0
        draft.chaseExtraSpeed = 0.55
        draft.rageTimeFrames = 450
        draft.rageExtraSpeed = 0.80
        draft.waterSlowdown = 0.0
    elseif presetKey == "impossible" then
        -- Невозможный: вечный Rage с 1-й секунды, нельзя пинать, все нёрфы выключены, минимальная задержка
        draft.cloneEnabled = true
        draft.canKickClone = false
        draft.groundPoundBuff = false
        draft.blackModeEnabled = true
        draft.perpetualBlackMode = false
        draft.blackModeMinKicks = 2
        draft.blackModeMaxKicks = 4
        draft.blackCloneSpeed = 60.0
        draft.eyeWarningFrames = 18
        draft.rageKickSpeedBonus = 0.25
        draft.kickStunFrames = 20
        draft.kickRagePenaltyFrames = 360
        draft.rageAllowed = true
        draft.perpetualRage = true
        draft.ragePauses = false
        draft.nerfTrees = false
        draft.nerfCannons = false
        draft.nerfDoorsDialogs = false
        draft.nerfWater = false
        draft.nerfEyePush = false
        draft.delayFrames = 20
        draft.killRadius = 95
        draft.chaseRadius = 650
        draft.catchupRadius = 250
        draft.baseSlowdown = 0.0
        draft.chaseExtraSpeed = 0.75
        draft.rageTimeFrames = 150
        draft.rageExtraSpeed = 0.95
        draft.waterSlowdown = 0.0
    elseif presetKey == "mysterious" then
        -- Таинственный режим: все параметры Невозможного + вечный Тёмный режим и туман с первой секунды
        draft.cloneEnabled = true
        draft.canKickClone = false
        draft.groundPoundBuff = false
        draft.blackModeEnabled = true
        draft.perpetualBlackMode = true
        draft.blackModeMinKicks = 2
        draft.blackModeMaxKicks = 4
        draft.blackCloneSpeed = 60.0
        draft.eyeWarningFrames = 18
        draft.rageKickSpeedBonus = 0.25
        draft.kickStunFrames = 20
        draft.kickRagePenaltyFrames = 360
        draft.rageAllowed = true
        draft.perpetualRage = true
        draft.ragePauses = false
        draft.nerfTrees = false
        draft.nerfCannons = false
        draft.nerfDoorsDialogs = false
        draft.nerfWater = false
        draft.nerfEyePush = false
        draft.delayFrames = 20
        draft.killRadius = 95
        draft.chaseRadius = 650
        draft.catchupRadius = 250
        draft.baseSlowdown = 0.0
        draft.chaseExtraSpeed = 0.75
        draft.rageTimeFrames = 150
        draft.rageExtraSpeed = 0.95
        draft.waterSlowdown = 0.0
    end

    sync_menu_ui()
    if djui_popup_create ~= nil then
        djui_popup_create("Preset selected: " .. label .. " - Press [APPLY SETTINGS]", 2)
    end
end

-- 1. Кнопки пресетов
if hook_mod_menu_button ~= nil then
    reg_menu_idx("presetEasy")
    hook_mod_menu_button("Preset: Easy (No Rage + Nerfs)", function()
        load_preset_into_draft("easy", "Easy")
    end)

    reg_menu_idx("presetNormal")
    hook_mod_menu_button("Preset: Normal (Default)", function()
        load_preset_into_draft("normal", "Normal")
    end)

    reg_menu_idx("presetHard")
    hook_mod_menu_button("Preset: Hard (Fast Rage)", function()
        load_preset_into_draft("hard", "Hard")
    end)

    reg_menu_idx("presetImpossible")
    hook_mod_menu_button("Preset: Impossible (Always Rage, No Nerfs)", function()
        load_preset_into_draft("impossible", "Impossible")
    end)

    reg_menu_idx("presetMysterious")
    hook_mod_menu_button("Preset: Mysterious (Impossible + Perpetual Black)", function()
        load_preset_into_draft("mysterious", "Mysterious")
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
    reg_menu_idx("nerfTrees")
    hook_mod_menu_checkbox("Nerf: Wait at Trees & Poles", draft.nerfTrees, function(_, val)
        draft.nerfTrees = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("nerfCannons")
    hook_mod_menu_checkbox("Nerf: Wait at Cannons", draft.nerfCannons, function(_, val)
        draft.nerfCannons = val
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("nerfDoorsDialogs")
    hook_mod_menu_checkbox("Nerf: Pause at Doors & Dialogs", draft.nerfDoorsDialogs, function(_, val)
        draft.nerfDoorsDialogs = val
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
    hook_mod_menu_checkbox("Chase Music", draft.musicEnabled, function(_, val)
        draft.musicEnabled = val
    end)
    reg_menu_idx("playlistText")
    hook_mod_menu_inputbox("Playlist (comma separated)", draft.playlistText or "1.mp3", 256, function(_, val)
        draft.playlistText = val or ""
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
    hook_mod_menu_slider("Black Clone Run Speed", math.floor(draft.blackCloneSpeed), 20, 75, function(_, val)
        draft.blackCloneSpeed = val * 1.0
        selectedPresetName = "Custom"
    end)
    reg_menu_idx("eyeWarningFrames")
    hook_mod_menu_slider("Eye Warning Time (Frames, 30=1s)", draft.eyeWarningFrames, 15, 90, function(_, val)
        draft.eyeWarningFrames = val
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
    reg_menu_idx("skipTrack")
    hook_mod_menu_button("Skip Music Track", function()
        if #PLAYLIST_FILES > 1 then
            isChaseMusicPlaying = false
            advance_playlist_track()
        else
            restart_current_stream()
        end
    end)
    reg_menu_idx("resetSettings")
    hook_mod_menu_button("Reset All Settings to Default", function()
        if reset_settings_to_default ~= nil then
            reset_settings_to_default()
        end
    end)
end
