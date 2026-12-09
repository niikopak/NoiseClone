-- name: Noise Clone (Final + Persistent Save, Ground Pound Buff/Risk, Kick Bridge Path & Presets)
-- description: Точная высота моделей, автосохранение настроек в файл, бафф/риск на удар задом (Ground Pound), плавное продолжение пути из точки отталкивания и пресеты.

-- Укажите здесь точные имена файлов из папки sound/ (поддерживаются .mp3 и .ogg)
local PLAYLIST_FILES = {
    "chase1.mp3"
}

-- 1. Активные настройки (вступают в силу после нажатия «>>> APPLY SETTINGS <<<» и сохраняются в файл)
local cfg = {
    cloneEnabled = true,           -- Включить / выключить самого клона
    canKickClone = true,           -- Разрешить пинать и оглушать клона
    groundPoundBuff = true,        -- Бафф на удар задом (Ground Pound): растущий шанс промаха/неуязвимости клона, но выше отброс и оглушение
    kickStunFrames = 55,           -- Длительность оглушения клона после пинка в кадрах (30 = 1 сек)
    kickRagePenaltyFrames = 150,   -- На сколько кадров сокращается таймер до Rage Mode при пинке (150 = 5 сек)
    rageAllowed = true,            -- Разрешить режим агрессии (Rage Mode)
    perpetualRage = false,         -- Вечный режим агрессии (Rage Mode с первой секунды)
    ragePauses = true,             -- Короткие остановки в режиме агрессии
    nerfTrees = true,              -- Нёрф 1: Ожидание у деревьев и шестов
    nerfCannons = true,            -- Нёрф 2: Ожидание у пушек
    nerfDoorsDialogs = true,       -- Нёрф 3: Пауза при диалогах и проходе в двери
    nerfWater = true,              -- Нёрф 4: Замедление в воде
    musicEnabled = true,           -- Музыка погони
    musicVolume = 1.0,             -- Громкость темы погони (0.0 - 1.0)
    delayFrames = 60,              -- Задержка преследования в кадрах (30 = 1 сек, 60 = 2 сек)
    killRadius = 75,               -- Радиус касания
    chaseRadius = 1200,            -- Дистанция ускорения (синий режим)
    catchupRadius = 450,           -- Дистанция возврата в обычный темп
    baseSlowdown = 0.0,            -- Базовое замедление клона в обычном темпе (0.0 = 100% скорости игрока)
    chaseExtraSpeed = 0.35,        -- Прибавка к скорости в синем режиме (+35%)
    rageTimeFrames = 1350,         -- Время до Rage Mode в кадрах (45 сек * 30 FPS)
    rageExtraSpeed = 0.55,         -- Прибавка к скорости в Rage Mode (+55%)
    waterSlowdown = 0.25           -- Сила замедления в воде (-25%)
}

local selectedPresetName = "Normal"

-- =========================================================================
-- Сохранение и загрузка настроек через встроенное хранилище mod_storage (sm64coopdx)
-- =========================================================================
local function save_settings_to_storage()
    if mod_storage_save == nil then return end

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
        end
    end

    mod_storage_save("selectedPresetName", tostring(selectedPresetName))
end

local function load_settings_from_storage()
    if mod_storage_load == nil then return end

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
        end
    end
end

-- Загружаем сохранённые настройки сразу при запуске мода (до построения меню, чтобы ползунки сразу встали на свои места!)
load_settings_from_storage()

-- 2. Черновик настроек в меню (инициализируется уже из загруженного cfg)
local draft = {}
for k, v in pairs(cfg) do
    draft[k] = v
end

local SOUND_RADIUS = 650           -- Дистанция звука электричества
local RAGE_MIN_HISTORY = 24        -- Минимальный буфер истории в Rage Mode, чтобы бот не прилипал впритык (0.8 сек)
local FIRE_PARTICLES_PER_FRAME = 5 -- Количество частиц огня за кадр
local KICK_RADIUS = 135            -- Радиус срабатывания пинка/удара по клону

-- Атаки Марио, которыми можно пнуть или сбить клона
local KICK_ACTIONS = {
    [ACT_PUNCHING] = true,
    [ACT_MOVE_PUNCHING] = true,
    [ACT_JUMP_KICK] = true,
    [ACT_DIVE] = true,
    [ACT_SLIDE_KICK] = true,
    [ACT_SLIDE_KICK_SLIDE] = true,
    [ACT_GROUND_POUND] = true,
    [ACT_GROUND_POUND_LAND] = true
}

-- Список стандартных моделей из SM64 Coop DX, у которых корень скелета находится в поясе (требуют смещение по Y)
local VANILLA_MODELS = {
    [E_MODEL_MARIO] = true,
    [E_MODEL_LUIGI] = true,
    [E_MODEL_TOAD_PLAYER] = true,
    [E_MODEL_WALUIGI] = true,
    [E_MODEL_WARIO] = true
}

local chaseStream = nil
local loadedTrackIndex = nil
local loadedVersion = nil
local isChaseMusicPlaying = false
local failedTracks = {}
local playedTracks = {}
local lastStreamPos = -1
local stuckPosFrames = 0
local trackPlayFrames = 0
local localTrackIndex = 1
local localTrackVersion = 1

local history = {}
local cloneObj = nil
local savedPalette = {}
local hasSavedPalette = false
local savedModelState = nil
local cloneAppearanceApplied = false
local spawnWaitTimer = cfg.delayFrames
local shockedByClone = false
local isChasing = false
local isRage = (cfg.rageAllowed and cfg.perpetualRage)
local chaseTimer = 0
local speedAccum = 0
local slowAccum = 0
local baseSlowAccum = 0
local ragePauseTimer = 0
local rageNextPauseCooldown = 120
local wasInSafeSpot = false

-- Переменные состояния пинка / оглушения клона и баффа Ground Pound
local kickStunTimer = 0
local kickVelX = 0
local kickVelY = 0
local kickVelZ = 0
local wasStunned = false
local groundPoundMissChance = 0.15 -- Базовый шанс 15% не нанести урон клону при Ground Pound (растёт с каждым использованием)
local gpAttemptedThisAction = false -- Защита от многократной проверки за один прыжок

