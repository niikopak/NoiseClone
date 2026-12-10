-- 02_audio.lua: Управление музыкой погони и синхронизация плейлиста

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

function advance_playlist_track()
    local cur, ver = get_active_track_info()
    local nextIdx = pick_next_track(cur)
    set_active_track_info(nextIdx, ver + 1)
end

function init_server_playlist()
    if #PLAYLIST_FILES == 0 then return end
    if network_is_server() or gGlobalSyncTable == nil or gGlobalSyncTable.chaseTrackIndex == nil then
        math.randomseed(get_time())
        local first = pick_next_track(nil)
        set_active_track_info(first, 1)
    end
end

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
        audio_stream_set_looping(chaseStream, false)
        audio_stream_set_volume(chaseStream, cfg.musicVolume)
        audio_stream_play(chaseStream, true, cfg.musicVolume)
        isChaseMusicPlaying = true
        lastStreamPos = -1
        stuckPosFrames = 0
        trackPlayFrames = 0
    end
end

function update_chase_music()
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
