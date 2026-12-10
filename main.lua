-- name: Noise Clone (Modular + Black Mode & Eye Mechanic)
-- description: Модульная структура, автосохранение настроек, усиление Rage Mode при пинках, Чёрный режим (настраиваемый порог пинков) и механика Глаза на экране.
local function on_frame_end()
    restore_player_appearance()
    update_chase_music()
end

local function on_player_interact(m, obj, interactType, interactValue)
    if m.playerIndex ~= 0 then
        return
    end
    if interactType == INTERACT_STAR_OR_KEY and isBlackMode then
        if cfg.perpetualBlackMode then
            -- В Таинственном режиме Звезда не снимает Тёмный режим, а только сбрасывает позицию клона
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


hook_event(HOOK_ON_SYNC_VALID, init_server_playlist)
hook_event(HOOK_MARIO_UPDATE, update_clone_ai)
hook_event(HOOK_ON_OBJECT_RENDER, apply_clone_render_style)
hook_event(HOOK_ON_HUD_RENDER, render_black_mode_hud)
hook_event(HOOK_ON_INTERACT, on_player_interact)
hook_event(HOOK_UPDATE, on_frame_end)
hook_event(HOOK_ON_WARP, reset_clone)
hook_event(HOOK_ON_LEVEL_INIT, reset_clone)