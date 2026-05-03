-- King: protótipo State.io-like em Love2D.

local map        = require("src.map")
local World      = require("src.world")
local input      = require("src.input")
local ai         = require("src.ai")
local ui         = require("src.ui")
local indicator  = require("src.indicator")
local colors     = require("src.colors")
local audio      = require("src.managers.audio")
local screen     = require("src.screen")

local W, H = screen.W, screen.H

local COLOR_BG          = { 0x9d/255, 0xd5/255, 0xdc/255 }   -- #9dd5dc (cyan pastel)
local COLOR_BG_DOT      = { 0xf9/255, 0xe9/255, 0xcd/255 }   -- #f9e9cd
local COLOR_BORDER      = { 1, 1, 1 }
local COLOR_SCENERY     = { 0xfc/255, 0xf6/255, 0xea/255 }   -- #fcf6ea
local COLOR_SCENERY_BD  = { 1, 1, 1 }

local DOT_SPACING = 24
local DOT_RADIUS  = 1.6

local world
local canvas_a, canvas_b
local blur_shader

local BLUR_SHADER_SRC = [[
extern vec2 direction;
extern vec2 texelSize;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec2 d = direction * texelSize * 1.5;
    vec4 sum = vec4(0.0);
    sum += Texel(tex, tc - 4.0 * d) * 0.05;
    sum += Texel(tex, tc - 3.0 * d) * 0.09;
    sum += Texel(tex, tc - 2.0 * d) * 0.12;
    sum += Texel(tex, tc - 1.0 * d) * 0.15;
    sum += Texel(tex, tc           ) * 0.18;
    sum += Texel(tex, tc + 1.0 * d) * 0.15;
    sum += Texel(tex, tc + 2.0 * d) * 0.12;
    sum += Texel(tex, tc + 3.0 * d) * 0.09;
    sum += Texel(tex, tc + 4.0 * d) * 0.05;
    return sum * color;
}
]]

local function draw_scenery()
    love.graphics.setColor(COLOR_SCENERY)
    for _, s in ipairs(world.scenery) do
        for _, poly in ipairs(s.polys_screen) do
            if #poly >= 6 then
                local ok, tris = pcall(love.math.triangulate, poly)
                if ok then
                    for _, t in ipairs(tris) do love.graphics.polygon("fill", t) end
                end
            end
        end
    end

    love.graphics.setLineStyle("smooth")
    love.graphics.setLineWidth(1)
    love.graphics.setColor(COLOR_SCENERY_BD)
    for _, s in ipairs(world.scenery) do
        for _, poly in ipairs(s.polys_screen) do
            if #poly >= 6 then
                love.graphics.line(poly)
                love.graphics.line(poly[#poly - 1], poly[#poly], poly[1], poly[2])
            end
        end
    end
end

local function draw_playable()
    -- fill por owner com faixa de troops (escurece com mais tropas)
    for _, c in ipairs(world.countries) do
        love.graphics.setColor(colors.shade(c.owner, c.troops))
        for _, poly in ipairs(c.polys_screen) do
            if #poly >= 6 then
                local ok, tris = pcall(love.math.triangulate, poly)
                if ok then
                    for _, t in ipairs(tris) do love.graphics.polygon("fill", t) end
                end
            end
        end
    end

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

local function draw_batches()
    for _, b in ipairs(world.batches) do
        b:draw(colors.platoon(b.owner))
    end
end

local function start_match()
    ai.reset()
    world:new_match()
end

function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    audio.load()
    indicator.init()
    ui.init()
    map.load_data()
    ai.reset()
    world = World.new()
    world:prepare_next_match("Europe")

    canvas_a = love.graphics.newCanvas(W, H)
    canvas_b = love.graphics.newCanvas(W, H)
    blur_shader = love.graphics.newShader(BLUR_SHADER_SRC)
    blur_shader:send("texelSize", { 1 / W, 1 / H })
end

function love.update(dt)
    world:update(dt)
    ai.update(world, dt)
end

local function draw_bg_dots()
    love.graphics.setColor(COLOR_BG_DOT)
    for x = DOT_SPACING / 2, W, DOT_SPACING do
        for y = DOT_SPACING / 2, H, DOT_SPACING do
            love.graphics.circle("fill", x, y, DOT_RADIUS, 12)
        end
    end
end

local function draw_world()
    love.graphics.setColor(COLOR_BG)
    love.graphics.rectangle("fill", 0, 0, W, H)
    draw_bg_dots()
    draw_scenery()
    draw_playable()
    draw_batches()
    for _, c in ipairs(world.countries) do
        indicator.draw(c, world.time)
    end
end

function love.draw()
    if world.state == "pre_match" then
        -- render world em canvas_a
        love.graphics.setCanvas(canvas_a)
        love.graphics.clear()
        draw_world()
        love.graphics.setCanvas()

        -- blur horizontal: a → b
        love.graphics.setCanvas(canvas_b)
        love.graphics.clear()
        love.graphics.setShader(blur_shader)
        blur_shader:send("direction", { 1.0, 0.0 })
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(canvas_a)
        love.graphics.setShader()
        love.graphics.setCanvas()

        -- blur vertical: b → screen
        love.graphics.setShader(blur_shader)
        blur_shader:send("direction", { 0.0, 1.0 })
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(canvas_b)
        love.graphics.setShader()
    else
        draw_world()
    end

    input.draw_drag()
    ui.draw_hud(world)
    ui.draw_pre_match(world)
    ui.draw_power_offer(world)
    ui.draw_badges(world)
end

function love.mousepressed(mx, my, button)
    local action, payload = ui.handle_click(world, mx, my)
    if action == "start" then
        start_match()
        return
    end
    if action == "choose" then
        world:choose_power(payload)
        return
    end
    if world.state ~= "playing" then return end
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
