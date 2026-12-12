-- 01_config.lua: Настройки мода, сохранение через mod_storage, пресеты и глобальные переменные состояния
PLAYLIST_FILES = {}

SOUND_RADIUS = 650 -- Дистанция звука электричества
RAGE_MIN_HISTORY = 24 -- Минимальный буфер истории в Rage Mode
FIRE_PARTICLES_PER_FRAME = 5 -- Количество частиц огня за кадр
KICK_RADIUS = 135 -- Радиус срабатывания пинка/удара по клону

KICK_ACTIONS = {
    [ACT_PUNCHING] = true,
    [ACT_MOVE_PUNCHING] = true,
    [ACT_JUMP_KICK] = true,
    [ACT_DIVE] = true,
    [ACT_SLIDE_KICK] = true,
    [ACT_SLIDE_KICK_SLIDE] = true,
    [ACT_GROUND_POUND] = true,
    [ACT_GROUND_POUND_LAND] = true
}

VANILLA_MODELS = {
    [E_MODEL_MARIO] = true,
    [E_MODEL_LUIGI] = true,
    [E_MODEL_TOAD_PLAYER] = true,
    [E_MODEL_WALUIGI] = true,
    [E_MODEL_WARIO] = true
}

-- Активные настройки
cfg = {
    cloneEnabled = true, -- Включить / выключить самого клона
    canKickClone = true, -- Разрешить пинать и оглушать клона
    groundPoundBuff = true, -- Бафф на удар задом (Ground Pound)
    blackModeEnabled = true, -- Разрешить Чёрный режим (пинки в Rage Mode)
    blackModeMinKicks = 5, -- Минимум пинков в Rage Mode для запуска Чёрного режима
    blackModeMaxKicks = 10, -- Максимум пинков в Rage Mode для запуска Чёрного режима
    blackCloneSpeed = 40.0, -- Скорость бега чёрного клона при открытом глазе
    blackLungeEnabled = true, -- Разрешить клону набрасываться при закрытом глазе
    blackLungeSpeed = 36.0, -- Скорость полёта к игроку во время наскока
    blackLungeCooldown = 140, -- Пауза между наскоками в кадрах (меньше = чаще нападает)
    blackLungeStunFrames = 55, -- Пауза после того, как игрок оттолкнул клона (меньше = быстрее встаёт)
    perpetualBlackMode = false, -- Вечный Чёрный режим (Таинственный режим)
    nerfEyePush = true, -- Нёрф 5: Игнорировать внешние толчки при открытом глазе
    eyeWarningFrames = 36, -- Длительность предупреждения перед открытием глаза (30 = 1 сек)
    randomBlackModeChance = 0.0, -- Шанс в секунду (30 кадров) спонтанного перехода в Black Mode во время Rage Mode (для Impossible)
    rageKickSpeedBonus = 0.12, -- Прибавка скорости за каждый пинок в Rage Mode (+12%)
    kickStunFrames = 55, -- Длительность оглушения клона после пинка в кадрах (30 = 1 сек)
    kickRagePenaltyFrames = 150, -- На сколько кадров сокращается таймер до Rage Mode при пинке
    rageAllowed = true, -- Разрешить режим агрессии (Rage Mode)
    perpetualRage = false, -- Вечный режим агрессии (Rage Mode с первой секунды)
    ragePauses = true, -- Короткие остановки в режиме агрессии
    ragePauseMult = 1.0, -- Множитель длительности пауз в Rage Mode (меньше = короче паузы)
    nerfCannons = true, -- Отключение урона от клона в пушке
    nerfWater = true, -- Замедление в воде
    waterSlowdown = 0.25, -- Сила замедления в воде (-25%)
    nerfSlowdownFactor = 0.72, -- Единый ползунок замедления для деревьев, уступов и диалогов (0.0 = выкл)
    musicEnabled = true,
    musicVolume = 0.65,
    playlistText = "1.mp3", -- Список треков из sound/playlist/ через запятую
    delayFrames = 60, -- Задержка преследования в кадрах
    killRadius = 75, -- Радиус касания
    chaseRadius = 1200, -- Дистанция ускорения (синий режим)
    catchupRadius = 450, -- Дистанция возврата в обычный темп
    baseSlowdown = 0.0, -- Базовое замедление клона в обычном темпе
    chaseExtraSpeed = 0.35, -- Прибавка к скорости в синем режиме (+35%)
    rageTimeFrames = 1350, -- Время до Rage Mode в кадрах (45 сек * 30 FPS)
    rageExtraSpeed = 0.55, -- Прибавка к скорости в Rage Mode (+55%)
    shakeEnabled = true, -- Включить тряску камеры при приближении клона
    shakeRadius = 520, -- Радиус начала тряски камеры
    staticNoiseEnabled = true, -- Включить VHS-шум по краям экрана при приближении
    staticNoiseRadius = 900, -- Радиус начала VHS-шума по краям
    duoProblemsEnabled = false, -- Включить "Duo Problems" (второй клон в Тёмном режиме)
    duoProblemsRage = false -- Второй клон в "Duo Problems" работает в Rage Mode (иначе в обычном)
}