-- Индексы элементов меню в sm64coopdx (присваиваются по порядку создания: 0, 1, 2, ...)
local nextMenuIndex = 0
local menuIdx = {}

local function reg_menu_idx(key)
    local idx = nextMenuIndex
    nextMenuIndex = nextMenuIndex + 1
    menuIdx[key] = idx
    return idx
end

-- Принудительное обновление визуальных ползунков и галочек в меню sm64coopdx
local function sync_menu_ui()
    if mod_menu_set_slider_value ~= nil then
        if menuIdx.musicVolume ~= nil then mod_menu_set_slider_value(menuIdx.musicVolume, math.floor(draft.musicVolume * 100 + 0.5)) end
        if menuIdx.kickStunFrames ~= nil then mod_menu_set_slider_value(menuIdx.kickStunFrames, draft.kickStunFrames) end
        if menuIdx.kickRagePenaltyFrames ~= nil then mod_menu_set_slider_value(menuIdx.kickRagePenaltyFrames, math.floor(draft.kickRagePenaltyFrames / 30 + 0.5)) end
        if menuIdx.delayFrames ~= nil then mod_menu_set_slider_value(menuIdx.delayFrames, draft.delayFrames) end
        if menuIdx.killRadius ~= nil then mod_menu_set_slider_value(menuIdx.killRadius, draft.killRadius) end
        if menuIdx.baseSlowdown ~= nil then mod_menu_set_slider_value(menuIdx.baseSlowdown, math.floor(draft.baseSlowdown * 100 + 0.5)) end
        if menuIdx.chaseExtraSpeed ~= nil then mod_menu_set_slider_value(menuIdx.chaseExtraSpeed, math.floor(draft.chaseExtraSpeed * 100 + 0.5)) end
        if menuIdx.rageTimeFrames ~= nil then mod_menu_set_slider_value(menuIdx.rageTimeFrames, math.floor(draft.rageTimeFrames / 30 + 0.5)) end
        if menuIdx.rageExtraSpeed ~= nil then mod_menu_set_slider_value(menuIdx.rageExtraSpeed, math.floor(draft.rageExtraSpeed * 100 + 0.5)) end
        if menuIdx.waterSlowdown ~= nil then mod_menu_set_slider_value(menuIdx.waterSlowdown, math.floor(draft.waterSlowdown * 100 + 0.5)) end
    end

    if mod_menu_set_checkbox_value ~= nil then
        if menuIdx.cloneEnabled ~= nil then mod_menu_set_checkbox_value(menuIdx.cloneEnabled, draft.cloneEnabled) end
        if menuIdx.canKickClone ~= nil then mod_menu_set_checkbox_value(menuIdx.canKickClone, draft.canKickClone) end
        if menuIdx.groundPoundBuff ~= nil then mod_menu_set_checkbox_value(menuIdx.groundPoundBuff, draft.groundPoundBuff) end
        if menuIdx.rageAllowed ~= nil then mod_menu_set_checkbox_value(menuIdx.rageAllowed, draft.rageAllowed) end
        if menuIdx.perpetualRage ~= nil then mod_menu_set_checkbox_value(menuIdx.perpetualRage, draft.perpetualRage) end
        if menuIdx.ragePauses ~= nil then mod_menu_set_checkbox_value(menuIdx.ragePauses, draft.ragePauses) end
        if menuIdx.nerfTrees ~= nil then mod_menu_set_checkbox_value(menuIdx.nerfTrees, draft.nerfTrees) end
        if menuIdx.nerfCannons ~= nil then mod_menu_set_checkbox_value(menuIdx.nerfCannons, draft.nerfCannons) end
        if menuIdx.nerfDoorsDialogs ~= nil then mod_menu_set_checkbox_value(menuIdx.nerfDoorsDialogs, draft.nerfDoorsDialogs) end
        if menuIdx.nerfWater ~= nil then mod_menu_set_checkbox_value(menuIdx.nerfWater, draft.nerfWater) end
        if menuIdx.musicEnabled ~= nil then mod_menu_set_checkbox_value(menuIdx.musicEnabled, draft.musicEnabled) end
    end
end

