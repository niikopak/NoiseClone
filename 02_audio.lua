-- 02_audio.lua: Управление музыкой погони, автосканер папки sound/ и синхронизация плейлиста

local chaseStream = nil
local loadedTrackIndex = nil
local loadedVersion = nil
isChaseMusicPlaying = false
local failedTracks = {}
local playedTracks = {}
local lastStreamPos = -1
local stuckPosFrames = 0
local trackPlayFrames = 0
local localTrackIndex = 1
local localTrackVersion = 1
local musicFadeFactor = 0.0

local activePlaylist = {}
local emptyPlaylistWarned = false

function reload_custom_playlist()
    activePlaylist = {}
    failedTracks = {}
    playedTracks = {}
    loadedTrackIndex = nil
    loadedVersion = nil

    if chaseStream ~= nil then
        audio_stream_stop(chaseStream)
        audio_stream_destroy(chaseStream)
        chaseStream = nil
        isChaseMusicPlaying = false
    end

    local raw = cfg.playlistText or ""
    for entry in string.gmatch(raw, "([^,]+)") do
        local trimmed = entry:match("^%s*(.-)%s*$")
        if trimmed ~= nil and trimmed ~= "" then
            trimmed = trimmed:gsub("\\", "/")
            -- Убираем случайный префикс playlist/, если он остался в старых сохранениях
            trimmed = trimmed:gsub("^playlist/", "")
            table.insert(activePlaylist, trimmed)
        end
    end

    PLAYLIST_FILES = activePlaylist
    playlistScanned = true

    if #activePlaylist > 0 then
        init_server_playlist()
    end
end

local function scan_sound_folder_playlist()
    if playlistScanned then return end
    reload_custom_playlist()
end

local function pick_next_track(currentIdx)
    scan_sound_folder_playlist()
    if #activePlaylist == 0 then return nil end
    if #activePlaylist == 1 then
        playedTracks = { [1] = true }
        return 1
    end

    if currentIdx ~= nil then
        playedTracks[currentIdx] = true
    end

    local unplayed = {}
    for i = 1, #activePlaylist do
        if not failedTracks[i] and not playedTracks[i] then
            table.insert(unplayed, i)
        end
    end

    if #unplayed == 0 then
        playedTracks = {}
        for i = 1, #activePlaylist do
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

function advance_playlist_track()
    scan_sound_folder_playlist()
    if #activePlaylist == 0 then return end
    local cur, ver = get_active_track_info()
    local nextIdx = pick_next_track(cur)
    if nextIdx ~= nil then
        set_active_track_info(nextIdx, ver + 1)
    end
end

function init_server_playlist()
    scan_sound_folder_playlist()
    if #activePlaylist == 0 then return end
    if network_is_server() or gGlobalSyncTable == nil or gGlobalSyncTable.chaseTrackIndex == nil then
        math.randomseed(get_time())
        local first = pick_next_track(nil)
        if first ~= nil then
            set_active_track_info(first, 1)
        end
    end
end

local function ensure_chase_music_loaded()
    scan_sound_folder_playlist()
    if #activePlaylist == 0 then return end

    if gGlobalSyncTable == nil or gGlobalSyncTable.chaseTrackIndex == nil then
        init_server_playlist()
    end

    local idx, ver = get_active_track_info()
    if idx == nil or idx < 1 or idx > #activePlaylist then idx = 1 end

    if loadedTrackIndex ~= idx or loadedVersion ~= ver then
        if chaseStream ~= nil then
            audio_stream_stop(chaseStream)
            audio_stream_destroy(chaseStream)
            chaseStream = nil
            isChaseMusicPlaying = false
        end

        if failedTracks[idx] then return end

        local fileName = activePlaylist[idx]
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

function stop_chase_music()
    if chaseStream ~= nil then
        audio_stream_stop(chaseStream)
        isChaseMusicPlaying = false
    end
end

function restart_current_stream()
    musicFadeFactor = 0.0
    audio_stream_set_volume(chaseStream, 0.0)
    audio_stream_play(chaseStream, true, 0.0)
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

local isMerryGoRoundPlaying = false

function update_chase_music()
    local merrySeq = SEQ_EVENT_MERRY_GO_ROUND or 0x21

    -- Пока активен синий экран NO SIGNAL или вспышка смерти — играем ТОЛЬКО Merry-Go-Round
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

        -- Синий экран закончился -> выключаем Merry-Go-Round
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

    scan_sound_folder_playlist()

    -- Если в папке sound/ вообще нет музыки — не глушим стандартную музыку уровня!
    if #activePlaylist == 0 then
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

    local targetFactor = (cloneObj == nil and (spawnWaitTimer or 0) > 0) and 0.15 or 1.0

    if musicFadeFactor < targetFactor then
        musicFadeFactor = math.min(targetFactor, musicFadeFactor + 0.016)
    elseif musicFadeFactor > targetFactor then
        musicFadeFactor = math.max(targetFactor, musicFadeFactor - 0.03)
    end

    audio_stream_set_volume(chaseStream, cfg.musicVolume * musicFadeFactor)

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
            for i = 1, #activePlaylist do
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