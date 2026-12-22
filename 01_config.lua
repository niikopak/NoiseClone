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
    eyeOpenFrames = 135, -- Сколько кадров глаз остаётся открытым (135 = 4.5 сек; 150 = 5 сек)
    hallucinationEscalationSeconds = 20, -- Каждые N секунд в Тёмном режиме растёт интенсивность случайных текстур на экране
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
    duoProblemsRage = false, -- Второй клон в "Duo Problems" работает в Rage Mode (иначе в обычном)
    rainbowModeEnabled = false, -- Отдельная опция (как Duo Problems): Радужный режим (Star Power + полёты + лучи из земли)
    rainbowSpeed = 150, -- Базовая скорость преследования в Радужном режиме
    rainbowLungeSpeed = 150, -- Скорость полёта при рывке в Радужном режиме
    rainbowLungeCooldown = 20, -- Пауза между рывками в кадрах
    rainbowBeamCooldown = 2, -- Как часто выпускаются лучи из земли (120 = 4 сек)
    rainbowBeamCount = 8, -- Сколько лучей выпускается за один раз
    randomModeEnabled = false, -- Рандомный режим: каждые N секунд перемешивает все настройки мода
    randomModeIntervalSec = 20, -- Интервал перемешивания настроек в секундах (5..120)
    grabSilhouetteEnabled = true, -- Хватать игрока при касании и оставлять синий силуэт STOP (видят все)
    stopSilhouetteDurationSec = 900, -- 900 секунд = 15 минут жизни синего силуэта STOP
    cloneHeightOffset = 50, -- Смещение центра скелета по высоте (50 = стандартный скелет, 0 = корень в пятках)
    cloneSkin = 0, -- 0: Classic Metal | 1: Doppelganger (No Metal) | 2: Shadow Ray (Black) | 3: Grace Eye (Trails)
    cctvBoxEnabled = false, -- Красная рамка камеры наблюдения вокруг клона с надписью NOISE-OBJ-Никнейм
    singleTrackMusic = false,
    showStageTimer = false,
    overdriveTimerEnabled = false,
    overdriveTimerSec = 90,
    timerDisplayUnit = 1, -- 0 = ML (1:11:111), 1 = SK (1:11), 2 = MN (1)
    timerSkin = 0, -- 0 = Neon Bar, 1 = Analog Clock, 2 = VHS Counter, 3 = Triple Clock
    timerScale = 1.45,
    chaosPosX = 0.98,
    chaosPosY = 0.26,
    stagePosX = 0.98,
    stagePosY = 0.40,
    overdrivePosX = 0.98,
    overdrivePosY = 0.54,
    tripleClockPosX = 0.96,
    tripleClockPosY = 0.24,
    overdriveWarpBonusSec = 40,
    overdriveCoinBonusSec = 1,
    overdriveStarBonusSec = 180,
    blackBribeCoins = 50
}

-- Сохраняем эталонные настройки по умолчанию до загрузки из mod_storage
DEFAULT_CFG = {}
for k, v in pairs(cfg) do
    DEFAULT_CFG[k] = v
end

selectedPresetName = "Normal"

observedMaxHealth = 0x880 -- Реальное макс. здоровье текущего персонажа (учитывает Character Select)

function get_player_max_health(m)
    -- 1. Проверяем API мода Character Select (_G.charSelect), если он подключён на сервере
    if _G.charSelect ~= nil then
        if _G.charSelect.character_get_current_table ~= nil then
            local ok, charTable = pcall(_G.charSelect.character_get_current_table)
            if ok and charTable ~= nil then
                local csHealth = charTable.health or charTable.maxHealth
                if type(csHealth) == "number" and csHealth > 0x100 then
                    return csHealth
                end
            end
        end
        if _G.charSelect.get_status ~= nil then
            local ok, status = pcall(_G.charSelect.get_status, 0)
            if ok and status ~= nil and type(status.health) == "number" and status.health > 0x100 then
                return status.health
            end
        end
    end

    -- 2. Отслеживаем фактический максимум m.health игрока в текущей жизни
    if m ~= nil and m.health ~= nil and m.health > (observedMaxHealth or 0x880) then
        observedMaxHealth = m.health
    end
    return observedMaxHealth or 0x880
