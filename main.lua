-- King: State.io-like em Love2D. Mecanica basica (mapa real + meeples + IAs + drag-and-drop).

local map        = require("src.map")
local World      = require("src.world")
local input      = require("src.input")
local ai         = require("src.ai")
local ui         = require("src.ui")
local indicator  = require("src.indicator")
local colors     = require("src.colors")
local dying      = require("src.dying")
local audio      = require("src.managers.audio")
local speech     = require("src.speech")

local W, H = 1000, 1000
local COLOR_BG     = { 0xe7 / 255, 0xe7 / 255, 0xe7 / 255 }
local COLOR_BORDER = { 1, 1, 1 }

local world

local function draw_map_polygons()
    -- fill por owner (territorio muda de cor)
    for _, c in ipairs(world.countries) do
        local color = colors.territory_of(c.owner)
        love.graphics.setColor(color)
        for _, poly in ipairs(c.polys_screen) do
            if #poly >= 6 then
                local ok, tris = pcall(love.math.triangulate, poly)
                if ok then
                    for _, t in ipairs(tris) do love.graphics.polygon("fill", t) end
                end
            end
        end
    end

    -- bordas brancas
    love.graphics.setLineStyle("smooth")
    love.graphics.setLineWidth(2)
    love.graphics.setColor(COLOR_BORDER)
    for _, c in ipairs(world.countries) do
        for _, poly in ipairs(c.polys_screen) do
            if #poly >= 6 then
                love.graphics.line(poly)
                love.graphics.line(poly[#poly - 1], poly[#poly], poly[1], poly[2])
            end
        end
    end
end

local function draw_meeples()
    -- meeples na cor da facao (mais escura que o territorio = contraste).
    -- Neutros NAO mostram meeples.
    local sorted = {}
    for _, c in ipairs(world.countries) do
        if c.owner ~= "neutral" then sorted[#sorted + 1] = c end
    end
    table.sort(sorted, function(a, b) return a.centroid.y < b.centroid.y end)
    for _, c in ipairs(sorted) do
        c.pool:draw(colors.meeple_of(c.owner))
    end
end

local function draw_batches()
    for _, b in ipairs(world.batches) do
        b:draw(colors.meeple_of(b.owner))
    end
end

function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    audio.load()
    indicator.init()
    ui.init()
    map.load_data()
    ai.reset()
    world = World.new()
    world:new_match("Europe")
end

function love.update(dt)
    world:update(dt)
    ai.update(world, dt)
    speech.update(dt)
end

function love.draw()
    love.graphics.setColor(COLOR_BG)
    love.graphics.rectangle("fill", 0, 0, W, H)

    draw_map_polygons()
    draw_meeples()
    draw_batches()
    dying.draw()
    speech.draw()

    for _, c in ipairs(world.countries) do
        indicator.draw(c, world.time)
    end

    input.draw_drag()
    ui.draw_hud(world)
    ui.draw_endgame(world)
end

function love.mousepressed(mx, my, button)
    -- prioridade: botoes de regiao
    if ui.handle_click(world, mx, my) then return end
    input.mousepressed(world, mx, my, button)
end

function love.mousemoved(mx, my)
    input.mousemoved(world, mx, my)
end

function love.mousereleased(mx, my, button)
    input.mousereleased(world, mx, my, button)
end

function love.keypressed(key)
    if key == "escape" then love.event.quit() end
    input.keypressed(key)
end
