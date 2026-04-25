-- Paleta central. Territorio usa tom claro; meeple usa tom mais escuro pra contraste.
local M = {}

M.territory = {
    player  = { 0.55, 0.78, 1.00 },                 -- azul claro
    enemy1  = { 1.00, 0.55, 0.55 },                 -- vermelho claro
    enemy2  = { 0.55, 0.90, 0.55 },                 -- verde claro
    enemy3  = { 1.00, 0.80, 0.40 },                 -- amarelo claro
    neutral = { 0xb1/255, 0xb1/255, 0xb1/255 },     -- cinza
}

M.meeple = {
    player  = { 0.18, 0.42, 0.78 },                 -- azul escuro
    enemy1  = { 0.78, 0.20, 0.20 },                 -- vermelho escuro
    enemy2  = { 0.18, 0.55, 0.22 },                 -- verde escuro
    enemy3  = { 0.85, 0.55, 0.10 },                 -- ocre escuro
    neutral = { 0.45, 0.45, 0.45 },                 -- cinza escuro (pra dying)
}

function M.territory_of(owner) return M.territory[owner] or M.territory.neutral end
function M.meeple_of(owner)    return M.meeple[owner]    or M.meeple.player  end

return M