-- Сохраняем эталонные настройки по умолчанию до загрузки из mod_storage
DEFAULT_CFG = {}
for k, v in pairs(cfg) do
    DEFAULT_CFG[k] = v
end

selectedPresetName = "Normal"

function roll_black_mode_threshold()
    local minK = math.min(cfg.blackModeMinKicks, cfg.blackModeMaxKicks)
    local maxK = math.max(cfg.blackModeMinKicks, cfg.blackModeMaxKicks)
    return math.random(minK, maxK)
end

function save_settings_to_storage()
    if mod_storage_save == nil then
        return
    end

    for k, v in pairs(cfg) do
        if type(v) == "boolean" then
            if mod_storage_save_bool ~= nil then
                mod_storage_save_bool(k, v)
            else
                mod_storage_save(k, v and "1" or "0")
            end
        elseif type(v) == "number" then
            if mod_storage_save_number ~= nil then
                mod_storage_save_number(k, v)
            else
                mod_storage_save(k, tostring(v))
            end
        elseif type(v) == "string" then
            mod_storage_save(k, v)
        end
    end

    mod_storage_save("selectedPresetName", tostring(selectedPresetName))
end

function load_settings_from_storage()
    if mod_storage_load == nil then
        return
    end

    local hasSaved = mod_storage_load("selectedPresetName")
    if hasSaved == nil or hasSaved == "" then
        return
    end

    selectedPresetName = hasSaved

    for k, defaultVal in pairs(cfg) do
        if type(defaultVal) == "boolean" then
            if mod_storage_load_bool ~= nil then
                local raw = mod_storage_load(k)
                if raw ~= nil and raw ~= "" then
                    cfg[k] = mod_storage_load_bool(k)
                end
            else
                local raw = mod_storage_load(k)
                if raw == "true" or raw == "1" then
                    cfg[k] = true
                elseif raw == "false" or raw == "0" then
                    cfg[k] = false
                end
            end
        elseif type(defaultVal) == "number" then
            local raw = mod_storage_load(k)
            if raw ~= nil and raw ~= "" then
                local num = tonumber(raw)
                if num ~= nil then
                    cfg[k] = num
                end
            end
        elseif type(defaultVal) == "string" then
            local raw = mod_storage_load(k)
            if raw ~= nil then
                cfg[k] = raw
            end
        end
    end
end

load_settings_from_storage()

-- Черновик настроек в меню
draft = {}
for k, v in pairs(cfg) do
    draft[k] = v
end

-- Состояние клона и режимов
history = {}
cloneObj = nil
savedPalette = {}
hasSavedPalette = false
savedModelState = nil
cloneAppearanceApplied = false
spawnWaitTimer = cfg.delayFrames
doorDelayOverride = nil -- Если не nil, reset_clone() использует это время вместо стандартного delayFrames
shockedByClone = false
isChasing = false
isRage = (cfg.rageAllowed and cfg.perpetualRage)
chaseTimer = 0
speedAccum = 0
slowAccum = 0
baseSlowAccum = 0
ragePauseTimer = 0
rageNextPauseCooldown = 120
wasInSafeSpot = false

