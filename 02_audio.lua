-- 02_audio.lua: Отдельная музыка для каждой стадии клона (normal, blue, rage, black)
local chaseStream = nil
local currentStageKey = nil
local isChaseMusicPlaying = false
local missingStageFiles = {}
local musicFadeFactor = 0.0
local isMerryGoRoundPlaying = false

function play_death_screamer_sound()
    screamerSoundCooldown = 30 -- Защита от stop_all_sounds() на 1 секунду
    screamerRepeatTimer = 4 -- Второй резкий удар через 4 кадра

    local src = gGlobalSoundSource or { x = 0, y = 0, z = 0 }
    local sounds = {
        SOUND_OBJ_MAD_PIANO_CHOMPING,
        SOUND_OBJ_BOWSER_ROAR,
        SOUND_OBJ_BOWSER_LAUGH,
        SOUND_GENERAL_BOWSER_BOMB_EXPLOSION,
        SOUND_OBJ_KING_BOBOMB_JUMP
    }
    for _, snd in ipairs(sounds) do
        if snd ~= nil then
            play_sound(snd, src)
        end
    end
end

local STAGE_FILES = {
    normal = "normal",
    rage = "rage",
    black = "black",
    rainbow = "rainbow"
}

local function get_current_music_stage()
    if isRainbowMode then
        return "rainbow"
    elseif isBlackMode then
        return "black"
    elseif isRage then
        return "rage"
    else
        return "normal"
    end
end

local function load_stage_stream(stageKey)
    if missingStageFiles[stageKey] or audio_stream_load == nil then
        return nil
    end

    local baseName = STAGE_FILES[stageKey] or "normal"
    -- Поставьте ваше реальное расширение (.ogg или .mp3) на первое место!
    local extensions = { ".ogg", ".mp3", ".wav" }

    -- 1. Если мод запакован и доступен mod_fs_get — тихо проверяем точное расширение без единой ошибки
    if mod_fs_get ~= nil then
        local modFs = mod_fs_get()
        if modFs ~= nil and modFs.get_file ~= nil then
            for _, ext in ipairs(extensions) do
                if modFs:get_file("sound/" .. baseName .. ext) ~= nil then
                    local stream = audio_stream_load(baseName .. ext)
                    if stream ~= nil then
                        audio_stream_set_looping(stream, true)
                        return stream
                    end
                end
            end
        end
    end

    -- 2. Для распакованной папки проверяем по порядку (начиная с .ogg, чтобы не вызывать ошибку на .mp3)
    for _, ext in ipairs(extensions) do
        local stream = audio_stream_load(baseName .. ext)
        if stream ~= nil then
            audio_stream_set_looping(stream, true)
            return stream
        end
    end

    missingStageFiles[stageKey] = true
    return nil
end

function stop_chase_music()
    if chaseStream ~= nil then
        audio_stream_stop(chaseStream)
        isChaseMusicPlaying = false
    end
end

function restart_current_stream()
    if chaseStream ~= nil then
        audio_stream_stop(chaseStream)
        if audio_stream_set_position ~= nil then
            audio_stream_set_position(chaseStream, 0)
        end
        audio_stream_set_looping(chaseStream, true)
        musicFadeFactor = 0.0
        audio_stream_set_volume(chaseStream, 0.0)
        audio_stream_play(chaseStream, true, 0.0)
        isChaseMusicPlaying = true
    end
end

function update_chase_music()
    local merrySeq = SEQ_EVENT_MERRY_GO_ROUND or 0x21

    -- 1. Экран смерти NO SIGNAL -> играет только Merry-Go-Round
    if (noSignalTimer or 0) > 0 or (deathStaticTimer or 0) > 0 then
        stop_chase_music()
        if not isMerryGoRoundPlaying then
            if play_secondary_music ~= nil then
                play_secondary_music(merrySeq, 0, 255, 0)
            elseif set_background_music ~= nil then
                set_background_music(0, merrySeq, 0)
            end
            isMerryGoRoundPlaying = true
        end
        return
    elseif isMerryGoRoundPlaying then
        if stop_secondary_music ~= nil then
            stop_secondary_music(0)
        elseif stop_background_music ~= nil then
            stop_background_music(merrySeq)
        end
        isMerryGoRoundPlaying = false
    end

    if not cfg.musicEnabled or not cfg.cloneEnabled then
        stop_chase_music()
        return
    end

    -- 2. Проверяем, не сменилась ли стадия (normal -> blue -> rage -> black)
    local targetStage = get_current_music_stage()
    if currentStageKey ~= targetStage then
        if chaseStream ~= nil then
            audio_stream_stop(chaseStream)
            audio_stream_destroy(chaseStream)
            chaseStream = nil
            isChaseMusicPlaying = false
        end
        currentStageKey = targetStage
        chaseStream = load_stage_stream(targetStage)
        if chaseStream == nil and targetStage == "rainbow" then
            chaseStream = load_stage_stream("rage")
        end
        musicFadeFactor = 0.0
    end

    -- Если для этой стадии нет файла в папке sound/ — не глушим музыку уровня
    if chaseStream == nil then
        return
    end

    local bgm = get_current_background_music()
    if bgm ~= nil and bgm ~= 0 then
        stop_background_music(bgm)
    end
    if set_background_music ~= nil then
        set_background_music(0, 0, 0)
    end

    -- Плавное нарастание громкости при старте и смене стадии
    local targetFactor = (cloneObj == nil and (spawnWaitTimer or 0) > 0) and 0.15 or 1.0
    if musicFadeFactor < targetFactor then
        musicFadeFactor = math.min(targetFactor, musicFadeFactor + 0.025)
    elseif musicFadeFactor > targetFactor then
        musicFadeFactor = math.max(targetFactor, musicFadeFactor - 0.03)
    end

    audio_stream_set_volume(chaseStream, cfg.musicVolume * musicFadeFactor)

    if not isChaseMusicPlaying then
        audio_stream_play(chaseStream, true, cfg.musicVolume * musicFadeFactor)
        isChaseMusicPlaying = true
    end
end