end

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

-- Состояние Чёрного режима (Black Mode), одного Глаза и экранных галлюцинаций
isBlackMode = (cfg.cloneEnabled and cfg.blackModeEnabled and cfg.perpetualBlackMode)
eyeState = "hidden" -- "hidden" | "warning" | "open"
eyeTimer = math.random(120, 240)
eyeGraceTimer = 0
eyePosXNorm = 0.50
eyePosYNorm = 0.22
blackModeDurationFrames = 0 -- Сколько кадров игрок находится в Тёмном режиме
hallucinations = {} -- Список временных текстур на экране: { tex, xNorm, yNorm, scale, life, maxLife, r, g, b }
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
screamerSoundCooldown = 0 -- Защита звука скримера от глушения stop_all_sounds()
screamerRepeatTimer = 0 -- Таймер для второго резкого удара скримера

duoCloneObj = nil
duoHistory = {}
duoSpeedAccum = 0
duoSpawnWaitTimer = 0

-- Состояние Радужного режима (отдельная опция) и лучей из земли
isRainbowMode = (cfg.cloneEnabled and cfg.rainbowModeEnabled)
rainbowHueTimer = 0
rainbowSpawnGraceTimer = 0
rainbowBeamTimer = 90
rainbowBeams = {} -- Активные лучи из земли
rainbowGroundTraces = {} -- Светящиеся радужные следы на земле под лучами
randomModeTimer = (cfg.randomModeIntervalSec or 20) * 30

overdriveTimer = 0
overdriveMaxCurrentFrames = 2700
isOverdriveActive = false
local lastWarpLevel = nil
local lastWarpArea = nil
local lastWarpAct = nil
local prevTrackedCoins = nil
local prevTrackedStars = nil

grabAnimTimer = 0 -- Таймер анимации захвата перед телепортацией клона на спавн
grabPosX = 0
grabPosY = 0
grabPosZ = 0
grabYaw = 0

graceEyeTrails = {} -- Следы на земле, которые оставляет скин Grace Eye

function randomize_eye_position()
    eyePosXNorm = math.random(20, 80) / 100.0
    eyePosYNorm = math.random(20, 75) / 100.0
end

function cleanup_duo_clone()
    if duoCloneObj ~= nil then
        obj_mark_for_deletion(duoCloneObj)
        duoCloneObj = nil
    end
    duoHistory = {}
    duoIsChasing = false
    duoIsStopped = false
    duoSpeedAccum = 0
end

function restore_clone_model_to_player()
    local m = gMarioStates[0]
    if cloneObj ~= nil and m ~= nil and m.marioObj ~= nil then
        obj_set_model_extended(cloneObj, obj_get_model_id_extended(m.marioObj))
        cloneObj.oFaceAnglePitch = 0
        cloneObj.oFaceAngleRoll = 0
        local cGfx = cloneObj.header.gfx
        if cGfx ~= nil and m.marioObj.header.gfx ~= nil then
            cGfx.animInfo.curAnim = m.marioObj.header.gfx.animInfo.curAnim
            cGfx.animInfo.animFrame = m.marioObj.header.gfx.animInfo.animFrame
            cGfx.animInfo.animAccel = m.marioObj.header.gfx.animInfo.animAccel
        end
    end
end

function deactivate_black_mode()
    if cfg.cloneEnabled and cfg.blackModeEnabled and cfg.perpetualBlackMode then
        isBlackMode = true
        eyeState = "hidden"
        eyeTimer = math.random(100, 200)
        eyeGraceTimer = 0
        blackModeDurationFrames = 0
        hallucinations = {}
        blackCloneInitialized = false
        return
    end

    isBlackMode = false
    cleanup_duo_clone()
    restore_clone_model_to_player()
    eyeState = "hidden"
    eyeTimer = math.random(120, 240)
    eyeGraceTimer = 0
    eyePosXNorm = 0.50
    eyePosYNorm = 0.22
    blackModeDurationFrames = 0
    hallucinations = {}

    rageKickCount = 0
    blackModeKickThreshold = roll_black_mode_threshold()
    blackCloneInitialized = false