-- Пинки и усиление Rage Mode
kickStunTimer = 0
kickVelX = 0
kickVelY = 0
kickVelZ = 0
wasStunned = false
groundPoundMissChance = 0.15
gpAttemptedThisAction = false
rageKickCount = 0
blackModeKickThreshold = roll_black_mode_threshold()

-- Состояние Чёрного режима (Black Mode) и механики Глаза
isBlackMode = (cfg.cloneEnabled and cfg.blackModeEnabled and cfg.perpetualBlackMode)
eyeState = "hidden" -- "hidden" | "warning" | "open"
eyeTimer = math.random(120, 240)
eyeGraceTimer = 0
blackCloneX = 0
blackCloneY = 0
blackCloneZ = 0
blackCloneYaw = 0
blackCloneInitialized = false
blackSpawnGraceTimer = 0 -- Стартовая пауза при переходе в Тёмный режим (чтобы игрок успел среагировать)
blackLungeState = "idle" -- "idle" | "windup" | "lunging" | "recover"
blackLungeTimer = 90
blackLungeVelX = 0
blackLungeVelY = 0
blackLungeVelZ = 0

-- Рядом с spawnWaitTimer = cfg.delayFrames:
emergeTimer = 0
EMERGE_DURATION = 45 -- Длительность вылезания из земли (45 кадров = 1.5 сек)

shockedByClone = false
cloneHitCount = 0 -- Сколько раз клон ударил игрока в текущей жизни (усиливает помехи)
wasShockedByCloneInLife = false -- Запоминаем, что в этой жизни нас бил именно клон
deathStaticTimer = 0 -- Фаза 1 смерти: весь экран перекрыт помехами (например, 28 кадров)
noSignalTimer = 0 -- Фаза 2 смерти: синий экран NO SIGNAL (например, 65 кадров)

duoCloneObj = nil
duoHistory = {}
duoSpeedAccum = 0
duoSpawnWaitTimer = 0

function deactivate_black_mode()
    -- Если включён вечный Чёрный режим (Таинственный пресет), он не выключается
    if cfg.cloneEnabled and cfg.blackModeEnabled and cfg.perpetualBlackMode then
        isBlackMode = true
        eyeState = "hidden"
        eyeTimer = math.random(100, 200)
        eyeGraceTimer = 0
        blackCloneInitialized = false
        return
    end

    isBlackMode = false
    eyeState = "hidden"
    eyeTimer = math.random(120, 240)
    eyeGraceTimer = 0
    eyePosXNorm = 0.50 -- Позиция глаза по X (0.18 .. 0.82)
    eyePosYNorm = 0.22 -- Позиция глаза по Y (0.18 .. 0.78)

    rageKickCount = 0
    blackModeKickThreshold = roll_black_mode_threshold()
    blackCloneInitialized = false
end

function randomize_eye_position()
    -- Выбираем случайную позицию, избегая самых краёв экрана
    eyePosXNorm = math.random(20, 80) / 100.0
    eyePosYNorm = math.random(20, 75) / 100.0
end

