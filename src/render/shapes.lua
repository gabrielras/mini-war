-- Formas de fundo dos ícones de power. Sempre desenhadas centradas em (x, y).
-- 3 formatos: rounded_square, rotated_square (45°) e circle.

local M = {}

local function draw_rounded_square(x, y, size, color)
    local r = size * 0.20
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", x - size / 2, y - size / 2, size, size, r, r)
end

local function draw_rotated_square(x, y, size, color)
    local r = size * 0.22
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(math.pi / 4)
    local s = size * 0.78
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", -s / 2, -s / 2, s, s, r, r)
    love.graphics.pop()
end

local function draw_circle(x, y, size, color)
    love.graphics.setColor(color)
    love.graphics.circle("fill", x, y, size / 2, 64)
end

function M.draw(name, x, y, size, color)
    if name == "rounded_square" then
        draw_rounded_square(x, y, size, color)
    elseif name == "rotated_square" then
        draw_rotated_square(x, y, size, color)
    elseif name == "circle" then
        draw_circle(x, y, size, color)
    end
end

return M
