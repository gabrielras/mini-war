-- Dialog: utilitários reaproveitáveis pra telas sobrepostas. Por enquanto só
-- expõe o backdrop borrado — outras scenes (configurações, pause overlay
-- elaborado, etc.) vão usar o mesmo helper.

local blur   = require("src.render.blur")
local screen = require("src.screen")

local M = {}

-- Desenha bg_fn (callback que renderiza o que está atrás) com blur gaussiano,
-- opcionalmente com camada preta translúcida por cima (dark_alpha em [0,1]).
function M.draw_backdrop(bg_fn, dark_alpha)
    blur.with_blur(bg_fn)
    if dark_alpha and dark_alpha > 0 then
        love.graphics.setColor(0, 0, 0, dark_alpha)
        love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
    end
end

return M
