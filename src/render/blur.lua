-- Blur gaussiano (9-tap separável horizontal + vertical) via shader Löve.
-- Usado só no main_menu pra dar uma textura suave no mapa de fundo.

local screen = require("src.screen")

local M = {}

local SHADER_SRC = [[
extern vec2 direction;
extern vec2 texelSize;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec2 d = direction * texelSize * 1.0;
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

local canvas_a, canvas_b, shader

function M.init()
    canvas_a = love.graphics.newCanvas(screen.W, screen.H)
    canvas_b = love.graphics.newCanvas(screen.W, screen.H)
    shader = love.graphics.newShader(SHADER_SRC)
    shader:send("texelSize", { 1 / screen.W, 1 / screen.H })
end

function M.with_blur(draw_fn)
    love.graphics.setCanvas(canvas_a)
    love.graphics.clear()
    draw_fn()
    love.graphics.setCanvas()

    love.graphics.setCanvas(canvas_b)
    love.graphics.clear()
    love.graphics.setShader(shader)
    shader:send("direction", { 1.0, 0.0 })
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(canvas_a)
    love.graphics.setShader()
    love.graphics.setCanvas()

    love.graphics.setShader(shader)
    shader:send("direction", { 0.0, 1.0 })
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(canvas_b)
    love.graphics.setShader()
end

return M
