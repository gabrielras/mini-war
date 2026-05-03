-- Font manager: cache de fontes por tamanho.
-- Carrega o TTF do disco UMA vez e reusa.

local M = {}

local FONT_PATH = "assets/fonts/Exo2-VariableFont_wght.ttf"
local cache = {}

function M.get(size)
    if not cache[size] then
        cache[size] = love.graphics.newFont(FONT_PATH, size)
    end
    return cache[size]
end

function M.set(size)
    love.graphics.setFont(M.get(size))
end

return M
