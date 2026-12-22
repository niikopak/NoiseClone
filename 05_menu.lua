-- 05_menu.lua: Единое меню настроек (/noise-clone) с крупным текстом, нижней кнопкой Apply и превью скина в Skins & FX
local nextMenuIndex = 0
local menuIdx = {}

local function reg_menu_idx(key)
    local idx = nextMenuIndex
    nextMenuIndex = nextMenuIndex + 1
    menuIdx[key] = idx
    return idx
end

-- Настройки, которые НЕ сбрасываются при переключении пресетов сложности
local PRESET_PRESERVED_KEYS = {
    cloneEnabled = true,
    cloneSkin = true,
    grabSilhouetteEnabled = true,
    stopSilhouetteDurationSec = true,
    cloneHeightOffset = true,
    cctvBoxEnabled = true,
    musicEnabled = true,
    musicVolume = true,
    playlistText = true,
    shakeEnabled = true,
    shakeRadius = true,
    staticNoiseEnabled = true,
    staticNoiseRadius = true,
    duoProblemsEnabled = true,
    duoProblemsRage = true,
    rainbowModeEnabled = true,
    rainbowSpeed = true,
    rainbowLungeSpeed = true,
    rainbowLungeCooldown = true,
    rainbowBeamCooldown = true,
    rainbowBeamCount = true,
    randomModeEnabled = true,
    randomModeIntervalSec = true,
    modeCycleEnabled = true,
    modeCycleIntervalSec = true,
    timerDisplayUnit = true,
    showStageTimer = true,
    overdriveTimerEnabled = true,
    overdriveTimerSec = true,
    timerSkin = true,
    timerScale = true,
    chaosPosX = true,
    chaosPosY = true,
    stagePosX = true,
    stagePosY = true,
    overdrivePosX = true,
    overdrivePosY = true,
    tripleClockPosX = true,
    tripleClockPosY = true,
    overdriveWarpBonusSec = true,
    overdriveCoinBonusSec = true,
    overdriveStarBonusSec = true
}

function sync_menu_ui()
    -- Все элементы находятся в HUD-меню /noise-clone и читают значения напрямую из draft
end

