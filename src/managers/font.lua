-- Font manager: cache de fontes por (peso, tamanho). Padrão é Nunito Regular,
-- com variantes Bold/Black expostas pra elementos que precisam de mais peso
-- (indicador de tropas, títulos, etc).

local M = {}

local PATHS = {
    regular = "assets/fonts/nunito/Nunito-Regular.ttf",
    bold    = "assets/fonts/nunito/Nunito-Bold.ttf",
    black   = "assets/fonts/nunito/Nunito-Black.ttf",
}

local cache = {}   -- cache[weight][size] = Font

local function get_weight(weight, size)
    cache[weight] = cache[weight] or {}
    if not cache[weight][size] then
        cache[weight][size] = love.graphics.newFont(PATHS[weight], size)
    end
    return cache[weight][size]
end

function M.get(size)        return get_weight("regular", size) end
function M.get_bold(size)   return get_weight("bold",    size) end
function M.get_black(size)  return get_weight("black",   size) end

function M.set(size)        love.graphics.setFont(M.get(size))       end
function M.set_bold(size)   love.graphics.setFont(M.get_bold(size))  end
function M.set_black(size)  love.graphics.setFont(M.get_black(size)) end

return M
