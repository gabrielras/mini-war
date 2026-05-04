-- Cena de briefing pré-partida: card de região + cards de power + badges.
-- Fundo é o mapa da partida preparada com overlay escuro suave.
-- COMEÇAR transiciona pro match (aplica powers e libera input/IA).

local world_render = require("src.render.world")
local screen       = require("src.screen")
local ui           = require("src.ui")

local M = {}
local current_world

function M.enter(params)
    current_world = params.world
end

function M.draw()
    world_render.draw(current_world)
    love.graphics.setColor(0, 0, 0, 0.20)
    love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)

    ui.draw_pre_match(current_world)
    ui.draw_power_offer(current_world)
    ui.draw_badges(current_world)
end

function M.mousepressed(x, y, b)
    if b ~= 1 then return end
    local action, payload = ui.handle_click(current_world, x, y)
    if action == "choose" then
        current_world:choose_power(payload)
    elseif action == "start" then
        local scene = require("src.managers.scene")
        local match = require("src.scenes.match")
        scene.set(match, { world = current_world })
    end
end

return M
