-- 02_audio.lua: Музыка стадий погони (chase_<режим>.ogg) и тихая тема меню (/nc)
local chaseStream = nil
local currentStageKey = nil
local isChaseMusicPlaying = false
local missingStageFiles = {}
local musicFadeFactor = 0.0
local isMerryGoRoundPlaying = false

local menuStream = nil
local isMenuMusicPlaying = false
local menuMusicMissing = false
local menuMusicFade = 0.0

local STAGE_FILES = {
    normal = "chase_normal.ogg",
    rage = "chase_rage.ogg",
    black = "chase_black.ogg",
    rainbow = "chase_rainbow.ogg",
    only = "chase_only.ogg"
}

local MENU_MUSIC_FILE = "menu_theme.ogg"

function play_death_screamer_sound()
    screamerSoundCooldown = 30
    screamerRepeatTimer = 4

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

local function load_ogg_stream(fileName)
    if audio_stream_load == nil then
        return nil
    end

    -- Вызываем audio_stream_load напрямую (sm64coopdx сам ищет файл в sound/)
    local ok, stream = pcall(audio_stream_load, fileName)
    if ok and stream ~= nil then
        if audio_stream_set_looping ~= nil then
            audio_stream_set_looping(stream, true)
        end
        return stream
    end
    return nil
end

local function get_current_music_stage()
    if cfg.singleTrackMusic then
        return "only"
    end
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
    if missingStageFiles[stageKey] then
        return nil
    end

    local fileName = STAGE_FILES[stageKey] or "chase_normal.ogg"
    local stream = load_ogg_stream(fileName)
    if stream ~= nil then
        return stream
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

function stop_menu_music()
    if menuStream ~= nil and isMenuMusicPlaying then
        audio_stream_stop(menuStream)
        isMenuMusicPlaying = false
    end
    menuMusicFade = 0.0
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

local wasMenuMutingSounds = false

local function update_menu_theme_music()
    local isPaused = (is_game_paused ~= nil and is_game_paused())
    local wantMenuMusic = (isNcMenuOpen == true) and (not isPaused)

    if wantMenuMusic then
        -- Глушим музыку погони сразу при открытии меню
        stop_chase_music()

        if not wasMenuMutingSounds then
            if stop_all_sounds ~= nil then
                stop_all_sounds()
            end
            wasMenuMutingSounds = true
        end

        if not menuMusicMissing and menuStream == nil then
            menuStream = load_ogg_stream(MENU_MUSIC_FILE)
            if menuStream == nil then
                menuMusicMissing = true
            end
        end
    elseif wasMenuMutingSounds then
        wasMenuMutingSounds = false
        if stop_secondary_music ~= nil then
            stop_secondary_music(20)
        end
    end

    -- Громкость темы меню (играет тихо даже при выключенном клоне и выключенной музыке погони)
    local baseVol = (cfg.musicVolume ~= nil and cfg.musicVolume > 0) and cfg.musicVolume or 0.7
    local targetVol = wantMenuMusic and (baseVol * 0.25) or 0.0

    menuMusicFade = menuMusicFade + (targetVol - menuMusicFade) * 0.14

    if menuStream ~= nil and (wantMenuMusic or menuMusicFade > 0.005) then
        local bgm = get_current_background_music()
        if bgm ~= nil and bgm ~= 0 then
            stop_background_music(bgm)
        end
        if set_background_music ~= nil then
            set_background_music(0, 0, 0)
        end
        if play_secondary_music ~= nil then
            play_secondary_music(0, 0, 0, 20)
        end

        audio_stream_set_volume(menuStream, menuMusicFade)
        if not isMenuMusicPlaying then
            audio_stream_play(menuStream, true, menuMusicFade)
            isMenuMusicPlaying = true
        end
    else
        if isMenuMusicPlaying then
            stop_menu_music()
        end
    end

    return wantMenuMusic
end

function update_chase_music()
    local merrySeq = SEQ_EVENT_MERRY_GO_ROUND or 0x21

    -- 1. Экран смерти NO SIGNAL -> играет только Merry-Go-Round
    if (noSignalTimer or 0) > 0 or (deathStaticTimer or 0) > 0 then
        stop_chase_music()
        stop_menu_music()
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

    -- 2. Если открыто меню настроек (/nc) -> глушим погоню и включаем тихую тему меню
    local menuActive = update_menu_theme_music()
    if menuActive then
        stop_chase_music()
        return
    end

    if not cfg.musicEnabled or not cfg.cloneEnabled then
        stop_chase_music()
        return
    end

    -- 3. Проверяем, не сменилась ли стадия (chase_normal.ogg / chase_rage.ogg / chase_black.ogg / chase_rainbow.ogg)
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