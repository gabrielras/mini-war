-- UI: HUD topo + tela de vitoria/derrota com 1 botao "Nova Partida".
local M = {}

local FONT_BIG, FONT_SMALL

function M.init()
    FONT_BIG = love.graphics.newFont("Jersey10-Regular.ttf", 64)
    FONT_SMALL = love.graphics.newFont("Jersey10-Regular.ttf", 28)
end

local BTN_W, BTN_H = 240, 60
local BTN_X = 500 - BTN_W / 2
local BTN_Y = 540

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

function M.draw_hud(world)
    love.graphics.setFont(FONT_SMALL)
    love.graphics.setColor(0, 0, 0)
    local player_n, total_n = 0, #world.countries
    for _, c in ipairs(world.countries) do
        if c.owner == "player" then player_n = player_n + 1 end
    end
    love.graphics.print(string.format("%s   %d/%d   IAs: %d   FPS %d",
        tostring(world.region), player_n, total_n, world.num_ais,
        love.timer.getFPS()), 14, 12)
end

function M.draw_endgame(world)
    if world.state == "playing" then return end
    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle("fill", 0, 0, 1000, 1000)

    love.graphics.setFont(FONT_BIG)
    if world.state == "victory" then
        love.graphics.setColor(0.45, 0.85, 0.45)
        love.graphics.printf("VITORIA", 0, 380, 1000, "center")
    else
        love.graphics.setColor(0.92, 0.30, 0.30)
        love.graphics.printf("DERROTA", 0, 380, 1000, "center")
    end

    -- botao nova partida
    love.graphics.setColor(1, 1, 1)
    love.graphics.rectangle("fill", BTN_X, BTN_Y, BTN_W, BTN_H, 6, 6)
    love.graphics.setColor(0, 0, 0)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", BTN_X, BTN_Y, BTN_W, BTN_H, 6, 6)
    love.graphics.setFont(FONT_SMALL)
    love.graphics.printf("Nova Partida", BTN_X, BTN_Y + 14, BTN_W, "center")
end

function M.handle_click(world, mx, my)
    if world.state ~= "playing" then
        if point_in_rect(mx, my, BTN_X, BTN_Y, BTN_W, BTN_H) then
            world:new_match()      -- sem arg = sorteia regiao diferente
            return true
        end
    end
    return false
end

return M
