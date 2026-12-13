-- name: Noise Clone (Modular + Black Mode & Eye Mechanic)
-- description: Модульная структура, автосохранение настроек, усиление Rage Mode при пинках, Чёрный режим (настраиваемый порог пинков) и механика Глаза на экране.
local function on_frame_end()
      if (screamerRepeatTimer or 0) > 0 then
        screamerRepeatTimer = screamerRepeatTimer - 1
        if screamerRepeatTimer == 0 then
            local src = gGlobalSoundSource or { x = 0, y = 0, z = 0 }
            if SOUND_OBJ_MAD_PIANO_CHOMPING ~= nil then
                play_sound(SOUND_OBJ_MAD_PIANO_CHOMPING, src)
            end
            if SOUND_OBJ_BOWSER_LAUGH ~= nil then
                play_sound(SOUND_OBJ_BOWSER_LAUGH, src)
            end
            if SOUND_GENERAL_BOWSER_BOMB_EXPLOSION ~= nil then
                play_sound(SOUND_GENERAL_BOWSER_BOMB_EXPLOSION, src)
            end
        end
    end

    if (screamerSoundCooldown or 0) > 0 then
        screamerSoundCooldown = screamerSoundCooldown - 1
    elseif (noSignalTimer or 0) > 0 or (deathStaticTimer or 0) > 0 then
        if stop_all_sounds ~= nil then
            stop_all_sounds()
        end
    end
    restore_player_appearance()
    update_chase_music()
end

local function on_player_interact(m, obj, interactType, interactValue)
    if m.playerIndex ~= 0 then
        return
    end
    if interactType == INTERACT_STAR_OR_KEY and isBlackMode then
        if cfg.perpetualBlackMode then
            reset_clone()
            if djui_popup_create ~= nil then
                djui_popup_create("Mysterious Mode: The Darkness Remains...", 3)
            end
        else
            deactivate_black_mode()
            reset_clone()
            if djui_popup_create ~= nil then
                djui_popup_create("Star Collected! Black Mode Ended!", 3)
            end
        end
    end
end

local function on_player_death(m)
    if m.playerIndex ~= 0 then return end
    if cfg.cloneEnabled and (wasShockedByCloneInLife or shockedByClone or (cloneHitCount or 0) > 0) then
        deathStaticTimer = 18
        noSignalTimer = 85
        if play_death_screamer_sound ~= nil then
            play_death_screamer_sound()
        end
        wasShockedByCloneInLife = false
        cloneHitCount = 0
    end
end

local function on_screen_transition(transType)
    if (noSignalTimer or 0) > 0 then
        return false
    end
end

local function on_play_sound(soundBits, pos)
    if (screamerSoundCooldown or 0) <= 0 and ((noSignalTimer or 0) > 0 or (deathStaticTimer or 0) > 0) then
        return NO_SOUND
    end
end

local function on_character_sound(m, characterSound)
    if (noSignalTimer or 0) > 0 or (deathStaticTimer or 0) > 0 then
        return NO_SOUND
    end
end

local function on_player_warp()
    local m = gMarioStates[0]
    if m ~= nil and calculate_door_travel_frames ~= nil then
        local act = m.action
        local isDoorWarp = (act == ACT_PULLING_DOOR or act == ACT_PUSHING_DOOR or
                            act == ACT_WARP_DOOR_SPAWN or act == ACT_UNLOCKING_KEY_DOOR or
                            act == ACT_UNLOCKING_STAR_DOOR or act == ACT_ENTERING_STAR_DOOR or
                            act == ACT_DISAPPEARED)

        if isDoorWarp then
            doorDelayOverride = calculate_door_travel_frames()
        end
    end
    reset_clone()
end

hook_event(HOOK_MARIO_UPDATE, update_clone_ai)
hook_event(HOOK_ON_HUD_RENDER, render_black_mode_hud)
hook_event(HOOK_ON_INTERACT, on_player_interact)
hook_event(HOOK_UPDATE, on_frame_end)
hook_event(HOOK_ON_WARP, on_player_warp)
hook_event(HOOK_ON_LEVEL_INIT, reset_clone)
hook_event(HOOK_ON_DEATH, on_player_death)
hook_event(HOOK_ON_SCREEN_TRANSITION, on_screen_transition)
hook_event(HOOK_ON_PLAY_SOUND, on_play_sound)
hook_event(HOOK_CHARACTER_SOUND, on_character_sound)
hook_event(HOOK_ON_OBJECT_RENDER, apply_clone_render_style)