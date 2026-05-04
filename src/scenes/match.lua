-- Cena de partida em si: gameplay, drag, HUD. Ao detectar vitória/derrota,
-- transiciona pro post_match.

local input        = require("src.input")
local ai           = require("src.systems.ai")
local world_render = require("src.render.world")
local ui           = require("src.ui")

local M = {}
local current_world

function M.enter(params)
    current_world = params.world
    ai.reset()
    current_world:new_match()
end

function M.update(dt)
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
    ui.draw_hud(current_world)
    ui.draw_badges(current_world)
end

function M.mousepressed(x, y, b)  input.mousepressed(current_world, x, y, b) end
function M.mousemoved(x, y)        input.mousemoved(current_world, x, y) end
function M.mousereleased(x, y, b)  input.mousereleased(current_world, x, y, b) end
function M.keypressed(key)         input.keypressed(key) end

function M.leave()
    input.reset()
end

return M
