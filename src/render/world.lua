-- Render do mundo (mapa + countries + batches + indicators).
-- Não conhece scenes nem UI — só recebe um `world` e desenha.

local screen    = require("src.screen")
local colors    = require("src.render.colors")
local indicator = require("src.render.indicator")

local M = {}

local COLOR_BG          = { 0xd8/255, 0xee/255, 0xf7/255 }   -- #d8eef7 (oceano)
local COLOR_GRID        = { 0.82, 0.82, 0.82, 0.55 }          -- cinza bem claro com alpha
local COLOR_BORDER      = { 1, 1, 1 }
local COLOR_DECOR       = { 0xfc/255, 0xf6/255, 0xea/255 }   -- #fcf6ea
local COLOR_DECOR_BD    = { 1, 1, 1 }

local GRID_SPACING = 64

local function draw_bg()
    love.graphics.setColor(COLOR_BG)
    love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
    love.graphics.setColor(COLOR_GRID)
    love.graphics.setLineStyle("rough")
    love.graphics.setLineWidth(1)
    for x = 0, screen.W, GRID_SPACING do
        love.graphics.line(x, 0, x, screen.H)
    end
    for y = 0, screen.H, GRID_SPACING do
        love.graphics.line(0, y, screen.W, y)
    end
end

local function fill_poly(poly)
    local ok, tris = pcall(love.math.triangulate, poly)
    if ok then
        for _, t in ipairs(tris) do love.graphics.polygon("fill", t) end
    else
        -- fallback pra polígonos com geometria problemática (self-intersection,
        -- enclaves, etc.): fill direto. Pode ficar torto em concave mas
        -- evita o tile sumir completamente.
        pcall(love.graphics.polygon, "fill", poly)
    end
end

local function draw_decor(world)
    love.graphics.setColor(COLOR_DECOR)
    for _, s in ipairs(world.scenery) do
        for _, poly in ipairs(s.polys_screen) do
            if #poly >= 6 then fill_poly(poly) end
        end
    end

    love.graphics.setLineStyle("smooth")
    love.graphics.setLineWidth(1)
    love.graphics.setColor(COLOR_DECOR_BD)
    for _, s in ipairs(world.scenery) do
        for _, poly in ipairs(s.polys_screen) do
            if #poly >= 6 then
                love.graphics.line(poly)
                love.graphics.line(poly[#poly - 1], poly[#poly], poly[1], poly[2])
            end
        end
    end
end

local function draw_countries(world)
    for _, c in ipairs(world.tiles) do
        love.graphics.setColor(colors.shade(c.owner, c.troops))
        for _, poly in ipairs(c.polys_screen) do
            if #poly >= 6 then fill_poly(poly) end
        end
    end

    love.graphics.setLineStyle("smooth")
    love.graphics.setLineWidth(2)
    love.graphics.setColor(COLOR_BORDER)
    for _, c in ipairs(world.tiles) do
        for _, poly in ipairs(c.polys_screen) do
            if #poly >= 6 then
                love.graphics.line(poly)
                love.graphics.line(poly[#poly - 1], poly[#poly], poly[1], poly[2])
            end
        end
    end
end

local function draw_batches(world)
    for _, b in ipairs(world.batches) do
        b:draw(colors.platoon(b.owner))
    end
end

function M.draw(world)
    draw_bg()
    draw_decor(world)
    draw_countries(world)
    draw_batches(world)
    for _, c in ipairs(world.tiles) do
        indicator.draw(c, world.time)
    end
end

return M