function reset_clone()
    restore_player_appearance()
    local m = gMarioStates[0]
    -- Сбрасываем счётчик ударов только когда игрок уже умер и таймеры экрана смерти не активны
    if (m == nil or m.health <= 0x100) and (deathStaticTimer or 0) <= 0 and (noSignalTimer or 0) <= 0 then
        cloneHitCount = 0
        wasShockedByCloneInLife = false
    end
    history = {}

    if doorDelayOverride ~= nil then
        spawnWaitTimer = math.max(15, doorDelayOverride)
        doorDelayOverride = nil
    else
        spawnWaitTimer = cfg.delayFrames
    end

    shockedByClone = false
    isChasing = false
    isRage = (cfg.rageAllowed and cfg.perpetualRage)
    chaseTimer = 0
    speedAccum = 0
    slowAccum = 0
    baseSlowAccum = 0
    ragePauseTimer = 0
    rageNextPauseCooldown = 120
    wasInSafeSpot = false
    cloneVhsState = "none"
    cloneVhsPlayTimer = 0
    isCloneStopped = false
    stoppedFramesCounter = 0
    prevCloneX = nil
    prevCloneZ = nil
    kickStunTimer = 0
    kickVelX = 0
    kickVelY = 0
    kickVelZ = 0
    wasStunned = false
    groundPoundMissChance = 0.15
    gpAttemptedThisAction = false
    rageKickCount = 0
    blackCloneInitialized = false
    if isBlackMode or cfg.perpetualBlackMode then
        blackSpawnGraceTimer = 75
    else
        blackSpawnGraceTimer = 0
    end
    emergeTimer = 0
    blackLungeState = "idle"
    blackLungeTimer = cfg.blackLungeCooldown or 140

    if cfg.cloneEnabled and cfg.blackModeEnabled and cfg.perpetualBlackMode then
        isBlackMode = true
    end

    -- В Чёрном режиме флаг isBlackMode намеренно НЕ сбрасывается!
    if not isBlackMode then
        blackModeKickThreshold = roll_black_mode_threshold()
    else
        eyeState = "hidden"
        eyeTimer = math.random(90, 180)
        eyeGraceTimer = 0
    end

    if cloneObj ~= nil then
        obj_mark_for_deletion(cloneObj)
        cloneObj = nil
    end

    if duoCloneObj ~= nil then
        obj_mark_for_deletion(duoCloneObj)
        duoCloneObj = nil
    end
    duoHistory = {}
    duoSpeedAccum = 0
    duoSpawnWaitTimer = cfg.delayFrames or 60
end

function apply_draft_settings()
    if draft.blackModeMinKicks > draft.blackModeMaxKicks then
        draft.blackModeMaxKicks = draft.blackModeMinKicks
    end

    for k, v in pairs(draft) do
        cfg[k] = v
    end

    if reload_custom_playlist ~= nil then
        reload_custom_playlist()
    end

    if not cfg.blackModeEnabled then
        cfg.perpetualBlackMode = false
        draft.perpetualBlackMode = false
        deactivate_black_mode()
    elseif cfg.perpetualBlackMode and cfg.cloneEnabled then
        isBlackMode = true
    elseif not cfg.perpetualBlackMode and isBlackMode and selectedPresetName ~= "Custom" then
        -- Если переключились с Таинственного пресета на обычный — выключаем вечный Чёрный режим
        deactivate_black_mode()
    end

    if not isBlackMode then
        blackModeKickThreshold = roll_black_mode_threshold()
    end

    if not cfg.rageAllowed then
        cfg.perpetualRage = false
        draft.perpetualRage = false
        isRage = false
        chaseTimer = 0
    elseif cfg.perpetualRage then
        isRage = true
    else
        isRage = false
        chaseTimer = 0
    end

    if not cfg.ragePauses then
        ragePauseTimer = 0
    end

    if not cfg.cloneEnabled or not cfg.musicEnabled then
        stop_chase_music()
    end

    if spawnWaitTimer > cfg.delayFrames then
        spawnWaitTimer = cfg.delayFrames
    end

    if kickStunTimer > cfg.kickStunFrames then
        kickStunTimer = cfg.kickStunFrames
    end

    if not cfg.cloneEnabled then
        cfg.perpetualBlackMode = false
        deactivate_black_mode()
        reset_clone()
    end

    save_settings_to_storage()
    if sync_menu_ui ~= nil then
        sync_menu_ui()
    end

    if djui_popup_create ~= nil then
        djui_popup_create("Noise Clone: Settings Saved & Applied (" .. selectedPresetName .. ")", 2)
    end
end

function reset_settings_to_default()
    selectedPresetName = "Normal"
    for k, v in pairs(DEFAULT_CFG) do
        draft[k] = v
    end
    apply_draft_settings()
    if djui_popup_create ~= nil then
        djui_popup_create("Noise Clone: All Settings Reset to Default!", 2)
    end
end
