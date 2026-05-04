-- Curva de escalonamento por número da partida (run roguelike).
-- for_match(n) → snapshot completo dos parâmetros pra a partida N.
-- Player permanece estável (cresce só via powers); enemies crescem por nível.

local M = {}

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function M.for_match(n)
    n = math.max(1, n or 1)
    local k = n - 1   -- "anos vividos" (0 na primeira partida)

    return {
        match_number  = n,
        tiles_min = clamp(12 + math.floor(k * 0.5), 12, 20),
        tiles_max = 22,
        opponents     = clamp(1 + math.floor(k / 2), 2, 6),     -- min 2: 2,2,2,2,3,3,4,4,5,5,6+

        ai = {
            initial_troops = 5 + math.floor(k * 1.5),       -- cresce rápido (= player no match 1)
            cap            = 50 + math.floor(k * 0.8),      -- cresce devagar
            speed          = math.min(135, 110 + k * 1.0),  -- capped abaixo do player_speed (140)
            produce        = 0.7 + k * 0.04,                -- cresce devagar

            tick_min       = math.max(1.0, 2.0 - k * 0.05),
            tick_max       = math.max(2.0, 4.0 - k * 0.10),
            parallelism    = clamp(1 + math.floor(k / 3), 1, 6),  -- ataques simultâneos por tick

            -- ranges sorteados por opponent (cada IA pega valores únicos na partida)
            personality_ranges = {
                aggression = { 10,  30 + k * 1.5 },
                threshold  = { 22,  35 },
                prudence   = { 0.0, 0.4 + k * 0.05 },
            },
        },

        player = {
            initial_troops = 5,
            cap            = 50,
            speed          = 140,
            produce        = 1.0,
        },

        -- neutrais: valor fixo, sem produção, sem variação. São obstáculos
        -- estáticos no mapa (sempre 10 tropas).
        neutral = {
            troops  = 10,
            cap     = 15,
            produce = 0,
        },
    }
end

return M
