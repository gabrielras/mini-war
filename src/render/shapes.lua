-- Formas de fundo dos ícones de power. Sempre desenhadas centradas em (x, y).

local M = {}

local function draw_rounded_square(x, y, size, color)
    local r = size * 0.20
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", x - size / 2, y - size / 2, size, size, r, r)
end

local function draw_rotated_square(x, y, size, color)
    -- Quadrado rotacionado 45° → as 4 pontas arredondadas formam uma "cruz"
    local r = size * 0.22
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(math.pi / 4)
    local s = size * 0.78  -- menor pra caber na mesma bbox visual do rounded_square
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", -s / 2, -s / 2, s, s, r, r)
    love.graphics.pop()
end

local function draw_decagon_pointed(x, y, size, color)
    -- Decágono regular com vértice apontando pra cima
    local n = 10
    local r = size * 0.55
    local verts = {}
    for i = 0, n - 1 do
        local angle = -math.pi / 2 + (i / n) * 2 * math.pi
        verts[#verts + 1] = x + r * math.cos(angle)
        verts[#verts + 1] = y + r * math.sin(angle)
    end
    love.graphics.setColor(color)
    love.graphics.polygon("fill", verts)
end

function M.draw(name, x, y, size, color)
    if name == "rounded_square" then
        draw_rounded_square(x, y, size, color)
    elseif name == "rotated_square" then
        draw_rotated_square(x, y, size, color)
    elseif name == "decagon_pointed" then
        draw_decagon_pointed(x, y, size, color)
    end
end

return M