-- Загрузка пресета в черновик и сдвиг всех ползунков/чекбоксов в меню (до нажатия Apply Settings)
local function load_preset_into_draft(presetKey, label)
    selectedPresetName = label

    if presetKey == "easy" then
        draft.cloneEnabled = true
        draft.canKickClone = true
        draft.groundPoundBuff = true
        draft.kickStunFrames = 75        -- 2.5 секунды оглушения
        draft.kickRagePenaltyFrames = 90 -- +3 сек к ярости (если Rage Mode включён вручную)
        draft.rageAllowed = false
        draft.perpetualRage = false
        draft.ragePauses = true
        draft.nerfTrees = true
        draft.nerfCannons = true
        draft.nerfDoorsDialogs = true
        draft.nerfWater = true
        draft.delayFrames = 90           -- 3 секунды форы
        draft.killRadius = 65
        draft.chaseRadius = 1500
        draft.catchupRadius = 500
        draft.baseSlowdown = 0.20        -- На 20% медленнее
        draft.chaseExtraSpeed = 0.15     -- +15% в синем режиме
        draft.rageTimeFrames = 1800
        draft.rageExtraSpeed = 0.35
        draft.waterSlowdown = 0.35       -- -35% в воде
    elseif presetKey == "normal" then
        draft.cloneEnabled = true
        draft.canKickClone = true
        draft.groundPoundBuff = true
        draft.kickStunFrames = 55        -- ~1.8 секунды оглушения
        draft.kickRagePenaltyFrames = 150 -- Сокращает таймер до ярости на 5 секунд при ударе
        draft.rageAllowed = true
        draft.perpetualRage = false
        draft.ragePauses = true
        draft.nerfTrees = true
        draft.nerfCannons = true
        draft.nerfDoorsDialogs = true
        draft.nerfWater = true
        draft.delayFrames = 60           -- 2 секунды
        draft.killRadius = 75
        draft.chaseRadius = 1200
        draft.catchupRadius = 450
        draft.baseSlowdown = 0.0
        draft.chaseExtraSpeed = 0.35
        draft.rageTimeFrames = 1350      -- 45 секунд
        draft.rageExtraSpeed = 0.55
        draft.waterSlowdown = 0.25
    elseif presetKey == "hard" then
        draft.cloneEnabled = true
        draft.canKickClone = true
        draft.groundPoundBuff = true
        draft.kickStunFrames = 40        -- 1.33 секунды оглушения
        draft.kickRagePenaltyFrames = 210 -- Сокращает таймер до ярости на 7 секунд при ударе
        draft.rageAllowed = true
        draft.perpetualRage = false
        draft.ragePauses = true
        draft.nerfTrees = true
        draft.nerfCannons = true
        draft.nerfDoorsDialogs = true
        draft.nerfWater = true
        draft.delayFrames = 40           -- 1.33 сек
        draft.killRadius = 85
        draft.chaseRadius = 900
        draft.catchupRadius = 350
        draft.baseSlowdown = 0.0
        draft.chaseExtraSpeed = 0.50
        draft.rageTimeFrames = 600       -- 20 секунд до ярости
        draft.rageExtraSpeed = 0.75
        draft.waterSlowdown = 0.10
    elseif presetKey == "impossible" then
        draft.cloneEnabled = true
        draft.canKickClone = false       -- На Impossible пинать клона нельзя
        draft.groundPoundBuff = false
        draft.kickStunFrames = 30
        draft.kickRagePenaltyFrames = 300
        draft.rageAllowed = true
        draft.perpetualRage = true
        draft.ragePauses = false
        draft.nerfTrees = false
        draft.nerfCannons = false
        draft.nerfDoorsDialogs = false
        draft.nerfWater = false
        draft.delayFrames = 30           -- 1 секунда
        draft.killRadius = 90
        draft.chaseRadius = 750
        draft.catchupRadius = 300
        draft.baseSlowdown = 0.0
        draft.chaseExtraSpeed = 0.65
        draft.rageTimeFrames = 300
        draft.rageExtraSpeed = 0.85
        draft.waterSlowdown = 0.0
    end

    sync_menu_ui()
    if djui_popup_create ~= nil then
        djui_popup_create("Preset selected: " .. label .. " - Press [APPLY SETTINGS]", 2)
    end
end

-- Определяем смещение по высоте: стандартным персам SM64 нужно +50, кастомным из Character Select — 0
local function get_model_y_offset(m)
    local modelId = obj_get_model_id_extended(m.marioObj)
    if VANILLA_MODELS[modelId] then
        return 50 * m.marioObj.header.gfx.scale.y
    end
    return 0
end

-- Сохраняем оригинальную палитру игрока перед отрисовкой бота
local function capture_player_appearance(m, np)
    if savedModelState == nil and m ~= nil then
        savedModelState = m.marioBodyState.modelState
    end
    if not hasSavedPalette and np ~= nil then
        savedPalette = {}
        for i = 0, PLAYER_PART_MAX - 1 do
            local col = network_player_get_override_palette_color(np, i)
            if col ~= nil then
                savedPalette[i] = { r = col.r, g = col.g, b = col.b }
            elseif network_player_get_palette_color ~= nil then
                local baseCol = network_player_get_palette_color(np, i)
                if baseCol ~= nil then
                    savedPalette[i] = { r = baseCol.r, g = baseCol.g, b = baseCol.b }
                end
            end
        end
        hasSavedPalette = true
    end
end

-- Восстанавливаем нормальный скин игрока (снимаем металл и красную/синюю палитру)
local function restore_player_appearance()
    local m = gMarioStates[0]
    local np = gNetworkPlayers[0]

    if m ~= nil and savedModelState ~= nil then
        m.marioBodyState.modelState = savedModelState
        savedModelState = nil
    end

    if np ~= nil and hasSavedPalette then
        if network_player_reset_override_palette ~= nil then
            network_player_reset_override_palette(np)
        end
        for i = 0, PLAYER_PART_MAX - 1 do
            if savedPalette[i] ~= nil then
                network_player_set_override_palette_color(np, i, savedPalette[i])
            end
        end
        savedPalette = {}
        hasSavedPalette = false
    end

    cloneAppearanceApplied = false
end

