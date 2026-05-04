-- Disco branco no centroide do território com o número de tropas no centro.
local fontm = require("src.managers.font")

local M = {}

local FONT_SIZE = 18

function M.init() end

function M.draw(country, time)
    local cx = country.centroid.x
    local cy = country.centroid.y
    local r  = country:disc_radius()

    local scale = 1
    if country.selected then
        scale = 1 + 0.08 * math.sin(time * 6)
    end
    if country.flash_t > 0 then
        scale = scale + country.flash_t / 0.4 * 0.12
    end
    r = r * scale

    -- disco branco
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.circle("fill", cx, cy, r, 64)

    -- número de tropas centrado
    fontm.set(FONT_SIZE)
    local font = fontm.get(FONT_SIZE)
    local txt = tostring(country.troops)
    local tw = font:getWidth(txt)
    local th = font:getHeight()
    love.graphics.setColor(0.10, 0.10, 0.13, 1)
    love.graphics.print(txt, cx - tw / 2, cy - th / 2)
end

return M