PRESET_INFO = {
    ["Easy"] = {
        title = "EASY MODE",
        desc = "Slow chase with strong slowdowns on ledges, trees, and water.",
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

-- ============================================================================
-- ПРОВЕРКА НЕСОХРАНЁННЫХ ИЗМЕНЕНИЙ (СРАВНЕНИЕ draft И cfg)
-- ============================================================================

local function is_key_dirty(key)
    if key == nil or cfg == nil or draft == nil then
        return false
    end
    local dVal = draft[key]
    local cVal = cfg[key]
    if type(dVal) == "number" and type(cVal) == "number" then
        return math.abs(dVal - cVal) > 0.0001
    end
    return dVal ~= cVal
end

local function has_any_dirty_settings()
    if cfg == nil or draft == nil then
        return false
    end
    for k, dVal in pairs(draft) do
        local cVal = cfg[k]
        if type(dVal) == "number" and type(cVal) == "number" then
            if math.abs(dVal - cVal) > 0.0001 then
                return true
            end
        elseif dVal ~= cVal then
            return true
        end
    end
    return false
end

local function revert_draft_to_cfg()
    if cfg == nil or draft == nil then
        return
    end
    for k, v in pairs(cfg) do
        draft[k] = v
    end
end

local unsavedExitWarnActive = false

function load_preset_into_draft(presetKey)
    for k, v in pairs(DEFAULT_CFG) do
        if not PRESET_PRESERVED_KEYS[k] then
            draft[k] = v
        end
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
        draft.blackBribeCoins = 25
    elseif presetKey == "normal" then
        selectedPresetName = "Normal"
        draft.blackLungeEnabled = true
        draft.blackLungeSpeed = 34.0
        draft.blackLungeCooldown = 150
        draft.blackLungeStunFrames = 65
        draft.blackBribeCoins = 50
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
        draft.blackBribeCoins = 75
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
        draft.blackBribeCoins = 100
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
        draft.blackLungeCooldown = 35
        draft.blackLungeStunFrames = 15
        draft.canKickClone = false
        draft.nerfCannons = true
        draft.nerfWater = false
        draft.nerfEyePush = false
        draft.waterSlowdown = 0.0
        draft.nerfSlowdownFactor = 0.0
        draft.blackBribeCoins = 0
    end

    unsavedExitWarnActive = false
end

-- ============================================================================
-- СОСТОЯНИЕ МЕНЮ, КАСТОМНЫЙ ЗВУК И КНОПКА ОТКРЫТИЯ В MOD MENU
-- ============================================================================

isNcMenuOpen = false
isNcMenuRendering = false
local isSecretTabUnlocked = false
local secretUnlockTaps = 0
local ncMenuAnim = 0.0
local ncTabIdx = 1
local ncItemIdx = 1
local ncApplyFocused = false
local ncNavCooldown = 0
local ncTabCooldown = 0
local ncHoldTicks = 0
local ncWasOpen = false

local ncSelectSample = nil
local ncSelectSampleChecked = false

local function play_nc_select_sound()
    if not ncSelectSampleChecked then
        ncSelectSampleChecked = true
        if audio_sample_load ~= nil then
            local ok, smp = pcall(audio_sample_load, "button-select.ogg")
            if ok and smp ~= nil then
                ncSelectSample = smp
            end
        end
    end

    if ncSelectSample ~= nil and audio_sample_play ~= nil then
        local m = gMarioStates[0]
        local pos = (m ~= nil and m.pos) or {
            x = 0,
            y = 0,
            z = 0
        }
        audio_sample_play(ncSelectSample, pos, 0.85)
    elseif SOUND_MENU_CHANGE_SELECT ~= nil then
        play_sound(SOUND_MENU_CHANGE_SELECT, gGlobalSoundSource or {
            x = 0,
            y = 0,
            z = 0
        })
    end
end

local function trigger_nc_apply_save()
    if apply_draft_settings ~= nil then
        apply_draft_settings()
    end
    unsavedExitWarnActive = false
    play_nc_select_sound()
end

local function open_nc_menu()
    if not isNcMenuOpen then
        isNcMenuOpen = true
        ncTabCooldown = 8
        ncApplyFocused = false
        unsavedExitWarnActive = false
        if camera_freeze ~= nil then
            camera_freeze()
        end
        if SOUND_MENU_PAUSE ~= nil then
            play_sound(SOUND_MENU_PAUSE, gGlobalSoundSource or {
                x = 0,
                y = 0,
                z = 0
            })
        end
    end
end

local function close_nc_menu()
    if not isNcMenuOpen then
        return
    end

    if has_any_dirty_settings() and not unsavedExitWarnActive then
        unsavedExitWarnActive = true
        ncApplyFocused = true
        if SOUND_MENU_CAMERA_BUZZ ~= nil then
            play_sound(SOUND_MENU_CAMERA_BUZZ, gGlobalSoundSource or {
                x = 0,
                y = 0,
                z = 0
            })
        end
        return
    end

    if has_any_dirty_settings() then
        revert_draft_to_cfg()
    end

    unsavedExitWarnActive = false
    ncApplyFocused = false
    isNcMenuOpen = false
    if SOUND_MENU_EXIT ~= nil then
        play_sound(SOUND_MENU_EXIT, gGlobalSoundSource or {
            x = 0,
            y = 0,
            z = 0
        })
    end
end

if hook_mod_menu_button ~= nil then
    reg_menu_idx("openNcHudMenu")
    hook_mod_menu_button("Open Noise Clone Menu (/noise-clone)", function()
        open_nc_menu()
        if djui_popup_create ~= nil then
            djui_popup_create("Close pause menu to open Noise Clone Settings", 2)
        end
    end)
end
-- ============================================================================
-- СПРАЙТШИТ СКИНОВ (textures/clone_skins.png: 4 КАДРА В РЯД) И ВКЛАДКИ МЕНЮ
-- ============================================================================
local CLONE_SKIN_NAMES = {
    [0] = "NOISE",
    [1] = "Doppelganger",
    [2] = "Shadow Ray",
    [3] = "Grace Eye"
}
local TIMER_SKIN_NAMES = {
    [0] = "Neon Bar",
    [1] = "Analog Clock",
    [2] = "VHS Counter",
    [3] = "Triple Clock"
}
local TIMER_UNIT_NAMES = {
    [0] = "ML (1:11:111)",
    [1] = "SK (1:11)",
    [2] = "MN (1)"
}
local skinAtlasTex = nil
local skinAtlasChecked = false
local function get_skin_atlas_texture()
    if not skinAtlasChecked then
        skinAtlasChecked = true
        if get_texture_info ~= nil then
            local ok, tex = pcall(get_texture_info, "clone_skins")
            if ok and tex ~= nil then
                skinAtlasTex = tex
            end
        end
    end
    return skinAtlasTex
end
local NC_TABS = {{
    name = "General",
    items = {{
        type = "toggle",
        key = "cloneEnabled",
        label = "Enable Noise Clone",
        info = "Turns the Noise Clone mod on or off completely."
    }, {
        type = "button",
        label = "Preset: Easy",
        presetKey = "Easy",
        info = "Slow clone with strong slowdowns on ledges, trees, and water.",
        action = function()
            load_preset_into_draft("easy")
        end
    }, {
        type = "button",
        label = "Preset: Normal",
        presetKey = "Normal",
        info = "Balanced default settings. Rage triggers over time.",
        action = function()
            load_preset_into_draft("normal")
        end
    }, {
        type = "button",
        label = "Preset: Hard",
        presetKey = "Hard",
        info = "Fast Rage buildup, shorter stuns, and faster Black Mode lunges.",
        action = function()
            load_preset_into_draft("hard")
        end
    }, {
        type = "button",
        label = "Preset: Very Hard",
        presetKey = "Very Hard",
        info = "Perpetual Rage Mode + aggressive lunges with short recovery.",
        action = function()
            load_preset_into_draft("very_hard")
        end
    }, {
        type = "button",
        label = "Preset: Impossible",
        presetKey = "Impossible",
        info = "Perpetual Rage + Random Black Mode + relentless lunges.",
        action = function()
            load_preset_into_draft("impossible")
        end
    }, {
        type = "button",
        label = "Reset Clone",
        info = "Respawn the clone back behind you right now.",
        action = function()
            reset_clone()
        end
    }, {
        type = "button",
        label = "Reset Defaults",
        info = "Restore all settings back to default values.",
        action = function()
            if reset_settings_to_default ~= nil then
                reset_settings_to_default()
            end
            unsavedExitWarnActive = false
        end
    }}
}, {
    name = "Skins & FX",
    isSkinTab = true,
    items = {{
        type = "skin_cycle",
        key = "cloneSkin",
        label = "Clone Skin",
        info = "Switches the visual appearance and trail effects of the clone."
    }, {
        type = "slider",
        key = "cloneHeightOffset",
        label = "Model Height Offset",
        min = 0,
        max = 100,
        step = 1,
        info = "Adjusts vertical root offset for custom models (50 = Default, 0 = Feet)."
    }, {
        type = "toggle",
        key = "grabSilhouetteEnabled",
        label = "Grab & STOP Silhouette",
        info = "Clone grabs you on hit and leaves a blue STOP silhouette for all players."
    }, {
        type = "slider",
        key = "stopSilhouetteDurationSec",
        label = "STOP Duration (Min)",
        min = 60,
        max = 1800,
        step = 60,
        div = 60,
        info = "How many minutes the blue STOP silhouette remains on the map."
    }, {
        type = "toggle",
        key = "cctvBoxEnabled",
        label = "CCTV Red Box",
        info = "Draws a surveillance red target box with NOISE-OBJ-Player around the clone."
    }, {
        type = "toggle",
        key = "musicEnabled",
        label = "Stage Chase Music",
        info = "Plays dynamic music tracks (chase_normal/rage/black/rainbow.ogg)."
    }, {
        type = "toggle",
        key = "singleTrackMusic",
        label = "Single Track (chase_only)",
        info = "Plays only chase_only.ogg across all chase stages instead of switching tracks."
    }, {
        type = "slider",
        key = "musicVolume",
        label = "Music Volume",
        min = 0,
        max = 1.0,
        step = 0.01,
        isPct = true,
        info = "Volume level for stage chase music and menu theme."
    }, {
        type = "toggle",
        key = "shakeEnabled",
        label = "Camera Shake",
        info = "Shakes the camera when the clone gets close to you."
    }, {
        type = "slider",
        key = "shakeRadius",
        label = "Camera Shake Radius",
        min = 100,
        max = 2000,
        step = 25,
        info = "Distance at which camera shake starts."
    }, {
        type = "toggle",
        key = "staticNoiseEnabled",
        label = "Screen Static Noise",
        info = "Adds VHS static grain along the screen edges when the clone approaches."
    }, {
        type = "slider",
        key = "staticNoiseRadius",
        label = "Static Noise Radius",
        min = 100,
        max = 2500,
        step = 25,
        info = "Distance at which VHS screen static starts appearing."
    }, {
        type = "button",
        label = "Restart Stage Music",
        info = "Restarts the currently playing chase music track from the beginning.",
        action = function()
            restart_current_stream()
        end
    }}
}, {
    name = "Chase",
    items = {{
        type = "slider",
        key = "delayFrames",
        label = "Spawn Delay",
        min = 0,
        max = 180,
        step = 1,
        info = "Frames the clone waits before chasing your recorded path (30 = 1s)."
    }, {
        type = "slider",
        key = "killRadius",
        label = "Hitbox Radius",
        min = 30,
        max = 150,
        step = 1,
        info = "Contact distance required for the clone to grab and shock you."
    }, {
        type = "slider",
        key = "baseSlowdown",
        label = "Base Slowdown",
        min = 0,
        max = 0.60,
        step = 0.01,
        isPct = true,
        info = "Slows down the clone during normal walking."
    }, {
        type = "slider",
        key = "chaseExtraSpeed",
        label = "Blue Sprint",
        min = 0,
        max = 1.00,
        step = 0.01,
        isPct = true,
        info = "Extra speed boost when the clone turns blue to catch up."
    }, {
        type = "toggle",
        key = "canKickClone",
        label = "Allow Kicks",
        info = "Allows punching, kicking, or ground pounding the clone to stun it."
    }, {
        type = "toggle",
        key = "groundPoundBuff",
        label = "Ground Pound Buff",
        info = "Stronger knockback on ground pound, but miss chance increases."
    }, {
        type = "slider",
        key = "kickStunFrames",
        label = "Kick Stun",
        min = 15,
        max = 180,
        step = 1,
        info = "How many frames the clone remains stunned after a kick."
    }, {
        type = "slider",
        key = "kickRagePenaltyFrames",
        label = "Kick Rage Cut",
        min = 0,
        max = 900,
        step = 30,
        div = 30,
        info = "Seconds cut from the Rage Mode timer per successful kick."
    }}
}, {
    name = "Rage",
    items = {{
        type = "toggle",
        key = "rageAllowed",
        label = "Rage Mode",
        info = "Enables red Rage Mode after prolonged chasing."
    }, {
        type = "toggle",
        key = "perpetualRage",
        label = "Always Rage",
        info = "Starts the clone in red Rage Mode immediately."
    }, {
        type = "toggle",
        key = "ragePauses",
        label = "Rage Pauses",
        info = "Clone briefly pauses mid-chase during Rage Mode."
    }, {
        type = "slider",
        key = "rageTimeFrames",
        label = "Rage Timer",
        min = 150,
        max = 5400,
        step = 30,
        div = 30,
        info = "Seconds of active chase needed to enter Rage Mode."
    }, {
        type = "slider",
        key = "rageExtraSpeed",
        label = "Rage Speed",
        min = 0,
        max = 1.20,
        step = 0.01,
        isPct = true,
        info = "Extra movement speed while in Rage Mode."
    }, {
        type = "slider",
        key = "rageKickSpeedBonus",
        label = "Kick Speedup",
        min = 0,
        max = 0.40,
        step = 0.01,
        isPct = true,
        info = "Speed bonus gained each time you kick the clone in Rage."
    }}
}, {
    name = "Black",
    items = {{
        type = "toggle",
        key = "blackModeEnabled",
        label = "Black Mode",
        info = "Triggers after kicking the clone enough times in Rage Mode."
    }, {
        type = "toggle",
        key = "perpetualBlackMode",
        label = "Always Black",
        info = "Keeps Black Mode active permanently even after collecting Stars."
    }, {
        type = "toggle",
        key = "blackLungeEnabled",
        label = "Lunge Attacks",
        info = "Black clone dashes through the air when the Eye is closed."
    }, {
        type = "slider",
        key = "blackModeMinKicks",
        label = "Min Kicks",
        min = 1,
        max = 20,
        step = 1,
        info = "Minimum Rage kicks needed to trigger Black Mode."
    }, {
        type = "slider",
        key = "blackModeMaxKicks",
        label = "Max Kicks",
        min = 1,
        max = 20,
        step = 1,
        info = "Maximum Rage kicks before Black Mode is guaranteed."
    }, {
        type = "slider",
        key = "blackCloneSpeed",
        label = "Walk Speed",
        min = 20,
        max = 150,
        step = 1,
        info = "Creeping speed while the Eye is closed."
    }, {
        type = "slider",
        key = "blackLungeSpeed",
        label = "Lunge Speed",
        min = 15,
        max = 150,
        step = 1,
        info = "Dash speed during Black Mode lunge attacks."
    }, {
        type = "slider",
        key = "blackLungeCooldown",
        label = "Lunge Cooldown",
        min = 20,
        max = 300,
        step = 1,
        info = "Frames between lunge attempts."
    }, {
        type = "slider",
        key = "blackLungeStunFrames",
        label = "Lunge Recovery",
        min = 10,
        max = 150,
        step = 1,
        info = "Stun duration if you kick the clone mid-lunge."
    }, {
        type = "slider",
        key = "eyeWarningFrames",
        label = "Eye Warning",
        min = 15,
        max = 90,
        step = 1,
        info = "Frames the Eye blinks before opening."
    }, {
        type = "slider",
        key = "eyeOpenFrames",
        label = "Eye Duration",
        min = 30,
        max = 300,
        step = 30,
        div = 30,
        info = "Seconds the Eye stays open watching for movement."
    }, {
        type = "slider",
        key = "hallucinationEscalationSeconds",
        label = "Hallucinations",
        min = 5,
        max = 90,
        step = 1,
        info = "Seconds between escalating waves of fake eyes and signs."
    }, {
        type = "slider",
        key = "blackBribeCoins",
        label = "Coin Bribe Cost",
        min = 0,
        max = 150,
        step = 1,
        info = "Coins automatically spent to banish Black Mode (0 = Disabled)."
    }}
}, {
    name = "Nerfs",
    items = {{
        type = "toggle",
        key = "nerfCannons",
        label = "Safe Cannons",
        info = "Clone cannot damage you inside or right after firing from cannons."
    }, {
        type = "toggle",
        key = "nerfWater",
        label = "Water Nerf",
        info = "Slows down the clone while swimming."
    }, {
        type = "slider",
        key = "waterSlowdown",
        label = "Water Slowdown",
        min = 0,
        max = 0.75,
        step = 0.01,
        isPct = true,
        info = "Speed reduction applied to the clone underwater."
    }, {
        type = "toggle",
        key = "nerfEyePush",
        label = "Ignore Push",
        info = "External pushes and wind won't trigger the Black Mode Eye."
    }, {
        type = "slider",
        key = "nerfSlowdownFactor",
        label = "Ledge/Door Nerf",
        min = 0,
        max = 0.95,
        step = 0.01,
        isPct = true,
        info = "Slows the clone while grabbing ledges, climbing poles, or using doors."
    }}
}, {
    name = "???",
    isSecret = true,
    items = {{
        type = "toggle",
        key = "rainbowModeEnabled",
        label = "Rainbow Mode",
        info = "Star Power clone with aerial lunges and upward rainbow beams."
    }, {
        type = "slider",
        key = "rainbowSpeed",
        label = "Walk Speed",
        min = 20,
        max = 150,
        step = 1,
        info = "Movement speed in Rainbow Mode."
    }, {
        type = "slider",
        key = "rainbowLungeSpeed",
        label = "Lunge Speed",
        min = 15,
        max = 150,
        step = 1,
        info = "Dash speed during Rainbow Mode lunges."
    }, {
        type = "slider",
        key = "rainbowLungeCooldown",
        label = "Lunge Cooldown",
        min = 20,
        max = 300,
        step = 1,
        info = "Frames between Rainbow Mode lunges."
    }, {
        type = "slider",
        key = "rainbowBeamCooldown",
        label = "Beam Interval",
        min = 60,
        max = 450,
        step = 30,
        div = 30,
        info = "Seconds between upward rainbow beam spawns."
    }, {
        type = "slider",
        key = "rainbowBeamCount",
        label = "Beams Count",
        min = 1,
        max = 8,
        step = 1,
        info = "Number of rainbow beams spawned at once."
    }, {
        type = "toggle",
        key = "duoProblemsEnabled",
        label = "Duo Problems",
        info = "Spawns a second glitchy clone alongside the Black clone."
    }, {
        type = "toggle",
        key = "duoProblemsRage",
        label = "Duo in Rage",
        info = "Forces the second clone to always run at Rage speed."
    }, {
        type = "toggle",
        key = "showStageTimer",
        label = "Stage Progress HUD",
        info = "Displays live countdown until Rage Mode and kick progress toward Black Mode."
    }, {
        type = "toggle",
        key = "overdriveTimerEnabled",
        label = "Overdrive Timer",
        info = "Resets on warps. When it hits 0, clone gains +1000% speed until next warp."
    }, {
        type = "slider",
        key = "overdriveTimerSec",
        label = "Overdrive Duration",
        min = 15,
        max = 300,
        step = 1,
        info = "Seconds before Overdrive activates (+1000% clone speed)."
    }, {
        type = "toggle",
        key = "randomModeEnabled",
        label = "Random Mode",
        info = "Randomizes all gameplay settings on a countdown timer."
    }, {
        type = "slider",
        key = "randomModeIntervalSec",
        label = "Random Timer",
        min = 5,
        max = 120,
        step = 1,
        info = "Seconds between each random setting mutation."
    }, {
        type = "unit_cycle",
        key = "timerDisplayUnit",
        label = "Timer Format",
        info = "Switches how all HUD timers are displayed: ML (1:11:111), SK (1:11), MN (1)."
    }, {
        type = "timer_skin_cycle",
        key = "timerSkin",
        label = "Timer Skin",
        info = "Changes visual style of HUD timers: Neon Bar, Analog Clock with hands, or VHS Counter."
    }, {
        type = "slider",
        key = "timerScale",
        label = "Timer Size",
        min = 0.60,
        max = 2.20,
        step = 0.05,
        isPct = true,
        info = "Adjusts overall size of HUD timers and clocks (145% default)."
    }, {
        type = "slider",
        key = "chaosPosX",
        label = "Chaos Timer X",
        min = 0.01,
        max = 0.99,
        step = 0.01,
        isPct = true,
        info = "Horizontal position of Chaos Timer (and Triple Clock)."
    }, {
        type = "slider",
        key = "chaosPosY",
        label = "Chaos Timer Y",
        min = 0.02,
        max = 0.95,
        step = 0.01,
        isPct = true,
        info = "Vertical position of Chaos Timer (and Triple Clock)."
    }, {
        type = "slider",
        key = "stagePosX",
        label = "Stage Timer X",
        min = 0.01,
        max = 0.99,
        step = 0.01,
        isPct = true,
        info = "Horizontal position of Stage / Rage / Black indicator."
    }, {
        type = "slider",
        key = "stagePosY",
        label = "Stage Timer Y",
        min = 0.02,
        max = 0.95,
        step = 0.01,
        isPct = true,
        info = "Vertical position of Stage / Rage / Black indicator."
    }, {
        type = "slider",
        key = "overdrivePosX",
        label = "Overdrive Timer X",
        min = 0.01,
        max = 0.99,
        step = 0.01,
        isPct = true,
        info = "Horizontal position of Overdrive (+1000%) timer."
    }, {
        type = "slider",
        key = "overdrivePosY",
        label = "Overdrive Timer Y",
        min = 0.02,
        max = 0.95,
        step = 0.01,
        isPct = true,
        info = "Vertical position of Overdrive (+1000%) timer."
    }, {
        type = "slider",
        key = "tripleClockPosX",
        label = "Triple Clock X",
        min = 0.01,
        max = 0.99,
        step = 0.01,
        isPct = true,
        info = "Horizontal position of the combined Triple Clock dial."
    }, {
        type = "slider",
        key = "tripleClockPosY",
        label = "Triple Clock Y",
        min = 0.02,
        max = 0.92,
        step = 0.01,
        isPct = true,
        info = "Vertical position of the combined Triple Clock dial."
    }, {
        type = "slider",
        key = "overdriveWarpBonusSec",
        label = "Warp Time Bonus",
        min = 0,
        max = 180,
        step = 1,
        info = "Seconds added to Overdrive timer on normal warps/transitions (+40s default)."
    }, {
        type = "slider",
        key = "overdriveCoinBonusSec",
        label = "Coin Time Bonus",
        min = 0,
        max = 30,
        step = 1,
        info = "Seconds added to Overdrive timer per coin collected (+1s default)."
    }, {
        type = "slider",
        key = "overdriveStarBonusSec",
        label = "Star Time Bonus",
        min = 0,
        max = 600,
        step = 10,
        info = "Seconds added to Overdrive timer when collecting a Star (+180s / 3m default)."
    }}
}}
local function format_raw_value(item, val)
    if item.type == "skin_cycle" then
        return CLONE_SKIN_NAMES[val or 0] or "NOISE"
    elseif item.type == "unit_cycle" then
        return TIMER_UNIT_NAMES[val or 1] or "SK (1:11)"
    elseif item.type == "timer_skin_cycle" then
        return TIMER_SKIN_NAMES[val or 0] or "Neon Bar"
    elseif item.type == "toggle" then
        return val and "ON" or "OFF"
    elseif item.type == "slider" then
        local v = val or item.min
        if item.isPct then
            return string.format("%d%%", math.floor(v * 100 + 0.5))
        elseif item.div then
            return string.format("%ds", math.floor(v / item.div + 0.5))
        else
            return string.format("%d", math.floor(v + 0.5))
        end
    end
    return ""
end
local function format_nc_item_value(item)
    return format_raw_value(item, draft[item.key])
end
local function adjust_nc_item(item, dir)
    if item.type == "button" then
        if item.action ~= nil then
            item.action()
            play_nc_select_sound()
        end
    elseif item.type == "skin_cycle" then
        draft.cloneSkin = ((draft.cloneSkin or 0) + dir) % 4
        graceEyeTrails = {}
        unsavedExitWarnActive = false
        play_nc_select_sound()
    elseif item.type == "unit_cycle" then
        draft.timerDisplayUnit = ((draft.timerDisplayUnit or 0) + dir) % 3
        unsavedExitWarnActive = false
        play_nc_select_sound()
    elseif item.type == "timer_skin_cycle" then
        draft.timerSkin = ((draft.timerSkin or 0) + dir) % 4
        unsavedExitWarnActive = false
        play_nc_select_sound()
    elseif item.type == "toggle" then
        draft[item.key] = not draft[item.key]
        if not PRESET_PRESERVED_KEYS[item.key] then
            selectedPresetName = "Custom"
        end
        unsavedExitWarnActive = false
        play_nc_select_sound()
    elseif item.type == "slider" then
        local mult = (ncHoldTicks > 18) and 4 or 1
        local cur = draft[item.key] or item.min
        local nextVal = math.max(item.min, math.min(item.max, cur + dir * item.step * mult))
        if item.isPct then
            nextVal = math.floor(nextVal * 100 + 0.5) / 100.0
        else
            nextVal = math.floor(nextVal + 0.5)
        end
        draft[item.key] = nextVal
        if item.key == "blackModeMinKicks" and draft.blackModeMaxKicks < nextVal then
            draft.blackModeMaxKicks = nextVal
        elseif item.key == "blackModeMaxKicks" and draft.blackModeMinKicks > nextVal then
            draft.blackModeMinKicks = nextVal
        end
        if not PRESET_PRESERVED_KEYS[item.key] then
            selectedPresetName = "Custom"
        end
        unsavedExitWarnActive = false
        play_nc_select_sound()
    end
end
local function before_nc_mario_update(m)
    if m.playerIndex ~= 0 then
        return
    end
    if not isNcMenuOpen and (ncMenuAnim or 0) <= 0.01 then
        if ncWasOpen then
            if camera_unfreeze ~= nil then
                camera_unfreeze()
            end
            ncWasOpen = false
        end
        return
    end
    if is_game_paused ~= nil and is_game_paused() then
        return
    end
    ncWasOpen = true
    if camera_freeze ~= nil then
        camera_freeze()
    end
    if gLakituState ~= nil then
        local secretPos = {
            x = 14800.0,
            y = 9200.0,
            z = 14800.0
        }
        local secretFocus = {
            x = 15400.0,
            y = 9150.0,
            z = 15400.0
        }
        vec3f_set(gLakituState.pos, secretPos.x, secretPos.y, secretPos.z)
        vec3f_set(gLakituState.curPos, secretPos.x, secretPos.y, secretPos.z)
        vec3f_set(gLakituState.goalPos, secretPos.x, secretPos.y, secretPos.z)
        vec3f_set(gLakituState.focus, secretFocus.x, secretFocus.y, secretFocus.z)
        vec3f_set(gLakituState.curFocus, secretFocus.x, secretFocus.y, secretFocus.z)
        vec3f_set(gLakituState.goalFocus, secretFocus.x, secretFocus.y, secretFocus.z)
    end
    if ncNavCooldown > 0 then
        ncNavCooldown = ncNavCooldown - 1
    end
    if ncTabCooldown > 0 then
        ncTabCooldown = ncTabCooldown - 1
    end
    local c = m.controller
    if c == nil then
        return
    end
    if isNcMenuOpen then
        local tab = NC_TABS[ncTabIdx]
        local itemCount = #tab.items
        if ncTabCooldown == 0 and (c.buttonPressed & L_TRIG) ~= 0 then
            ncTabIdx = (ncTabIdx - 2) % #NC_TABS + 1
            ncItemIdx = 1
            ncApplyFocused = false
            ncTabCooldown = 10
            play_nc_select_sound()
        elseif ncTabCooldown == 0 and (c.buttonPressed & R_TRIG) ~= 0 then
            ncTabIdx = (ncTabIdx % #NC_TABS) + 1
            ncItemIdx = 1
            ncApplyFocused = false
            ncTabCooldown = 10
            play_nc_select_sound()
        end
        local moveY = 0
        if (c.buttonPressed & U_JPAD) ~= 0 or (ncNavCooldown == 0 and (c.stickY > 50 or (c.buttonDown & U_JPAD) ~= 0)) then
            moveY = -1
        elseif (c.buttonPressed & D_JPAD) ~= 0 or
            (ncNavCooldown == 0 and (c.stickY < -50 or (c.buttonDown & D_JPAD) ~= 0)) then
            moveY = 1
        end
        if moveY ~= 0 then
            if ncApplyFocused then
                ncApplyFocused = false
                ncItemIdx = (moveY == -1) and itemCount or 1
            elseif moveY == 1 and ncItemIdx == itemCount then
                -- Переход вниз с последнего пункта фокусирует нижнюю кнопку Apply & Save
                ncApplyFocused = true
            elseif moveY == -1 and ncItemIdx == 1 then
                ncApplyFocused = true
            else
                ncItemIdx = ((ncItemIdx - 1 + moveY) % itemCount) + 1
            end
            ncNavCooldown = 6
            play_nc_select_sound()
        end
        local moveX = 0
        local holdingX = (c.stickX < -50 or c.stickX > 50 or (c.buttonDown & (L_JPAD | R_JPAD)) ~= 0)
        if holdingX then
            ncHoldTicks = ncHoldTicks + 1
        else
            ncHoldTicks = 0
        end
        if not ncApplyFocused then
            if (c.buttonPressed & L_JPAD) ~= 0 or
                (ncNavCooldown == 0 and (c.stickX < -50 or (c.buttonDown & L_JPAD) ~= 0)) then
                moveX = -1
            elseif (c.buttonPressed & R_JPAD) ~= 0 or
                (ncNavCooldown == 0 and (c.stickX > 50 or (c.buttonDown & R_JPAD) ~= 0)) then
                moveX = 1
            end
            if moveX ~= 0 then
                adjust_nc_item(tab.items[ncItemIdx], moveX)
                ncNavCooldown = (ncHoldTicks > 10) and 2 or 7
            end
        end
        -- Кнопка A (Прыжок): нажимает кнопку, а на слайдерах/тумблерах сразу подтверждает и сохраняет настройки!
        if (c.buttonPressed & A_BUTTON) ~= 0 then
            if ncApplyFocused then
                trigger_nc_apply_save()
            else
                local curItem = tab.items[ncItemIdx]
                if curItem ~= nil and curItem.type == "button" then
                    adjust_nc_item(curItem, 1)
                else
                    trigger_nc_apply_save()
                end
            end
        end
        -- Кнопка X или Y: быстрое сохранение (Apply & Save) с любой вкладки
        local quickSaveBtns = (X_BUTTON or 0) | (Y_BUTTON or 0)
        if quickSaveBtns ~= 0 and (c.buttonPressed & quickSaveBtns) ~= 0 then
            trigger_nc_apply_save()
        end
        if (c.buttonPressed & B_BUTTON) ~= 0 then
            close_nc_menu()
        end
        -- Секретный вход во вкладку ??? (нажатие Z в меню или 3 раза R на крайней вкладке)
        if (c.buttonPressed & Z_TRIG) ~= 0 then
            isSecretTabUnlocked = not isSecretTabUnlocked
            if isSecretTabUnlocked then
                for i, t in ipairs(NC_TABS) do
                    if t.isSecret then
                        ncTabIdx = i
                        ncItemIdx = 1
                        break
                    end
                end
                if SOUND_GENERAL2_RIGHT_ANSWER ~= nil then
                    play_sound(SOUND_GENERAL2_RIGHT_ANSWER, gGlobalSoundSource or {
                        x = 0,
                        y = 0,
                        z = 0
                    })
                end
            else
                if NC_TABS[ncTabIdx] and NC_TABS[ncTabIdx].isSecret then
                    ncTabIdx = 1
                    ncItemIdx = 1
                end
                play_nc_select_sound()
            end
        end
    end
    c.buttonDown = 0
    c.buttonPressed = 0
    c.extStickX = 0
    c.extStickY = 0
    c.rawStickX = 0
    c.rawStickY = 0
    c.stickMag = 0
    c.stickX = 0
    c.stickY = 0
    m.forwardVel = 0
end
-- ============================================================================
-- ОБЪЁМНАЯ 3D-КОМНАТА БЕЗ ТЕКСТУР В РАЗРЕШЕНИИ RESOLUTION_N64
-- ============================================================================
local function project_room_3d(wx, wy, wz)
    local z = math.max(10.0, wz)
    local fov = 240.0
    local sx = 160.0 + (wx * fov) / z
    local sy = 120.0 - ((wy - 10.0) * fov) / z
    return sx, sy
end
local function fill_quad_horizontal_n64(x1L, x1R, y1, x2L, x2R, y2, r, g, b, a)
    local minY = math.floor(math.min(y1, y2))
    local maxY = math.ceil(math.max(y1, y2))
    if maxY <= minY then
        return
    end
    djui_hud_set_color(r, g, b, a)
    for y = minY, maxY do
        local t = (y - y1) / (y2 - y1)
        local xl = x1L + (x2L - x1L) * t
        local xr = x1R + (x2R - x1R) * t
        if xr > xl then
            djui_hud_render_rect(xl, y, xr - xl, 1.2)
        end
    end
end
local function fill_quad_vertical_n64(x1, y1T, y1B, x2, y2T, y2B, r, g, b, a)
    local minX = math.floor(math.min(x1, x2))
    local maxX = math.ceil(math.max(x1, x2))
    if maxX <= minX then
        return
    end
    djui_hud_set_color(r, g, b, a)
    for x = minX, maxX do
        local t = (x - x1) / (x2 - x1)
        local yt = y1T + (y2T - y1T) * t
        local yb = y1B + (y2B - y1B) * t
        if yb > yt then
            djui_hud_render_rect(x, yt, 1.2, yb - yt)
        end
    end
end
local function render_secret_room_3d_n64()
    djui_hud_set_resolution(RESOLUTION_N64)
    djui_hud_set_color(10, 11, 15, 255)
    djui_hud_render_rect(0, 0, 320, 240)
    local roomHalfW = 240.0
    local floorY = -125.0
    local ceilY = 145.0
    local zNear = 110.0
    local zFar = 780.0
    local nXL, nYT = project_room_3d(-roomHalfW, ceilY, zNear)
    local nXR, nYB = project_room_3d(roomHalfW, floorY, zNear)
    local fXL, fYT = project_room_3d(-roomHalfW, ceilY, zFar)
    local fXR, fYB = project_room_3d(roomHalfW, floorY, zFar)
    fill_quad_horizontal_n64(nXL, nXR, nYT, fXL, fXR, fYT, 20, 22, 29, 255)
    fill_quad_vertical_n64(nXL, nYT, nYB, fXL, fYT, fYB, 26, 29, 38, 255)
    fill_quad_vertical_n64(fXR, fYT, fYB, nXR, nYT, nYB, 24, 27, 35, 255)
    local cols = 8
    local rows = 8
    for rIdx = rows - 1, 0, -1 do
        local z0 = zNear + (zFar - zNear) * (rIdx / rows)
        local z1 = zNear + (zFar - zNear) * ((rIdx + 1) / rows)
        local depthShade = 1.0 - (rIdx / rows) * 0.45
        for cIdx = 0, cols - 1 do
            local x0 = -roomHalfW + (roomHalfW * 2.0) * (cIdx / cols)
            local x1 = -roomHalfW + (roomHalfW * 2.0) * ((cIdx + 1) / cols)
            local sx0N, syN = project_room_3d(x0, floorY, z0)
            local sx1N, _ = project_room_3d(x1, floorY, z0)
            local sx0F, syF = project_room_3d(x0, floorY, z1)
            local sx1F, _ = project_room_3d(x1, floorY, z1)
            local isLightTile = ((rIdx + cIdx) % 2 == 0)
            local baseC = isLightTile and 46 or 24
            local cr = math.floor(baseC * depthShade)
            local cg = math.floor((baseC + 3) * depthShade)
            local cb = math.floor((baseC + 10) * depthShade)
            fill_quad_horizontal_n64(sx0N, sx1N, syN, sx0F, sx1F, syF, cr, cg, cb, 255)
        end
    end
    djui_hud_set_color(19, 21, 28, 255)
    djui_hud_render_rect(fXL, fYT, fXR - fXL, fYB - fYT)
    local winW = 78.0
    local winBot = -15.0
    local winTop = 85.0
    local wXL, wYT = project_room_3d(-winW, winTop, zFar)
    local wXR, wYB = project_room_3d(winW, winBot, zFar)
    djui_hud_set_color(12, 13, 18, 255)
    djui_hud_render_rect(wXL - 4, wYT - 4, (wXR - wXL) + 8, (wYB - wYT) + 8)
    djui_hud_set_color(150, 165, 195, 180)
    djui_hud_render_rect(wXL, wYT, wXR - wXL, wYB - wYT)
    djui_hud_set_color(22, 24, 32, 255)
    djui_hud_render_rect((wXL + wXR) * 0.5 - 1.5, wYT, 3, wYB - wYT)
    djui_hud_render_rect(wXL, (wYT + wYB) * 0.5 - 1.5, wXR - wXL, 3)
    local beamNearXL, beamNearY = project_room_3d(-winW * 1.45, floorY + 0.5, zNear + 90.0)
    local beamNearXR, _ = project_room_3d(winW * 1.45, floorY + 0.5, zNear + 90.0)
    fill_quad_horizontal_n64(beamNearXL, beamNearXR, beamNearY, wXL, wXR, fYB, 145, 160, 195, 28)
    local pillarZs = {620.0, 440.0, 260.0}
    for idx, pz in ipairs(pillarZs) do
        local pDepth = 36.0
        local pWidth = 28.0
        local shade = 1.0 - (idx == 1 and 0.35 or (idx == 2 and 0.18 or 0.0))
        local bYL_T, bY_T = project_room_3d(-roomHalfW, ceilY, pz)
        local bYR_T, bY_B = project_room_3d(roomHalfW, ceilY - 18.0, pz)
        djui_hud_set_color(math.floor(32 * shade), math.floor(35 * shade), math.floor(45 * shade), 255)
        djui_hud_render_rect(bYL_T, bY_T, bYR_T - bYL_T, math.max(2, bY_B - bY_T))
        local lOutX, lTopF = project_room_3d(-roomHalfW, ceilY, pz)
        local lInX, lBotF = project_room_3d(-roomHalfW + pWidth, floorY, pz)
        local lInXB, lBotB = project_room_3d(-roomHalfW + pWidth, floorY, pz + pDepth)
        local _, lTopB = project_room_3d(-roomHalfW + pWidth, ceilY, pz + pDepth)
        fill_quad_vertical_n64(lInX, lTopF, lBotF, lInXB, lTopB, lBotB, math.floor(42 * shade), math.floor(46 * shade),
            math.floor(58 * shade), 255)
        djui_hud_set_color(math.floor(54 * shade), math.floor(58 * shade), math.floor(72 * shade), 255)
        djui_hud_render_rect(lOutX, lTopF, math.max(2, lInX - lOutX), lBotF - lTopF)
        local rOutX, rTopF = project_room_3d(roomHalfW, ceilY, pz)
        local rInX, rBotF = project_room_3d(roomHalfW - pWidth, floorY, pz)
        local rInXB, rBotB = project_room_3d(roomHalfW - pWidth, floorY, pz + pDepth)
        local _, rTopB = project_room_3d(roomHalfW - pWidth, ceilY, pz + pDepth)
        fill_quad_vertical_n64(rInXB, rTopB, rBotB, rInX, rTopF, rBotF, math.floor(38 * shade), math.floor(42 * shade),
            math.floor(54 * shade), 255)
        djui_hud_set_color(math.floor(50 * shade), math.floor(54 * shade), math.floor(68 * shade), 255)
        djui_hud_render_rect(rInX, rTopF, math.max(2, rOutX - rInX), rBotF - rTopF)
    end
    djui_hud_set_color(0, 0, 0, 26)
    for sy = 0, 240, 3 do
        djui_hud_render_rect(0, sy, 320, 1)
    end
    if math.random(1, 3) == 1 then
        local ny = math.random(0, 238)
        djui_hud_set_color(255, 255, 255, 22)
        djui_hud_render_rect(0, ny, 320, 1)
    end
end
-- ============================================================================
-- ГЛАДКИЕ СКРУГЛЁННЫЕ ПРИМИТИВЫ И РЕНДЕР МЕНЮ (RESOLUTION_DJUI)
-- ============================================================================
local function draw_smooth_round_rect(x, y, w, h, radius, cr, cg, cb, ca)
    djui_hud_set_color(cr, cg, cb, ca)
    local r = math.min(radius, math.min(w * 0.5, h * 0.5))
    if r <= 0.5 then
        djui_hud_render_rect(x, y, w, h)
        return
    end
    djui_hud_render_rect(x, y + r, w, h - r * 2)
    local steps = math.ceil(r)
    for i = 0, steps - 1 do
        local dy = r - (i + 0.5)
        local dx = math.sqrt(math.max(0, r * r - dy * dy))
        local inset = r - dx
        local rowW = w - inset * 2
        if rowW > 0 then
            djui_hud_render_rect(x + inset, y + i, rowW, 1.2)
            djui_hud_render_rect(x + inset, y + h - i - 1, rowW, 1.2)
        end
    end
end
local function draw_smooth_round_border(x, y, w, h, radius, thick, cr, cg, cb, ca)
    djui_hud_set_color(cr, cg, cb, ca)
    local r = math.min(radius, math.min(w * 0.5, h * 0.5))
    local innerR = math.max(0, r - thick)
    djui_hud_render_rect(x, y + r, thick, h - r * 2)
    djui_hud_render_rect(x + w - thick, y + r, thick, h - r * 2)
    local steps = math.ceil(r)
    for i = 0, steps - 1 do
        local dy = r - (i + 0.5)
        local outerDx = math.sqrt(math.max(0, r * r - dy * dy))
        local outerInset = r - outerDx
        local innerInset = 0
        if i >= thick then
            local innerDy = innerR - ((i - thick) + 0.5)
            if innerDy > 0 then
                local innerDx = math.sqrt(math.max(0, innerR * innerR - innerDy * innerDy))
                innerInset = thick + (innerR - innerDx)
            else
                innerInset = thick
            end
        end
        if i < thick then
            local rowW = w - outerInset * 2
            if rowW > 0 then
                djui_hud_render_rect(x + outerInset, y + i, rowW, 1.2)
                djui_hud_render_rect(x + outerInset, y + h - i - 1, rowW, 1.2)
            end
        else
            local segW = math.max(1.2, innerInset - outerInset)
            djui_hud_render_rect(x + outerInset, y + i, segW, 1.2)
            djui_hud_render_rect(x + w - outerInset - segW, y + i, segW, 1.2)
            djui_hud_render_rect(x + outerInset, y + h - i - 1, segW, 1.2)
            djui_hud_render_rect(x + w - outerInset - segW, y + h - i - 1, segW, 1.2)
        end
    end
end
local function draw_wrapped_info(txt, x, y, maxW, scale, r, g, b, a)
    djui_hud_set_color(r, g, b, a)
    local line = ""
    local curY = y
    for word in txt:gmatch("%S+") do
        local test = (line == "") and word or (line .. " " .. word)
        if djui_hud_measure_text(test) * scale > maxW then
            djui_hud_print_text(line, x, curY, scale)
            curY = curY + 30 * scale
            line = word
        else
            line = test
        end
    end
    if line ~= "" then
        djui_hud_print_text(line, x, curY, scale)
        curY = curY + 30 * scale
    end
    return curY
end
local function render_nc_hud_menu()
    local targetAnim = isNcMenuOpen and 1.0 or 0.0
    isNcMenuRendering = (isNcMenuOpen == true) or (ncMenuAnim > 0.001)
    ncMenuAnim = ncMenuAnim + (targetAnim - ncMenuAnim) * 0.24
    if math.abs(targetAnim - ncMenuAnim) < 0.01 then
        ncMenuAnim = targetAnim
    end
    if ncMenuAnim <= 0.001 then
        return
    end
    if is_game_paused ~= nil and is_game_paused() then
        return
    end
    local ease = 1.0 - (1.0 - ncMenuAnim) * (1.0 - ncMenuAnim)
    local alphaMult = ease
    local gTimer = (get_global_timer ~= nil and get_global_timer() or 0)
    local isDirty = has_any_dirty_settings()
    -- 1. Полная чёрная заливка всего широкоформатного экрана
    djui_hud_set_resolution(RESOLUTION_DJUI)
    local fullW = djui_hud_get_screen_width()
    local fullH = djui_hud_get_screen_height()
    djui_hud_set_color(0, 0, 0, math.floor(255 * alphaMult))
    djui_hud_render_rect(-50, -50, fullW + 100, fullH + 100)
    -- 2. Объёмная 3D-комната без текстур в разрешении N64
    if ease > 0.25 then
        render_secret_room_3d_n64()
        local fadeBlack = math.floor(255 * (1.0 - math.min(1.0, (ease - 0.25) / 0.75)))
        if fadeBlack > 0 then
            djui_hud_set_resolution(RESOLUTION_DJUI)
            djui_hud_set_color(0, 0, 0, fadeBlack)
            djui_hud_render_rect(-50, -50, fullW + 100, fullH + 100)
        end
    end
    -- 3. Основное окно + нижняя кнопка Apply & Save + правая карточка описания (и превью скина в Skins & FX)
    djui_hud_set_resolution(RESOLUTION_DJUI)
    local screenW = djui_hud_get_screen_width()
    local screenH = djui_hud_get_screen_height()
    local animScale = 0.92 + 0.08 * ease
    local slideY = (1.0 - ease) * 44.0
    local gapPanels = 18 * animScale
    local applyGap = 12 * animScale
    local applyBtnH = 52 * animScale
    local controlsHintH = 26 * animScale
    local infoW = math.min(screenW * 0.28, 340) * animScale
    local panelW = math.min(screenW - infoW - 60, 820) * animScale
    local panelH = math.min(screenH - applyBtnH - applyGap - controlsHintH - 36, 555) * animScale
    local totalGroupH = panelH + applyGap + applyBtnH + controlsHintH
    local totalW = panelW + gapPanels + infoW
    local panelX = (screenW - totalW) * 0.5
    local panelY = (screenH - totalGroupH) * 0.5 + slideY
    local tab = NC_TABS[ncTabIdx]
    local showSkinPreview = (tab.isSkinTab == true)
    local infoX = panelX + panelW + gapPanels
    local infoY = panelY
    local infoH = showSkinPreview and (totalGroupH * 0.55) or totalGroupH
    local aPanel = math.floor(236 * alphaMult)
    local aBorder = math.floor(245 * alphaMult)
    local aText = math.floor(255 * alphaMult)
    -- Основное окно настроек
    local isSecretActive = (tab.isSecret == true)
    local panelR, panelG, panelB = 24, 26, 33
    local borderR, borderG, borderB = 250, 250, 255

    if isSecretActive then
        -- Медленный плавный радужный перелив фона и рамки на секретной вкладке
        local rt = gTimer * 0.025
        local rbR = math.floor(127.5 + 127.5 * math.sin(rt))
        local rbG = math.floor(127.5 + 127.5 * math.sin(rt + 2.094))
        local rbB = math.floor(127.5 + 127.5 * math.sin(rt + 4.188))

        panelR = math.floor(20 + rbR * 0.22)
        panelG = math.floor(20 + rbG * 0.22)
        panelB = math.floor(26 + rbB * 0.22)

        borderR = math.floor(140 + rbR * 0.45)
        borderG = math.floor(140 + rbG * 0.45)
        borderB = math.floor(140 + rbB * 0.45)
    end

    draw_smooth_round_rect(panelX, panelY, panelW, panelH, 24, panelR, panelG, panelB, aPanel)
    draw_smooth_round_border(panelX, panelY, panelW, panelH, 24, 3.0, borderR, borderG, borderB, aBorder)
    local userFont = (djui_menu_get_font ~= nil and djui_menu_get_font()) or FONT_NORMAL
    djui_hud_set_font(userFont)
    -- Крупный заголовок Settings
    djui_hud_set_color(252, 252, 255, aText)
    djui_hud_print_text("Settings", panelX + 34, panelY + 18, 1.22 * animScale)
    if isDirty then
        local warnPulse = math.floor((185 + 70 * math.sin(gTimer * 0.2)) * alphaMult)
        local warnTxt = "UNSAVED CHANGES"
        local ww = djui_hud_measure_text(warnTxt) * 0.74 * animScale
        djui_hud_set_color(255, 210, 75, warnPulse)
        djui_hud_print_text(warnTxt, panelX + panelW - ww - 86, panelY + 26, 0.74 * animScale)
    else
        local subInfo =
            string.format("%s  |  %s", selectedPresetName, CLONE_SKIN_NAMES[draft.cloneSkin or 0] or "NOISE")
        local subW = djui_hud_measure_text(subInfo) * 0.76 * animScale
        djui_hud_set_color(195, 200, 214, math.floor(225 * alphaMult))
        djui_hud_print_text(subInfo, panelX + panelW - subW - 86, panelY + 26, 0.76 * animScale)
    end
    djui_hud_set_color(252, 252, 255, aText)
    djui_hud_print_text("X", panelX + panelW - 48, panelY + 18, 1.15 * animScale)
    -- Список пунктов (крупный шрифт 0.94)
    local listTop = panelY + 78 * animScale
    local rowStep = 56 * animScale
    local maxVisible = 6
    local scrollOffset = (ncItemIdx > maxVisible) and (ncItemIdx - maxVisible) or 0
    for idx = 1 + scrollOffset, math.min(#tab.items, scrollOffset + maxVisible) do
        local item = tab.items[idx]
        local rowIdx = idx - scrollOffset
        local ry = listTop + (rowIdx - 1) * rowStep
        local isSelected = (not ncApplyFocused) and (idx == ncItemIdx)
        local itemChanged = (item.key ~= nil and is_key_dirty(item.key))
        if isSelected then
            if itemChanged then
                draw_smooth_round_rect(panelX + 22, ry - 4, panelW - 48, 48 * animScale, 14, 255, 205, 65,
                    math.floor(48 * alphaMult))
                draw_smooth_round_rect(panelX + 26, ry + 6, 4, 28 * animScale, 2, 255, 215, 85, aText)
            else
                draw_smooth_round_rect(panelX + 22, ry - 4, panelW - 48, 48 * animScale, 14, 255, 255, 255,
                    math.floor(32 * alphaMult))
                draw_smooth_round_rect(panelX + 26, ry + 6, 4, 28 * animScale, 2, 255, 255, 255, aText)
            end
        elseif itemChanged then
            draw_smooth_round_rect(panelX + 22, ry - 4, panelW - 48, 48 * animScale, 14, 255, 200, 55,
                math.floor(22 * alphaMult))
            draw_smooth_round_rect(panelX + 26, ry + 8, 4, 24 * animScale, 2, 255, 210, 75, math.floor(235 * alphaMult))
        end
        local textScale = 0.94 * animScale
        local displayLabel = itemChanged and (item.label .. " *") or item.label
        if itemChanged then
            djui_hud_set_color(255, 222, 105, aText)
        elseif isSelected then
            djui_hud_set_color(255, 255, 255, aText)
        else
            djui_hud_set_color(225, 228, 238, math.floor(240 * alphaMult))
        end
        djui_hud_print_text(displayLabel, panelX + 40, ry + 5, textScale)
        if item.type == "skin_cycle" or item.type == "unit_cycle" or item.type == "timer_skin_cycle" then
            local skinName = "< " .. format_nc_item_value(item) .. " >"
            local pillW = 245 * animScale
            local pillH = 36 * animScale
            local pillX = panelX + panelW - pillW - 38
            local pillY = ry + 2
            draw_smooth_round_rect(pillX, pillY, pillW, pillH, 18 * animScale, 255, 255, 255, math.floor(55 * alphaMult))
            draw_smooth_round_border(pillX, pillY, pillW, pillH, 18 * animScale, 1.5, itemChanged and 255 or 255,
                itemChanged and 215 or 255, itemChanged and 85 or 255, math.floor(195 * alphaMult))
            djui_hud_set_color(255, 255, 255, aText)
            local sw = djui_hud_measure_text(skinName) * 0.80 * animScale
            djui_hud_print_text(skinName, pillX + (pillW - sw) * 0.5, pillY + 6 * animScale, 0.80 * animScale)
        elseif item.type == "toggle" then
            local on = draft[item.key]
            local swW = 88 * animScale
            local swH = 36 * animScale
            local swX = panelX + panelW - swW - 38
            local swY = ry + 2
            draw_smooth_round_rect(swX, swY, swW, swH, 18 * animScale, 255, 255, 255,
                math.floor((on and 95 or 35) * alphaMult))
            draw_smooth_round_border(swX, swY, swW, swH, 18 * animScale, 1.5, itemChanged and 255 or 255,
                itemChanged and 215 or 255, itemChanged and 85 or 255, math.floor((on and 210 or 90) * alphaMult))
            local knobSize = 28 * animScale
            local knobX = on and (swX + swW - knobSize - 4) or (swX + 4)
            local knobY = swY + 4
            draw_smooth_round_rect(knobX, knobY, knobSize, knobSize, 14 * animScale, itemChanged and 255 or 252,
                itemChanged and 230 or 252, itemChanged and 130 or 255, math.floor((on and 255 or 150) * alphaMult))
        elseif item.type == "slider" then
            local slW = 240 * animScale
            local slH = 34 * animScale
            local slX = panelX + panelW - slW - 38
            local slY = ry + 3
            local ratio = math.max(0, math.min(1, ((draft[item.key] or item.min) - item.min) /
                math.max(0.001, item.max - item.min)))
            local fillW = math.max(18 * animScale, slW * ratio)
            draw_smooth_round_rect(slX, slY, slW, slH, 12 * animScale, 255, 255, 255, math.floor(28 * alphaMult))
            draw_smooth_round_rect(slX, slY, fillW, slH, 12 * animScale, itemChanged and 255 or 255,
                itemChanged and 210 or 255, itemChanged and 75 or 255, math.floor(85 * alphaMult))
            draw_smooth_round_border(slX, slY, slW, slH, 12 * animScale, 1.5, itemChanged and 255 or 255,
                itemChanged and 215 or 255, itemChanged and 85 or 255, math.floor(85 * alphaMult))
            local dots = 8
            for d = 1, dots - 1 do
                local dx = slX + (slW / dots) * d
                draw_smooth_round_rect(dx - 2, slY + slH * 0.5 - 2, 4, 4, 2, 255, 255, 255, math.floor(110 * alphaMult))
            end
            local thumbW = 14 * animScale
            local thumbX = math.max(slX, math.min(slX + slW - thumbW, slX + slW * ratio - thumbW * 0.5))
            draw_smooth_round_rect(thumbX, slY - 3, thumbW, slH + 6, 7 * animScale, itemChanged and 255 or 254,
                itemChanged and 225 or 254, itemChanged and 115 or 255, aText)
            local valStr = format_nc_item_value(item)
            local vw = djui_hud_measure_text(valStr) * 0.84 * animScale
            if itemChanged then
                djui_hud_set_color(255, 222, 105, aText)
            else
                djui_hud_set_color(242, 244, 250, math.floor(245 * alphaMult))
            end
            djui_hud_print_text(valStr, slX - vw - 14, ry + 6, 0.84 * animScale)
        end
    end
    -- Подсказки о скрытых пунктах (включая точный подсчёт изменённых опций сверху и снизу) + скроллбар с метками
    if #tab.items > maxVisible then
        local firstVis = 1 + scrollOffset
        local lastVis = math.min(#tab.items, scrollOffset + maxVisible)
        local hasAbove = (scrollOffset > 0)
        local hasBelow = (lastVis < #tab.items)

        local dirtyAbove = 0
        local dirtyBelow = 0
        for idx = 1, #tab.items do
            local it = tab.items[idx]
            if it.key ~= nil and is_key_dirty(it.key) then
                if idx < firstVis then
                    dirtyAbove = dirtyAbove + 1
                elseif idx > lastVis then
                    dirtyBelow = dirtyBelow + 1
                end
            end
        end

        local pulseAlpha = math.floor((185 + 70 * math.sin(gTimer * 0.16)) * alphaMult)

        -- Верхний индикатор, если выше экрана есть изменённые пункты
        if dirtyAbove > 0 then
            local topHint = string.format("^  Modified above (%d)  ^", dirtyAbove)
            local twTop = djui_hud_measure_text(topHint) * 0.64 * animScale
            djui_hud_set_color(255, 215, 85, pulseAlpha)
            djui_hud_print_text(topHint, panelX + (panelW - twTop) * 0.5, listTop - 22 * animScale, 0.64 * animScale)
        end

        -- Нижний индикатор скрытых пунктов и несохранённых изменений снизу
        local scrollHintY = listTop + maxVisible * rowStep - 2 * animScale
        if dirtyBelow > 0 then
            local belowDirtyTxt = string.format("v  More below (%d)  -  %d modified  v", #tab.items - lastVis,
                dirtyBelow)
            local bw = djui_hud_measure_text(belowDirtyTxt) * 0.66 * animScale
            djui_hud_set_color(255, 215, 85, pulseAlpha)
            djui_hud_print_text(belowDirtyTxt, panelX + (panelW - bw) * 0.5, scrollHintY, 0.66 * animScale)
        elseif hasBelow then
            local belowText = string.format("v  More below (%d)  v", #tab.items - lastVis)
            local bw = djui_hud_measure_text(belowText) * 0.68 * animScale
            djui_hud_set_color(245, 248, 255, pulseAlpha)
            djui_hud_print_text(belowText, panelX + (panelW - bw) * 0.5, scrollHintY, 0.68 * animScale)
        elseif hasAbove then
            local aboveText = "^  Scroll up for more  ^"
            local aw = djui_hud_measure_text(aboveText) * 0.68 * animScale
            djui_hud_set_color(215, 220, 235, math.floor(200 * alphaMult))
            djui_hud_print_text(aboveText, panelX + (panelW - aw) * 0.5, scrollHintY, 0.68 * animScale)
        end

        -- Вертикальный скроллбар справа
        local trackX = panelX + panelW - 14
        local trackY = listTop
        local trackH = maxVisible * rowStep - 8 * animScale
        draw_smooth_round_rect(trackX, trackY, 4, trackH, 2, 255, 255, 255, math.floor(35 * alphaMult))

        local thumbRatio = maxVisible / #tab.items
        local thumbH = math.max(24 * animScale, trackH * thumbRatio)
        local maxScroll = math.max(1, #tab.items - maxVisible)
        local thumbY = trackY + (trackH - thumbH) * (scrollOffset / maxScroll)
        draw_smooth_round_rect(trackX, thumbY, 4, thumbH, 2, 252, 252, 255, math.floor(215 * alphaMult))

        -- Золотые маркеры прямо на треке скроллбара напротив позиций всех изменённых пунктов
        for idx = 1, #tab.items do
            local it = tab.items[idx]
            if it.key ~= nil and is_key_dirty(it.key) then
                local posRatio = (idx - 0.5) / #tab.items
                local markY = trackY + trackH * posRatio - 2
                draw_smooth_round_rect(trackX - 2, markY, 8, 4, 2, 255, 215, 75, aText)
            end
        end
    end
    -- Нижний ряд скруглённых белых кнопок-вкладок (крупный текст 0.72)
    local tabBarY = panelY + panelH - 68 * animScale
    local gap = 8
    local totalGap = gap * (#NC_TABS - 1)
    local btnW = (panelW - 44 - totalGap) / #NC_TABS
    local btnH = 46 * animScale
    for i, t in ipairs(NC_TABS) do
        local bx = panelX + 22 + (i - 1) * (btnW + gap)
        local active = (i == ncTabIdx)
        local tabHasDirty = false
        for _, it in ipairs(t.items) do
            if it.key ~= nil and is_key_dirty(it.key) then
                tabHasDirty = true
                break
            end
        end
        if active then
            draw_smooth_round_rect(bx, tabBarY, btnW, btnH, 23 * animScale, 252, 252, 255, aText)
            djui_hud_set_color(18, 20, 26, aText)
        else
            draw_smooth_round_rect(bx, tabBarY, btnW, btnH, 23 * animScale, 255, 255, 255, math.floor(34 * alphaMult))
            draw_smooth_round_border(bx, tabBarY, btnW, btnH, 23 * animScale, 1.5, tabHasDirty and 255 or 255,
                tabHasDirty and 210 or 255, tabHasDirty and 75 or 255,
                math.floor((tabHasDirty and 210 or 80) * alphaMult))
            if tabHasDirty then
                djui_hud_set_color(255, 220, 100, aText)
            else
                djui_hud_set_color(238, 240, 248, math.floor(245 * alphaMult))
            end
        end
        local tabLabel = tabHasDirty and (t.name .. "*") or t.name
        local tw = djui_hud_measure_text(tabLabel) * 0.72 * animScale
        djui_hud_print_text(tabLabel, bx + (btnW - tw) * 0.5, tabBarY + 11 * animScale, 0.72 * animScale)
    end
    -- ========================================================================
    -- ОТДЕЛЬНАЯ КНОПКА СОХРАНЕНИЯ ПОД ОСНОВНЫМ ОКНОМ НАСТРОЕК
    -- ========================================================================
    local applyX = panelX
    local applyY = panelY + panelH + applyGap
    local applyW = panelW
    if isDirty then
        local pulse = 0.5 + 0.5 * math.sin(gTimer * 0.22)
        local bgAlpha = math.floor((ncApplyFocused and 215 or (135 + 45 * pulse)) * alphaMult)
        draw_smooth_round_rect(applyX, applyY, applyW, applyBtnH, 20, 45, 185, 95, bgAlpha)
        draw_smooth_round_border(applyX, applyY, applyW, applyBtnH, 20, ncApplyFocused and 3.5 or 2.5, 165, 255, 190,
            aBorder)
        djui_hud_set_color(255, 255, 255, aText)
    else
        local bgAlpha = math.floor((ncApplyFocused and 85 or 35) * alphaMult)
        draw_smooth_round_rect(applyX, applyY, applyW, applyBtnH, 20, 255, 255, 255, bgAlpha)
        draw_smooth_round_border(applyX, applyY, applyW, applyBtnH, 20, ncApplyFocused and 3.0 or 2.0, 250, 250, 255,
            math.floor((ncApplyFocused and 245 or 140) * alphaMult))
        djui_hud_set_color(220, 225, 235, math.floor(220 * alphaMult))
    end
    local applyLabel = isDirty and "Apply & Save Settings  [X / Y]" or "Settings Saved  (Apply & Save)"
    local alW = djui_hud_measure_text(applyLabel) * 0.92 * animScale
    djui_hud_print_text(applyLabel, applyX + (applyW - alW) * 0.5, applyY + 12 * animScale, 0.92 * animScale)

    -- Подсказка по управлению прямо под кнопкой сохранения
    local hintY = applyY + applyBtnH + 6 * animScale
    local controlsText = "[D-Pad / Stick] Navigate & Adjust   |   [L / R] Tabs   |   [A] Save / Select   |   [B] Exit"
    local hintScale = 0.62 * animScale
    local hintW = djui_hud_measure_text(controlsText) * hintScale

    -- Если текст шире кнопки, автоматически поджимаем масштаб под ширину панели
    if hintW > applyW then
        hintScale = hintScale * (applyW / hintW)
        hintW = applyW
    end

    djui_hud_set_color(205, 212, 228, math.floor(220 * alphaMult))
    djui_hud_print_text(controlsText, applyX + (applyW - hintW) * 0.5, hintY, hintScale)
    
    -- ========================================================================
    -- ПРАВАЯ КАРТОЧКА ОПИСАНИЯ (НА ВСЮ ВЫСОТУ, ИЛИ НАВЕРХУ В ВКЛАДКЕ SKINS & FX)
    -- ========================================================================
    draw_smooth_round_rect(infoX, infoY, infoW, infoH, 24, 24, 26, 33, aPanel)
    draw_smooth_round_border(infoX, infoY, infoW, infoH, 24, 3.0, unsavedExitWarnActive and 255 or 250,
        unsavedExitWarnActive and 195 or 250, unsavedExitWarnActive and 65 or 255, aBorder)
    local selItem = ncApplyFocused and {
        label = "Apply & Save Settings",
        info = "Saves all modified settings (highlighted in gold) and applies them immediately."
    } or tab.items[ncItemIdx]
    if selItem ~= nil then
        local titleY = draw_wrapped_info(selItem.label, infoX + 24, infoY + 22, infoW - 48, 0.98 * animScale, 255, 255,
            255, aText)
        djui_hud_set_color(255, 255, 255, math.floor(70 * alphaMult))
        djui_hud_render_rect(infoX + 24, titleY + 4, infoW - 48, 1.5)
        local nextY = titleY + 18
        if selItem.presetKey ~= nil and PRESET_INFO[selItem.presetKey] ~= nil then
            local pInfo = PRESET_INFO[selItem.presetKey]
            nextY = draw_wrapped_info(pInfo.desc, infoX + 24, nextY, infoW - 48, 0.78 * animScale, 225, 228, 238,
                math.floor(245 * alphaMult))
            nextY = draw_wrapped_info(pInfo.disabled, infoX + 24, nextY + 10, infoW - 48, 0.74 * animScale, 255, 180,
                115, math.floor(245 * alphaMult))
        else
            local desc = selItem.info or "Press Apply & Save below to apply changes."
            nextY = draw_wrapped_info(desc, infoX + 24, nextY, infoW - 48, 0.78 * animScale, 225, 228, 238,
                math.floor(245 * alphaMult))
            if selItem.key ~= nil then
                local itemChanged = is_key_dirty(selItem.key)
                if itemChanged then
                    local oldStr = format_raw_value(selItem, cfg[selItem.key])
                    local newStr = format_nc_item_value(selItem)
                    nextY = draw_wrapped_info(string.format("Modified: %s -> %s", oldStr, newStr), infoX + 24,
                        nextY + 12, infoW - 48, 0.78 * animScale, 255, 215, 85, aText)
                else
                    local curStr = "Saved: " .. format_nc_item_value(selItem)
                    nextY = draw_wrapped_info(curStr, infoX + 24, nextY + 12, infoW - 48, 0.76 * animScale, 150, 235,
                        175, math.floor(240 * alphaMult))
                end
            end
        end
        if unsavedExitWarnActive then
            draw_wrapped_info("WARNING: Unsaved changes! Press Apply & Save below, or press B again to discard.",
                infoX + 24, nextY + 14, infoW - 48, 0.74 * animScale, 255, 115, 115, aText)
        elseif isDirty then
            draw_wrapped_info("Press Apply & Save below (or X / Y) to save.", infoX + 24, nextY + 14, infoW - 48,
                0.72 * animScale, 255, 215, 95, math.floor(235 * alphaMult))
        end
    end
    -- ========================================================================
    -- ОКНО ПРЕДПРОСМОТРА СКИНА И ВСЕХ ВИЗУАЛЬНЫХ ЭФФЕКТОВ (ТОЛЬКО В SKINS & FX)
    -- ========================================================================
    if showSkinPreview then
        local prevX = infoX
        local prevY = infoY + infoH + 14 * animScale
        local prevW = infoW
        local prevH = totalGroupH - infoH - 14 * animScale

        draw_smooth_round_rect(prevX, prevY, prevW, prevH, 24, 24, 26, 33, aPanel)
        draw_smooth_round_border(prevX, prevY, prevW, prevH, 24, 3.0, 250, 250, 255, aBorder)

        local curSkin = draft.cloneSkin or 0
        local skinTitle = CLONE_SKIN_NAMES[curSkin] or "NOISE"
        local stW = djui_hud_measure_text(skinTitle) * 0.85 * animScale
        djui_hud_set_color(245, 248, 255, aText)
        djui_hud_print_text(skinTitle, prevX + (prevW - stW) * 0.5, prevY + 12 * animScale, 0.85 * animScale)

        -- 1. Индикатор музыки погони (живой эквалайзер + режим Single Track)
        local eqX = prevX + prevW - 38 * animScale
        local eqY = prevY + 16 * animScale
        if draft.musicEnabled then
            local volFactor = math.max(0.15, draft.musicVolume or 0.7)
            local isSingle = (draft.singleTrackMusic == true)

            if isSingle then
                -- Подпись "1-TRK" слева от эквалайзера и единая синхронная волна
                local tag = "1-TRK"
                local tagW = djui_hud_measure_text(tag) * 0.48 * animScale
                djui_hud_set_color(115, 215, 255, aText)
                djui_hud_print_text(tag, eqX - tagW - 8 * animScale, eqY + 2 * animScale, 0.48 * animScale)

                for bar = 1, 3 do
                    local wave = math.abs(math.sin(gTimer * 0.18 + (bar - 2) * 0.35))
                    local hBar = (7 + 9 * volFactor * wave) * animScale
                    djui_hud_set_color(115, 215, 255, aText)
                    djui_hud_render_rect(eqX + (bar - 1) * 6 * animScale, eqY + (16 * animScale - hBar), 4 * animScale,
                        hBar)
                end
            else
                -- Стандартный многодорожечный режим (3 зелёные полосы вразнобой)
                for bar = 1, 3 do
                    local hBar = (6 + 10 * volFactor * math.abs(math.sin(gTimer * 0.25 + bar * 1.4))) * animScale
                    djui_hud_set_color(120, 240, 165, aText)
                    djui_hud_render_rect(eqX + (bar - 1) * 6 * animScale, eqY + (16 * animScale - hBar), 4 * animScale,
                        hBar)
                end
            end
        else
            djui_hud_set_color(140, 145, 160, math.floor(150 * alphaMult))
            djui_hud_render_rect(eqX, eqY + 12 * animScale, 16 * animScale, 3 * animScale)
        end

        -- 2. Эффект Screen Static Noise внутри карточки предпросмотра
        if draft.staticNoiseEnabled then
            local radNorm = math.max(0.2, math.min(1.0, (draft.staticNoiseRadius or 900) / 2500.0))
            local grains = math.floor(18 + 38 * radNorm)
            for g = 1, grains do
                local gx = prevX + 14 + math.random(0, math.max(1, math.floor(prevW - 32)))
                local gy = prevY + 42 + math.random(0, math.max(1, math.floor(prevH - 56)))
                local gw = math.random(3, 8)
                local gh = math.random(2, 4)
                local shade = (g % 2 == 0) and 15 or 240
                djui_hud_set_color(shade, shade, shade, math.floor((55 + 75 * radNorm) * alphaMult))
                djui_hud_render_rect(gx, gy, gw, gh)
            end
        end

        local atlas = get_skin_atlas_texture()
        local t = gTimer * 0.08
        local bobY = math.sin(t) * 3.5 * animScale

        -- 3. Смещение по высоте (Model Height Offset: 0 = снизу у пола, 50 = центр, 100 = выше)
        local hOff = (draft.cloneHeightOffset ~= nil) and draft.cloneHeightOffset or 50
        local normH = (hOff - 50) / 50.0 -- от -1.0 до +1.0
        local maxShiftY = prevH * 0.16
        local centerX = prevX + prevW * 0.5
        local centerY = prevY + prevH * 0.58 - normH * maxShiftY + bobY

        -- Линия опорной плоскости («пола») для наглядности высоты
        local floorLineY = prevY + prevH * 0.82
        djui_hud_set_color(255, 255, 255, math.floor(45 * alphaMult))
        djui_hud_render_rect(prevX + 26 * animScale, floorLineY, prevW - 52 * animScale, 1.5)

        local drawW, drawH = 96 * animScale, 96 * animScale
        local tileW, tileH, tileX, tileY = 0, 0, 0, 0
        local scaleX, scaleY = 1.0, 1.0

        if atlas ~= nil and djui_hud_render_texture_tile ~= nil then
            local totalSkins = 4
            tileW = math.floor(atlas.width / totalSkins)
            tileH = atlas.height
            tileX = (curSkin % totalSkins) * tileW
            tileY = 0

            local maxDrawH = (prevH - 64 * animScale) * 0.85
            local maxDrawW = (prevW - 56 * animScale) * 0.85
            local aspect = tileW / math.max(1, tileH)
            drawH = maxDrawH
            drawW = drawH * aspect
            if drawW > maxDrawW then
                drawW = maxDrawW
                drawH = drawW / math.max(0.01, aspect)
            end
            scaleX = drawW / math.max(1, tileW)
            scaleY = drawH / math.max(1, tileH)
        end

        -- 4. Синий силуэт STOP (Grab & STOP Silhouette) рядом со скином
        if draft.grabSilhouetteEnabled then
            local silOffsetX = -drawW * 0.42
            local silX = centerX + silOffsetX
            local silY = centerY + 4 * animScale
            local durPulse = math.floor((140 + 45 * math.sin(gTimer * 0.12)) * alphaMult)

            if atlas ~= nil and djui_hud_render_texture_tile ~= nil then
                djui_hud_set_color(55, 155, 255, durPulse)
                djui_hud_render_texture_tile(atlas, silX - drawW * 0.45, silY - drawH * 0.45, scaleX * 0.9,
                    scaleY * 0.9, tileX, tileY, tileW, tileH)
            else
                draw_smooth_round_rect(silX - drawW * 0.35, silY - drawH * 0.35, drawW * 0.7, drawH * 0.7, 12, 55, 155,
                    255, durPulse)
            end

            local stopLbl = "STOP"
            local slW = djui_hud_measure_text(stopLbl) * 0.52 * animScale
            djui_hud_set_color(95, 195, 255, aText)
            djui_hud_print_text(stopLbl, silX - slW * 0.5, silY - drawH * 0.54, 0.52 * animScale)
        end

        -- 5. Основной спрайт выбранного скина
        if atlas ~= nil and djui_hud_render_texture_tile ~= nil then
            if curSkin == 3 then
                for k = 1, 4 do
                    local ang = t * 0.7 + k * 1.57
                    local ox = math.cos(ang) * 16 * animScale
                    local oy = math.sin(ang * 1.3) * 9 * animScale
                    djui_hud_set_color(0, 0, 0, math.floor(165 * alphaMult))
                    djui_hud_render_texture_tile(atlas, centerX - drawW * 0.45 + ox, centerY - drawH * 0.45 + oy,
                        scaleX * 0.9, scaleY * 0.9, tileX, tileY, tileW, tileH)
                end
            end

            djui_hud_set_color(255, 255, 255, aText)
            djui_hud_render_texture_tile(atlas, centerX - drawW * 0.5, centerY - drawH * 0.5, scaleX, scaleY, tileX,
                tileY, tileW, tileH)
        else
            local boxS = math.min(prevW, prevH) * 0.38
            draw_smooth_round_rect(centerX - boxS * 0.5, centerY - boxS * 0.5, boxS, boxS, 16, 220, 225, 240,
                math.floor(190 * alphaMult))
        end

        -- 6. Красная рамка CCTV Red Box вокруг спрайта клона
        if draft.cctvBoxEnabled then
            local bW = drawW * 1.08
            local bH = drawH * 1.08
            local bL = centerX - bW * 0.5
            local bT = centerY - bH * 0.5
            local bR = bL + bW
            local bB = bT + bH
            local cLen = 12 * animScale
            local cThk = 2.5

            djui_hud_set_color(255, 40, 40, math.floor(140 * alphaMult))
            djui_hud_render_rect(bL, bT, bW, 1)
            djui_hud_render_rect(bL, bB - 1, bW, 1)
            djui_hud_render_rect(bL, bT, 1, bH)
            djui_hud_render_rect(bR - 1, bT, 1, bH)

            djui_hud_set_color(255, 45, 45, aText)
            djui_hud_render_rect(bL, bT, cLen, cThk)
            djui_hud_render_rect(bL, bT, cThk, cLen)
            djui_hud_render_rect(bR - cLen, bT, cLen, cThk)
            djui_hud_render_rect(bR - cThk, bT, cThk, cLen)
            djui_hud_render_rect(bL, bB - cThk, cLen, cThk)
            djui_hud_render_rect(bL, bB - cLen, cThk, cLen)
            djui_hud_render_rect(bR - cLen, bB - cThk, cLen, cThk)
            djui_hud_render_rect(bR - cThk, bB - cLen, cThk, cLen)

            djui_hud_set_color(255, 55, 55, aText)
            djui_hud_print_text("NOISE-OBJ", bL, bT - 15 * animScale, 0.46 * animScale)
        end
    end

    -- Живой индикатор положения выбранного таймера поверх меню при настройке его координат X/Y
    if selItem ~= nil and selItem.key ~= nil then
        local previewKey = selItem.key
        local pX, pY, pLabel, pR, pG, pB = nil, nil, nil, 255, 255, 255
        if previewKey == "chaosPosX" or previewKey == "chaosPosY" then
            pX, pY, pLabel, pR, pG, pB = draft.chaosPosX or 0.98, draft.chaosPosY or 0.26, "CHAOS POS", 90, 225, 255
        elseif previewKey == "stagePosX" or previewKey == "stagePosY" then
            pX, pY, pLabel, pR, pG, pB = draft.stagePosX or 0.98, draft.stagePosY or 0.40, "STAGE POS", 255, 95, 75
        elseif previewKey == "overdrivePosX" or previewKey == "overdrivePosY" then
            pX, pY, pLabel, pR, pG, pB = draft.overdrivePosX or 0.98, draft.overdrivePosY or 0.54, "OVERDRIVE POS", 255,
                135, 45
        elseif previewKey == "tripleClockPosX" or previewKey == "tripleClockPosY" then
            pX, pY, pLabel, pR, pG, pB = draft.tripleClockPosX or 0.96, draft.tripleClockPosY or 0.24, "TRIPLE CLOCK",
                250, 215, 95
        end

        if pX ~= nil and pY ~= nil then
            local sc = draft.timerScale or 1.45
            local boxW = 215 * sc
            local boxH = 46 * sc
            local bx = math.max(10, math.min(screenW - boxW - 10, (screenW - boxW) * pX))
            local by = math.max(10, math.min(screenH - boxH - 10, (screenH - boxH) * pY))

            draw_smooth_round_rect(bx, by, boxW, boxH, 10, pR, pG, pB, 85)
            draw_smooth_round_border(bx, by, boxW, boxH, 10, 2.5, pR, pG, pB, 255)
            local lw = djui_hud_measure_text(pLabel) * 0.65
            djui_hud_set_color(255, 255, 255, 255)
            djui_hud_print_text(pLabel, bx + (boxW - lw) * 0.5, by + (boxH - 18) * 0.5, 0.65)
        end
    end
end
local function toggle_nc_chat_command(msg)
    if isNcMenuOpen then
        close_nc_menu()
    else
        open_nc_menu()
    end
    return true
end
if hook_chat_command ~= nil then
    hook_chat_command("noise-clone", "Open Noise Clone settings menu", toggle_nc_chat_command)
end
hook_event(HOOK_BEFORE_MARIO_UPDATE, before_nc_mario_update)
hook_event(HOOK_ON_HUD_RENDER, render_nc_hud_menu)