-- Выбор следующего трека без повторов до проигрывания всего плейлиста
local function pick_next_track(currentIdx)
    if #PLAYLIST_FILES == 0 then return nil end
    if #PLAYLIST_FILES == 1 then
        playedTracks = { [1] = true }
        return 1
    end

    if currentIdx ~= nil then
        playedTracks[currentIdx] = true
    end

    local unplayed = {}
    for i = 1, #PLAYLIST_FILES do
        if not failedTracks[i] and not playedTracks[i] then
            table.insert(unplayed, i)
        end
    end

    if #unplayed == 0 then
        playedTracks = {}
        for i = 1, #PLAYLIST_FILES do
            if not failedTracks[i] and i ~= currentIdx then
                table.insert(unplayed, i)
            end
        end
        if #unplayed == 0 and currentIdx ~= nil and not failedTracks[currentIdx] then
            playedTracks[currentIdx] = true
            return currentIdx
        end
    end

    if #unplayed > 0 then
        local chosen = unplayed[math.random(1, #unplayed)]
        playedTracks[chosen] = true
        return chosen
    end

    return 1
end

local function get_active_track_info()
    if gGlobalSyncTable ~= nil and gGlobalSyncTable.chaseTrackIndex ~= nil then
        return gGlobalSyncTable.chaseTrackIndex, (gGlobalSyncTable.chaseTrackVersion or 1)
    end
    return localTrackIndex, localTrackVersion
end

local function set_active_track_info(idx, ver)
    localTrackIndex = idx
    localTrackVersion = ver
    if gGlobalSyncTable ~= nil then
        gGlobalSyncTable.chaseTrackIndex = idx
        gGlobalSyncTable.chaseTrackVersion = ver
    end
end

local function advance_playlist_track()
    local cur, ver = get_active_track_info()
    local nextIdx = pick_next_track(cur)
    set_active_track_info(nextIdx, ver + 1)
end

local function init_server_playlist()
    if #PLAYLIST_FILES == 0 then return end
    if network_is_server() or gGlobalSyncTable == nil or gGlobalSyncTable.chaseTrackIndex == nil then
        math.randomseed(get_time())
        local first = pick_next_track(nil)
        set_active_track_info(first, 1)
    end
end

hook_event(HOOK_ON_SYNC_VALID, init_server_playlist)

local function ensure_chase_music_loaded()
    if #PLAYLIST_FILES == 0 then return end

    if gGlobalSyncTable == nil or gGlobalSyncTable.chaseTrackIndex == nil then
        init_server_playlist()
    end

    local idx, ver = get_active_track_info()
    if idx < 1 or idx > #PLAYLIST_FILES then idx = 1 end

    if loadedTrackIndex ~= idx or loadedVersion ~= ver then
        if chaseStream ~= nil then
            audio_stream_stop(chaseStream)
            audio_stream_destroy(chaseStream)
            chaseStream = nil
            isChaseMusicPlaying = false
        end

        if failedTracks[idx] then return end

        local fileName = PLAYLIST_FILES[idx]
        chaseStream = audio_stream_load(fileName)
        if chaseStream ~= nil then
            audio_stream_set_looping(chaseStream, false)
            audio_stream_set_volume(chaseStream, cfg.musicVolume)
            loadedTrackIndex = idx
            loadedVersion = ver
            isChaseMusicPlaying = false
            lastStreamPos = -1
            stuckPosFrames = 0
            trackPlayFrames = 0
        else
            failedTracks[idx] = true
            advance_playlist_track()
        end
    end
end

local function stop_chase_music()
    if chaseStream ~= nil then
        audio_stream_stop(chaseStream)
        isChaseMusicPlaying = false
    end
end

local function restart_current_stream()
    if chaseStream ~= nil then
        audio_stream_stop(chaseStream)
        if audio_stream_set_position ~= nil then
            audio_stream_set_position(chaseStream, 0)
        end
        audio_stream_set_looping(chaseStream, false)
        audio_stream_set_volume(chaseStream, cfg.musicVolume)
        audio_stream_play(chaseStream, true, cfg.musicVolume)
        isChaseMusicPlaying = true
        lastStreamPos = -1
        stuckPosFrames = 0
        trackPlayFrames = 0
    end
end

local function update_chase_music()
    if not cfg.musicEnabled or not cfg.cloneEnabled then
        stop_chase_music()
        return
    end

    ensure_chase_music_loaded()

    local bgm = get_current_background_music()
    if bgm ~= nil and bgm ~= 0 then
        stop_background_music(bgm)
    end
    if set_background_music ~= nil then
        set_background_music(0, 0, 0)
    end

    if chaseStream == nil then return end

    audio_stream_set_volume(chaseStream, cfg.musicVolume)

    if not isChaseMusicPlaying then
        restart_current_stream()
        return
    end

    trackPlayFrames = trackPlayFrames + 1

    if trackPlayFrames > 30 and audio_stream_get_position ~= nil then
        local pos = audio_stream_get_position(chaseStream)
        local finished = false

        if audio_stream_get_length ~= nil then
            local len = audio_stream_get_length(chaseStream)
            if len ~= nil and len > 0.5 and pos >= (len - 0.15) then
                finished = true
            end
        end

        if not finished then
            if lastStreamPos > 0.5 and (math.abs(pos - lastStreamPos) < 0.001 or pos < lastStreamPos - 0.5) then
                stuckPosFrames = stuckPosFrames + 1
            else
                stuckPosFrames = 0
            end
            if stuckPosFrames >= 10 then
                finished = true
            end
        end

        lastStreamPos = pos

        if finished then
            local playableCount = 0
            for i = 1, #PLAYLIST_FILES do
                if not failedTracks[i] then
                    playableCount = playableCount + 1
                end
            end

            if playableCount <= 1 then
                restart_current_stream()
            else
                isChaseMusicPlaying = false
                advance_playlist_track()
            end
        end
    end
end

-- Поведение частиц огня
local function bhv_white_fire_init(obj)
    obj.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj.oVelX = (math.random() - 0.5) * 4.0
    obj.oVelY = math.random(7, 14)
    obj.oVelZ = (math.random() - 0.5) * 4.0
    obj.oOpacity = 230
    obj_scale(obj, math.random(90, 140) / 100.0)
end

local function bhv_white_fire_loop(obj)
    obj.oPosX = obj.oPosX + obj.oVelX
    obj.oPosY = obj.oPosY + obj.oVelY
    obj.oPosZ = obj.oPosZ + obj.oVelZ

    obj.oVelX = obj.oVelX * 0.9
    obj.oVelZ = obj.oVelZ * 0.9

    local life = 1.0 - (obj.oTimer / 12.0)
    if life <= 0.05 then
        obj_mark_for_deletion(obj)
        return
    end
    obj_scale(obj, life * 1.1)
end

local id_bhvWhiteFire = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, false, bhv_white_fire_init, bhv_white_fire_loop)

-- Электрические дуги в Rage Mode
local function bhv_rage_lightning_init(obj)
    obj.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj.oVelX = (math.random() - 0.5) * 18.0
    obj.oVelY = (math.random() - 0.5) * 18.0
    obj.oVelZ = (math.random() - 0.5) * 18.0
    obj_scale(obj, math.random(70, 130) / 100.0)
end

local function bhv_rage_lightning_loop(obj)
    obj.oPosX = obj.oPosX + obj.oVelX + (math.random() - 0.5) * 14.0
    obj.oPosY = obj.oPosY + obj.oVelY + (math.random() - 0.5) * 14.0
    obj.oPosZ = obj.oPosZ + obj.oVelZ + (math.random() - 0.5) * 14.0

    if obj.oTimer > 6 then
        obj_mark_for_deletion(obj)
    end
end

local id_bhvRageLightning = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, false, bhv_rage_lightning_init, bhv_rage_lightning_loop)

-- Расширяющееся кольцо электрического импульса в Rage Mode
local function bhv_electric_pulse_init(obj)
    obj.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj_scale(obj, 0.75)
end