end

function clear_rainbow_beams()
    rainbowBeams = {}
    rainbowGroundTraces = {}
end

function reset_clone()
    restore_player_appearance()
    local m = gMarioStates[0]
    -- Сбрасываем счётчик ударов только когда игрок уже умер и таймеры экрана смерти не активны
    if (m == nil or m.health <= 0x0FF) and (deathStaticTimer or 0) <= 0 and (noSignalTimer or 0) <= 0 then
        cloneHitCount = 0
        wasShockedByCloneInLife = false
        observedMaxHealth = 0x880
    end
    history = {}

    local appliedDelay = cfg.delayFrames or 60
    if doorDelayOverride ~= nil then
        appliedDelay = math.max(15, doorDelayOverride)
        doorDelayOverride = nil
    end
    spawnWaitTimer = appliedDelay
    graceEyeTrails = {}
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
    hallucinations = {}
    if not isBlackMode then
        blackModeKickThreshold = roll_black_mode_threshold()
        blackModeDurationFrames = 0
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
    duoSpawnWaitTimer = appliedDelay

    clear_rainbow_beams()
    rainbowBeamTimer = 75
    if cfg.cloneEnabled and cfg.rainbowModeEnabled then
        isRainbowMode = true
        isBlackMode = false
        rainbowSpawnGraceTimer = math.max(75, cfg.delayFrames or 60)
        rainbowBeamTimer = 90
    else
        isRainbowMode = false
        rainbowSpawnGraceTimer = 0
    end
    grabAnimTimer = 0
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
    randomModeTimer = math.max(150, (cfg.randomModeIntervalSec or 20) * 30)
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
        restore_clone_model_to_player()
    end
    if not isBlackMode or not cfg.duoProblemsEnabled then
        cleanup_duo_clone()
    end
    if not isOverdriveActive then
        overdriveTimer = math.max(30, (cfg.overdriveTimerSec or 90) * 30)
        overdriveMaxCurrentFrames = overdriveTimer
    end
    if cfg.cloneEnabled and cfg.rainbowModeEnabled then
        isRainbowMode = true
        isBlackMode = false
    else
        isRainbowMode = false
        clear_rainbow_beams()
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
function apply_random_chaos_settings()
    if not cfg.cloneEnabled or not cfg.randomModeEnabled then
        return
    end

    -- 1. Случайно выбираем активную стадию (Обычный / Rage / Black / Rainbow)
    local stageRoll = math.random(1, 4)
    cfg.rageAllowed = (stageRoll == 2 or math.random() < 0.7)
    cfg.perpetualRage = (stageRoll == 2)
    cfg.blackModeEnabled = (stageRoll == 3 or math.random() < 0.65)
    cfg.perpetualBlackMode = (stageRoll == 3)
    cfg.rainbowModeEnabled = (stageRoll == 4)

    -- 2. Случайные боевые и физические параметры
    cfg.canKickClone = (math.random() < 0.75)
    cfg.groundPoundBuff = (math.random() < 0.60)
    cfg.ragePauses = (math.random() < 0.65)
    cfg.blackLungeEnabled = (math.random() < 0.80)
    cfg.duoProblemsEnabled = (math.random() < 0.45)
    cfg.duoProblemsRage = (math.random() < 0.50)

    -- 3. Случайные нёрфы и эффекты
    cfg.nerfCannons = (math.random() < 0.70)
    cfg.nerfWater = (math.random() < 0.65)
    cfg.nerfEyePush = (math.random() < 0.70)
    cfg.shakeEnabled = (math.random() < 0.80)
    cfg.staticNoiseEnabled = (math.random() < 0.85)

    -- 4. Случайные числовые ползунки в адекватных игровых пределах
    cfg.delayFrames = math.random(25, 110)
    cfg.killRadius = math.random(55, 105)
    cfg.baseSlowdown = math.random(0, 35) / 100.0
    cfg.chaseExtraSpeed = math.random(20, 75) / 100.0
    cfg.rageTimeFrames = math.random(15, 75) * 30
    cfg.rageExtraSpeed = math.random(40, 100) / 100.0
    cfg.rageKickSpeedBonus = math.random(5, 25) / 100.0
    cfg.kickStunFrames = math.random(25, 90)
    cfg.kickRagePenaltyFrames = math.random(0, 15) * 30
    cfg.waterSlowdown = math.random(10, 55) / 100.0
    cfg.nerfSlowdownFactor = math.random(0, 85) / 100.0

    cfg.blackModeMinKicks = math.random(2, 7)
    cfg.blackModeMaxKicks = math.random(cfg.blackModeMinKicks, 12)
    cfg.blackCloneSpeed = math.random(35, 115) * 1.0
    cfg.blackLungeSpeed = math.random(30, 115) * 1.0
    cfg.blackLungeCooldown = math.random(45, 180)
    cfg.blackLungeStunFrames = math.random(20, 75)
    cfg.eyeWarningFrames = math.random(20, 55)
    cfg.eyeOpenFrames = math.random(2, 6) * 30
    cfg.hallucinationEscalationSeconds = math.random(10, 35)

    cfg.rainbowSpeed = math.random(35, 110) * 1.0
    cfg.rainbowLungeSpeed = math.random(30, 110) * 1.0
    cfg.rainbowLungeCooldown = math.random(50, 160)
    cfg.rainbowBeamCooldown = math.random(3, 8) * 30
    cfg.rainbowBeamCount = math.random(1, 5)

    cfg.shakeRadius = math.random(300, 1100)
    cfg.staticNoiseRadius = math.random(500, 1500)

    cfg.cloneSkin = math.random(0, 3)
    cfg.cctvBoxEnabled = (math.random() < 0.5)

    -- 5. Мгновенно переключаем текущую фазу клона без сброса его позиции
    isRainbowMode = cfg.rainbowModeEnabled
    isBlackMode = (not isRainbowMode) and cfg.perpetualBlackMode
    isRage = (not isRainbowMode and not isBlackMode) and cfg.perpetualRage

    if isRainbowMode then
        clear_rainbow_beams()
        rainbowBeamTimer = 45
        blackCloneInitialized = false
    elseif isBlackMode then
        clear_rainbow_beams()
        eyeState = "hidden"
        eyeTimer = math.random(60, 140)
        blackCloneInitialized = false
    else
        clear_rainbow_beams()
        blackModeKickThreshold = roll_black_mode_threshold()
        restore_clone_model_to_player()
    end

    if not isBlackMode or not cfg.duoProblemsEnabled then
        cleanup_duo_clone()
    end

    -- Обновляем draft и UI меню (не трогая настройки самого рандомайзера и не перезаписывая файл сохранения)
    for k, v in pairs(cfg) do
        if k ~= "randomModeEnabled" and k ~= "randomModeIntervalSec" then
            draft[k] = v
        end
    end
    selectedPresetName = "Custom"
    if sync_menu_ui ~= nil then
        sync_menu_ui()
    end

    local stageLabel = isRainbowMode and "RAINBOW" or (isBlackMode and "BLACK" or (isRage and "RAGE" or "NORMAL"))
    local src = gGlobalSoundSource or {
        x = 0,
        y = 0,
        z = 0
    }
    if SOUND_GENERAL_BIG_CLOCK ~= nil then
        play_sound(SOUND_GENERAL_BIG_CLOCK, src)
    end
    if djui_popup_create ~= nil then
        djui_popup_create("CHAOS RANDOMIZE! Active Stage: " .. stageLabel, 2)
    end
end
