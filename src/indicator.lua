-- Indicador minimalista: quadrado pequeno branco semi-transparente sobre o centroide
-- com o numero de tropas. Cor NAO muda por owner — quem muda de cor e o territorio.

local M = {}

local RADIUS = 13                -- raio do circulo
local FONT_SIZE = 16
local ALPHA = 0.72
local FONT

function M.init()
    FONT = love.graphics.newFont("Jersey10-Regular.ttf", FONT_SIZE)
end

function M.draw(country, time)
    local cx = country.centroid.x
    local cy = country.centroid.y

    local r = RADIUS
    local alpha = ALPHA
    if country.selected then
        r = RADIUS * (1 + 0.10 * math.sin(time * 6))
        alpha = 0.95
    end
    if country.flash_t > 0 then
        alpha = math.min(1, alpha + country.flash_t / 0.4 * 0.3)
    end

    -- circulo branco semi-transparente
    love.graphics.setColor(1, 1, 1, alpha)
    love.graphics.circle("fill", cx, cy, r, 48)

    -- numero centralizado
    love.graphics.setColor(0.10, 0.10, 0.13, 1)
    love.graphics.setFont(FONT)
    local txt = tostring(country.troops)
    local tw = FONT:getWidth(txt)
    love.graphics.print(txt, cx - tw / 2, cy - FONT_SIZE / 2)
end

return M