local function bhv_electric_pulse_loop(obj)
    local angle = obj.oMoveAngleYaw
    local speed = 15.0 + obj.oTimer * 1.6
    obj.oPosX = obj.oPosX + sins(angle) * speed
    obj.oPosZ = obj.oPosZ + coss(angle) * speed
    obj.oPosY = obj.oPosY + math.sin(obj.oTimer * 1.5) * 3.0

    local life = 1.0 - (obj.oTimer / 14.0)
    if life <= 0.05 then
        obj_mark_for_deletion(obj)
        return
    end
    obj_scale(obj, life * 0.9)
end

local id_bhvElectricPulse = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, false, bhv_electric_pulse_init, bhv_electric_pulse_loop)

local function spawn_electric_pulse_ring(x, y, z)
    local points = 14
    for i = 0, points - 1 do
        local yaw = (i * 65536) // points
        local p = spawn_non_sync_object(id_bhvElectricPulse, E_MODEL_WHITE_PARTICLE, x, y + 45, z, nil)
        if p ~= nil then
            p.oMoveAngleYaw = yaw
        end
    end
end

local function spawn_white_fire_aura(x, y, z)
    for i = 1, FIRE_PARTICLES_PER_FRAME do
        local ox = x + math.random(-35, 35)
        local oy = y + math.random(0, 115)
        local oz = z + math.random(-35, 35)

        local model
        if isRage then
            model = E_MODEL_RED_FLAME
        elseif isChasing then
            model = E_MODEL_BLUE_FLAME
        else
            model = (i % 2 == 0) and E_MODEL_WHITE_PARTICLE or E_MODEL_WHITE_PUFF
        end

        spawn_non_sync_object(id_bhvWhiteFire, model, ox, oy, oz, nil)
    end

    if isRage then
        for i = 1, 4 do
            local lx = x + math.random(-50, 50)
            local ly = y + math.random(5, 130)
            local lz = z + math.random(-50, 50)
            local lModel = (i % 2 == 0) and E_MODEL_SPARKLES_ANIMATION or E_MODEL_WHITE_PARTICLE
            spawn_non_sync_object(id_bhvRageLightning, lModel, lx, ly, lz, nil)
        end

        if chaseTimer % 10 == 0 then
            spawn_electric_pulse_ring(x, y, z)
        end
    end
end

-- Построение плавного маршрута-мостика от точки anchor до текущей позиции игрока (как в нёрфе с пушкой и деревом)
local function build_bridge_to_player(anchor, m, gfx, animInfo, yOffset, playerOnGround, playerInWater)
    local dx = m.pos.x - anchor.x
    local dy = m.pos.y - anchor.y
    local dz = m.pos.z - anchor.z
    local gapDist = math.sqrt(dx * dx + dy * dy + dz * dz)
    local bridgeSteps = math.max(cfg.delayFrames, math.floor(gapDist / 22.0))

    for s = 1, bridgeSteps do
        local t = s / bridgeSteps
        table.insert(history, {
            x = anchor.x + dx * t,
            y = anchor.y + dy * t,
            z = anchor.z + dz * t,
            yOffset = yOffset,
            onGround = playerOnGround,
            inWater = playerInWater,
            isSleeping = false,
            yaw = m.faceAngle.y,
            pitch = 0,
            roll = 0,
            curAnim = animInfo.curAnim,
            animFrame = animInfo.animFrame,
            animAccel = animInfo.animAccel,
            scaleX = gfx.scale.x,
            scaleY = gfx.scale.y,
            scaleZ = gfx.scale.z
        })
    end
end

local function reset_clone()
    restore_player_appearance()
    history = {}
    spawnWaitTimer = cfg.delayFrames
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
    kickStunTimer = 0
    kickVelX = 0
    kickVelY = 0
    kickVelZ = 0
    wasStunned = false
    groundPoundMissChance = 0.15 -- Сбрасываем накопленный шанс промаха при респавне клона
    gpAttemptedThisAction = false
    if cloneObj ~= nil then
        obj_mark_for_deletion(cloneObj)
        cloneObj = nil
    end
end

-- Применение всех настроек из черновика меню в активную конфигурацию и сохранение в файл
local function apply_draft_settings()
    for k, v in pairs(draft) do
        cfg[k] = v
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
        reset_clone()
    end

    save_settings_to_storage()
    sync_menu_ui()

    if djui_popup_create ~= nil then
        djui_popup_create("Noise Clone: Settings Saved & Applied (" .. selectedPresetName .. ")", 2)
    end
end

-- Раздельный нёрф 3: диалоги, таблички и проход в двери
local function is_non_reset_cutscene(m)
    local act = m.action
    if act == ACT_READING_NPC_DIALOG
        or act == ACT_READING_SIGN
        or act == ACT_READING_AUTOMATIC_DIALOG
        or act == ACT_WAITING_FOR_DIALOG
        or act == ACT_PULLING_DOOR
        or act == ACT_PUSHING_DOOR
        or act == ACT_UNLOCKING_KEY_DOOR
        or act == ACT_UNLOCKING_STAR_DOOR
        or act == ACT_ENTERING_STAR_DOOR
        or act == ACT_WARP_DOOR_SPAWN then
        return true
    end
    return false
end

-- Раздельные нёрфы 1 и 2: деревья/шесты (nerfTrees) и пушки (nerfCannons)
local function is_player_in_safe_spot(m)
    local act = m.action

    if cfg.nerfCannons then
        if act == ACT_IN_CANNON or act == ACT_SHOT_FROM_CANNON then
            return true
        end
    end

    if cfg.nerfTrees then
        if (act & ACT_FLAG_ON_POLE) ~= 0 then
            return true
        end
        if act == ACT_GRAB_POLE_SLOW or act == ACT_GRAB_POLE_FAST
            or act == ACT_CLIMBING_POLE or act == ACT_HOLDING_POLE
            or act == ACT_TOP_OF_POLE_TRANSITION or act == ACT_TOP_OF_POLE
            or act == ACT_TOP_OF_POLE_JUMP then
            return true
        end
    end

    return false
end

local function is_player_standing(m)
    if is_player_in_safe_spot(m) then
        return false
    end
    local onGround = (m.pos.y <= m.floorHeight + 5)
    local speedXZ = math.sqrt(m.vel.x * m.vel.x + m.vel.z * m.vel.z)
    return onGround and speedXZ < 1.0 and math.abs(m.vel.y) < 1.0 and m.forwardVel < 1.0
