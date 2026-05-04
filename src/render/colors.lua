-- Paleta central. Cor base por owner; shade(owner, troops) escurece em faixas.
local M = {}

M.base = {
    player  = { 0.55, 0.78, 1.00 },                 -- azul
    enemy1  = { 1.00, 0.55, 0.55 },                 -- vermelho
    enemy2  = { 0.55, 0.90, 0.55 },                 -- verde
    enemy3  = { 1.00, 0.80, 0.40 },                 -- amarelo
    enemy4  = { 0.78, 0.55, 0.95 },                 -- roxo
    enemy5  = { 0.95, 0.55, 0.80 },                 -- rosa
    enemy6  = { 0.45, 0.85, 0.85 },                 -- ciano/teal
    neutral = { 0.86, 0.86, 0.86 },                 -- cinza claro
}

-- Faixas: 1-10 / 11-25 / 26-50 / 50+
-- Multiplicador aplicado sobre a cor base (cor escurece quanto mais tropas).
local THRESHOLDS = { 10, 25, 50 }
local SHADES     = { 1.00, 0.88, 0.72, 0.58 }

local function shade_idx(troops)
    for i, t in ipairs(THRESHOLDS) do
        if troops <= t then return i end
    end
    return #SHADES
end

-- cor por owner (sem desconto)
function M.of(owner)
    return M.base[owner] or M.base.neutral
end

-- cor por owner aplicando faixa de troops
function M.shade(owner, troops)
    local c = M.of(owner)
    local k = SHADES[shade_idx(troops or 0)]
    return { c[1] * k, c[2] * k, c[3] * k }
end

-- cor "saturada" pra pelotões em trânsito (sempre tom mais carregado)
function M.platoon(owner)
    local c = M.of(owner)
    local k = SHADES[#SHADES]
    return { c[1] * k, c[2] * k, c[3] * k }
end

return M
