-- Cena de partida: gameplay, drag, HUD. Header persistente com clock e
-- play/pause. Voltar pausa o mundo e devolve pra pre_match daquela rodada.

local input        = require("src.input")
local ai           = require("src.systems.ai")
local world_render = require("src.render.world")
local ui           = require("src.ui")
local header       = require("src.ui.header")
local run          = require("src.managers.run")

local M = {}
local current_world

local function header_opts()
    return {
        time               = current_world and current_world.time or 0,
        paused             = run.paused,
        show_match_widgets = true,
        region             = current_world and current_world.region or nil,
    }
end

function M.enter(params)
    current_world = params.world
    run.world = current_world
    -- Se o estado não é "playing", iniciamos partida nova; se já está rodando
    -- (voltamos do pre_match após pausa), mantemos o estado atual.
    if current_world.state ~= "playing" then
        ai.reset()
        current_world:new_match()
    end
    run.set_scene("match")
    run.set_paused(false)
end

function M.update(dt)
    if run.paused then return end
    current_world:update(dt)
    ai.update(current_world, dt)

    if current_world.state == "victory" or current_world.state == "defeat" then
        local scene = require("src.managers.scene")
        local post = require("src.scenes.post_match")
        scene.set(post, { world = current_world, elapsed = current_world.time })
    end
end

function M.draw()
    world_render.draw(current_world)
    input.draw_drag()
    ui.draw_badges(current_world)

    header.draw(header_opts())
end

function M.mousepressed(x, y, b)
    if b == 1 then
        local hit = header.handle_click(x, y, header_opts())
        if hit == "back" then
            run.set_paused(true)
            local scene = require("src.managers.scene")
            local pre_match = require("src.scenes.pre_match")
            scene.set(pre_match, { world = current_world })
            return
        elseif hit == "toggle_pause" then
            run.set_paused(not run.paused)
            return
        end
    end
    if not run.paused then input.mousepressed(current_world, x, y, b) end
end

function M.mousemoved(x, y)
    if not run.paused then input.mousemoved(current_world, x, y) end
end

function M.mousereleased(x, y, b)
    if not run.paused then input.mousereleased(current_world, x, y, b) end
end

function M.keypressed(key)
    input.keypressed(key)
end

function M.leave()
    input.reset()
end

return M