end

-- Проверка: пнул ли игрок клона
-- Возвращает: "hit" (попал), "gp_miss" (бафф Ground Pound сработал в сторону промаха), "none" (не бил)
local function try_kick_clone(m, past, gfx)
    local isGroundPound = (m.action == ACT_GROUND_POUND or m.action == ACT_GROUND_POUND_LAND)
    if not isGroundPound then
        gpAttemptedThisAction = false
    end

    if not cfg.canKickClone or kickStunTimer > 0 or past == nil or cloneObj == nil then
        return "none"
    end

    if KICK_ACTIONS[m.action] then
        local dx = past.x - m.pos.x
        local dy = past.y - m.pos.y
        local dz = past.z - m.pos.z
        local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

        -- У Ground Pound увеличенный радиус ударной волны при включённом баффе
        local effectiveRadius = (isGroundPound and cfg.groundPoundBuff) and (KICK_RADIUS + 40) or KICK_RADIUS

        if dist < effectiveRadius then
            -- Логика баффа/риска при ударе с воздуха вниз задом (Ground Pound)
            if isGroundPound and cfg.groundPoundBuff then
                if not gpAttemptedThisAction then
                    gpAttemptedThisAction = true
                    local roll = math.random()
                    local currentMissChance = groundPoundMissChance

                    -- С каждым ударом задом шанс не нанести урон клону растёт (+15%, вплоть до 90%)
                    groundPoundMissChance = math.min(0.90, groundPoundMissChance + 0.15)

                    if roll < currentMissChance then
                        play_sound(SOUND_ACTION_SPIN, cloneObj.header.gfx.cameraToObject)
                        if djui_popup_create ~= nil then
                            djui_popup_create(string.format("Ground Pound: No Damage! (Next Miss Chance: %d%%)", math.floor(groundPoundMissChance * 100)), 1)
                        end
                        return "gp_miss"
                    else
                        if djui_popup_create ~= nil then
                            djui_popup_create(string.format("Ground Pound: CRITICAL STUN! (Next Miss Chance: %d%%)", math.floor(groundPoundMissChance * 100)), 1)
                        end
                    end
                else
                    return "gp_miss"
                end
            end

            -- Бафф при успешном Ground Pound: +45% к длительности оглушения и сильнее отброс
            local stunMult = (isGroundPound and cfg.groundPoundBuff) and 1.45 or 1.0
            local knockSpeed = (isGroundPound and cfg.groundPoundBuff) and 68.0 or 48.0

            kickStunTimer = math.floor(cfg.kickStunFrames * stunMult)
            kickVelX = sins(m.faceAngle.y) * knockSpeed
            kickVelZ = coss(m.faceAngle.y) * knockSpeed
            kickVelY = (isGroundPound and cfg.groundPoundBuff) and 34.0 or 26.0

            -- Небольшой отскок игрока при ударе
            if m.action == ACT_DIVE or m.action == ACT_SLIDE_KICK then
                m.forwardVel = -12.0
            end

            -- Оставляем в истории только саму точку клона (он полетит с неё, а после приземления от неё построится новый маршрут, как с пушкой/деревом)
            history = { {
                x = past.x,
                y = past.y,
                z = past.z,
                yOffset = past.yOffset,
                onGround = past.onGround,
                inWater = past.inWater,
                isSleeping = false,
                yaw = past.yaw,
                pitch = 0,
                roll = 0,
                curAnim = past.curAnim,
                animFrame = past.animFrame,
                animAccel = 0,
                scaleX = past.scaleX,
                scaleY = past.scaleY,
                scaleZ = past.scaleZ
            } }

            play_sound(SOUND_ACTION_HIT, cloneObj.header.gfx.cameraToObject)
            spawn_electric_pulse_ring(past.x, past.y, past.z)

            -- Если клон может переходить в Rage Mode, удар злит его и сокращает оставшееся время до ярости
            if cfg.rageAllowed and not isRage and cfg.kickRagePenaltyFrames > 0 then
                chaseTimer = chaseTimer + cfg.kickRagePenaltyFrames
                if chaseTimer >= cfg.rageTimeFrames then
                    isRage = true
                    spawn_electric_pulse_ring(past.x, past.y, past.z)
                    if gfx ~= nil then
                        play_sound(SOUND_OBJ_BOWSER_LAUGH, gfx.cameraToObject)
                    end
                end
            end

            return "hit"
        end
    end

    return "none"
end

local function mario_update(m)
    if m.playerIndex ~= 0 then return end

    restore_player_appearance()

    if not cfg.cloneEnabled then
        if cloneObj ~= nil then
            reset_clone()
        end
        return
    end

    if not cfg.rageAllowed then
        isRage = false
        chaseTimer = 0
    elseif cfg.perpetualRage then
        isRage = true
    end

    m.marioObj.hookRender = 1

    if shockedByClone
        or m.action == ACT_SHOCKED
        or m.action == ACT_WATER_SHOCKED
        or m.action == ACT_ELECTROCUTION then
        reset_clone()
        return
    end

    if m.health <= 0xFF then
        reset_clone()
        return
    end

    local inDialogOrDoor = cfg.nerfDoorsDialogs and is_non_reset_cutscene(m)
    local actionGroup = (m.action & ACT_GROUP_MASK)
    if actionGroup == ACT_GROUP_CUTSCENE and not inDialogOrDoor then
        reset_clone()
        return
    end

    local gfx = m.marioObj.header.gfx
    local animInfo = gfx.animInfo
    local standing = is_player_standing(m)
    local inSafeSpot = is_player_in_safe_spot(m)
    local playerOnGround = (m.pos.y <= m.floorHeight + 5) and not inSafeSpot
    local playerInWater = ((m.action & ACT_FLAG_SWIMMING) ~= 0) or ((m.action & ACT_FLAG_METAL_WATER) ~= 0) or (m.pos.y < m.waterLevel - 20)
    local isSleeping = (m.action == ACT_SLEEPING or m.action == ACT_START_SLEEPING or m.action == ACT_SHIVERING)
    local yOffset = get_model_y_offset(m)

    -- Запись истории движения:
    -- 1) Пока клон оглушён от пинка (kickStunTimer > 0), удерживаем только точку приземления клона (history[1]).
    -- 2) Как только оглушение закончилось (wasStunned and kickStunTimer == 0), строим плавный путь-мостик от места падения клона до игрока.
    if kickStunTimer > 0 then
        while #history > 1 do
            table.remove(history)
        end
    elseif inSafeSpot then
        while #history > 1 and not history[#history].onGround do
            table.remove(history)
        end
    else
        if (wasInSafeSpot or wasStunned) and #history > 0 then
            build_bridge_to_player(history[#history], m, gfx, animInfo, yOffset, playerOnGround, playerInWater)
        elseif #history == 0 or not standing then
            table.insert(history, {
                x = m.pos.x,
                y = m.pos.y,
                z = m.pos.z,
                yOffset = yOffset,
                onGround = playerOnGround,
                inWater = playerInWater,
                isSleeping = isSleeping,
                yaw = m.faceAngle.y,
                pitch = m.faceAngle.x,
                roll = m.faceAngle.z,
                curAnim = animInfo.curAnim,
                animFrame = animInfo.animFrame,
                animAccel = animInfo.animAccel,
                scaleX = gfx.scale.x,
                scaleY = gfx.scale.y,
                scaleZ = gfx.scale.z
            })
        end
    end

    wasInSafeSpot = inSafeSpot
    wasStunned = (kickStunTimer > 0)

    local past = nil
    local canDamage = false
    local botOnGround = (history[1] ~= nil and history[1].onGround)
    local botInWater = (history[1] ~= nil and history[1].inWater)

    if isRage and cfg.ragePauses and not inSafeSpot and not inDialogOrDoor and spawnWaitTimer <= 0 and kickStunTimer <= 0 then
        if ragePauseTimer > 0 then
            ragePauseTimer = ragePauseTimer - 1
        else
            rageNextPauseCooldown = rageNextPauseCooldown - 1
            if rageNextPauseCooldown <= 0 then
                ragePauseTimer = math.random(22, 42)
                rageNextPauseCooldown = math.random(135, 225)
            end
        end
    else
        ragePauseTimer = 0
    end

    if kickStunTimer > 0 then
        -- Состояние полёта и оглушения после пинка: клон отлетает и приземляется в конкретную точку
        kickStunTimer = kickStunTimer - 1
        canDamage = false
        past = history[1]
        if past ~= nil then
            past.x = past.x + kickVelX
            past.y = past.y + kickVelY
            past.z = past.z + kickVelZ

            kickVelX = kickVelX * 0.85
            kickVelZ = kickVelZ * 0.85
            kickVelY = math.max(kickVelY - 2.5, -35.0)

            -- Проверка пола, чтобы клон остался на поверхности точки падения
            local floorH = find_floor_height(past.x, past.y + 60, past.z)
            if floorH ~= nil and floorH > -11000 and past.y <= floorH then
                past.y = floorH
                kickVelY = 0
                past.onGround = true
            else
                past.onGround = false
            end

            -- Плавно выравниваем углы к концу оглушения, чтобы он встал на ноги в точке падения
            if kickStunTimer > 12 then
                past.yaw = past.yaw + 4096
            else
                past.pitch = 0
                past.roll = 0
            end
            past.animAccel = 0
        end
    elseif spawnWaitTimer > 0 then
        if not standing and not inSafeSpot and not inDialogOrDoor then
            spawnWaitTimer = spawnWaitTimer - 1
        end
        past = history[1]
        canDamage = false
    elseif inDialogOrDoor then
        canDamage = false
        past = history[1]
        if past ~= nil then
            past.animAccel = 0
        end
    elseif inSafeSpot then
        canDamage = false
        if #history > 1 then
            past = table.remove(history, 1)
        else
            past = history[1]
            if past ~= nil then
                past.pitch = 0
                past.roll = 0
                past.animAccel = 0
            end
        end
    elseif isRage and cfg.ragePauses and ragePauseTimer > 0 then
        canDamage = true
        past = history[1]
        if past ~= nil then
            past.animAccel = 0
        end
    elseif not isRage and standing and botOnGround then
        canDamage = true
        past = history[1]
        if past ~= nil then
            past.curAnim = animInfo.curAnim
            past.animFrame = animInfo.animFrame
            past.animAccel = animInfo.animAccel
            past.isSleeping = isSleeping
        end
    else
        canDamage = true
        local steps = 1

        if isRage then
            if #history > RAGE_MIN_HISTORY then
                speedAccum = speedAccum + cfg.rageExtraSpeed
                if speedAccum >= 1.0 then
                    steps = 2
                    speedAccum = speedAccum - 1.0
                end
            else
                speedAccum = 0
            end
        elseif isChasing and #history > 12 then
            speedAccum = speedAccum + cfg.chaseExtraSpeed
            if speedAccum >= 1.0 then
                steps = 2
                speedAccum = speedAccum - 1.0
            end
        elseif not isChasing and not standing and #history < cfg.delayFrames then
            speedAccum = speedAccum + 0.25
            if speedAccum >= 1.0 then
                steps = 0
                speedAccum = speedAccum - 1.0
            end
        else
            speedAccum = 0
        end

        if not isRage and not isChasing and steps > 0 and cfg.baseSlowdown > 0 then
            baseSlowAccum = baseSlowAccum + cfg.baseSlowdown
            if baseSlowAccum >= 1.0 then
                steps = steps - 1
                baseSlowAccum = baseSlowAccum - 1.0
            end
        else
            baseSlowAccum = 0
        end

        if cfg.nerfWater and botInWater and steps > 0 and cfg.waterSlowdown > 0 then
            slowAccum = slowAccum + cfg.waterSlowdown
            if slowAccum >= 1.0 then
                steps = steps - 1
                slowAccum = slowAccum - 1.0
            end
        else
            slowAccum = 0
        end

        for i = 1, steps do
            if #history > 1 then
                past = table.remove(history, 1)
            end
        end
        if past == nil then past = history[1] end
    end

    if past == nil then return end

    local currentOffset = past.isSleeping and 0 or (past.yOffset or 0)
    local posY = past.y + currentOffset

    if cloneObj == nil or cloneObj.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        cloneObj = spawn_non_sync_object(
            id_bhvStaticObject,
            E_MODEL_MARIO,
            past.x, posY, past.z,
            nil
        )
    end

    if cloneObj ~= nil then
        cloneObj.hookRender = 1

        obj_set_model_extended(cloneObj, obj_get_model_id_extended(m.marioObj))
        cloneObj.globalPlayerIndex = gNetworkPlayers[0].globalIndex

        cloneObj.oPosX = past.x
        cloneObj.oPosY = posY
        cloneObj.oPosZ = past.z
        cloneObj.oFaceAngleYaw = past.yaw
        cloneObj.oFaceAnglePitch = past.pitch
        cloneObj.oFaceAngleRoll = past.roll

        local cGfx = cloneObj.header.gfx
        vec3f_set(cGfx.pos, past.x, posY, past.z)
        vec3s_set(cGfx.angle, past.pitch, past.yaw, past.roll)
        vec3f_set(cGfx.scale, past.scaleX, past.scaleY, past.scaleZ)

        if past.curAnim ~= nil then
            cGfx.animInfo.curAnim = past.curAnim
            cGfx.animInfo.animFrame = past.animFrame
            cGfx.animInfo.animAccel = past.animAccel
        end

        cloneObj.oOpacity = (kickStunTimer > 0) and math.random(70, 110) or math.random(120, 165)

        spawn_white_fire_aura(past.x, past.y, past.z)

        -- Проверяем пинок ДО проверки урона по игроку!
        if spawnWaitTimer <= 0 then
            local kickResult = try_kick_clone(m, past, gfx)
            if kickResult == "hit" then
                canDamage = false
                wasStunned = true
            end
        end

        local dx = m.pos.x - past.x
        local dy = m.pos.y - past.y
        local dz = m.pos.z - past.z
        local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

        if canDamage and kickStunTimer <= 0 then
            if cfg.rageAllowed and not standing and not inSafeSpot and not inDialogOrDoor then
                chaseTimer = chaseTimer + 1
            end

            if cfg.rageAllowed and not isRage and (cfg.perpetualRage or chaseTimer >= cfg.rageTimeFrames) then
                isRage = true
                spawn_electric_pulse_ring(past.x, past.y, past.z)
                play_sound(SOUND_OBJ_BOWSER_LAUGH, gfx.cameraToObject)
            end

            if not isRage then
                if dist > cfg.chaseRadius then
                    isChasing = true
                elseif dist < cfg.catchupRadius then
                    isChasing = false
                end
            end

            if isRage or dist < SOUND_RADIUS then
                play_sound(SOUND_MOVING_SHOCKED, cGfx.cameraToObject)
            end

            if dist < cfg.killRadius then
                shockedByClone = true
                m.hurtCounter = 32
                set_mario_action(m, ACT_SHOCKED, 0)
                play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
                reset_clone()
            end
        end
    end
end

local function on_object_render(obj)
    local m = gMarioStates[0]
    local np = gNetworkPlayers[0]

    if cloneObj ~= nil and obj == cloneObj then
        capture_player_appearance(m, np)
        m.marioBodyState.modelState = (m.marioBodyState.modelState | MODEL_STATE_METAL)

        local targetColor
        if isRage then
            targetColor = { r = 255, g = 35, b = 35 }
        elseif isChasing then
            targetColor = { r = 40, g = 140, b = 255 }
        else
            targetColor = { r = 255, g = 255, b = 255 }
        end

        for i = 0, PLAYER_PART_MAX - 1 do
            network_player_set_override_palette_color(np, i, targetColor)
        end
        cloneAppearanceApplied = true
    elseif cloneAppearanceApplied or obj == m.marioObj then
        restore_player_appearance()
    end
end

local function on_frame_end()
    restore_player_appearance()
    update_chase_music()
end

hook_event(HOOK_MARIO_UPDATE, mario_update)
hook_event(HOOK_ON_OBJECT_RENDER, on_object_render)
hook_event(HOOK_UPDATE, on_frame_end)
hook_event(HOOK_ON_WARP, reset_clone)
hook_event(HOOK_ON_LEVEL_INIT, reset_clone)

-- =========================================================================
-- Встроенное меню настроек мода (Пауза -> Mods -> Noise Clone)
-- Порядок регистрации строго учитывается через reg_menu_idx (0, 1, 2, ...),
-- так как hook_mod_menu_* в sm64coopdx не возвращает индекс элемента!
-- =========================================================================

-- 1. Кнопки пресетов (меняют значения ползунков и галочек в меню)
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

    reg_menu_idx("applyTop")
    hook_mod_menu_button(">>> APPLY SETTINGS <<<", function()
        apply_draft_settings()
    end)
end

-- 2. Переключатели режимов и раздельных нёрфов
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

    reg_menu_idx("groundPoundBuff")
    hook_mod_menu_checkbox("Ground Pound Buff (Rising Miss Chance)", draft.groundPoundBuff, function(_, val)
        draft.groundPoundBuff = val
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

    reg_menu_idx("musicEnabled")
    hook_mod_menu_checkbox("Chase Music", draft.musicEnabled, function(_, val)
        draft.musicEnabled = val
    end)
end

-- 3. Ползунки тонкой настройки
if hook_mod_menu_slider ~= nil then
    reg_menu_idx("musicVolume")
    hook_mod_menu_slider("Music Volume (%)", math.floor(draft.musicVolume * 100), 0, 100, function(_, val)
        draft.musicVolume = val / 100.0
    end)

    reg_menu_idx("kickStunFrames")
    hook_mod_menu_slider("Kick Stun Duration (Frames, 30=1s)", draft.kickStunFrames, 15, 180, function(_, val)
        draft.kickStunFrames = val
        selectedPresetName = "Custom"
    end)

    reg_menu_idx("kickRagePenaltyFrames")
    hook_mod_menu_slider("Kick Rage Timer Reduction (Seconds)", math.floor(draft.kickRagePenaltyFrames / 30), 0, 30, function(_, val)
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
end

-- 4. Кнопки применения и действий снизу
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
end
