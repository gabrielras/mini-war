-- Estado da run em memória + ponte com save/load.
-- A run cobre: idioma escolhido, mundo atual, cena, e flag de pause.
-- Save grava só o essencial pra recriar a partida (match_number, region, seed,
-- power_stacks, power_chosen). O cluster é determinístico pela seed, então a
-- mesma seed reproduz tiles + offer de powers.

local save  = require("src.managers.save")
local i18n  = require("src.managers.i18n")
local World = require("src.world")

local M = {
    world      = nil,        -- World em runtime
    paused     = false,      -- congela update no match
    scene_name = nil,        -- "pre_match" | "match" | nil (= no menu)
}

local SAVE_VERSION = 1

-- Cria run nova (chamada ao clicar JOGAR no menu).
function M.start_new()
    M.world      = World.new()
    M.world:prepare_next_match()
    M.scene_name = "pre_match"
    M.paused     = false
    M.persist()
end

-- Marca a cena atual e re-persiste (chamado por scenes ao entrar).
function M.set_scene(name)
    M.scene_name = name
    M.persist()
end

function M.set_paused(p)
    M.paused = p
    M.persist()
end

function M.has_active()
    return M.world ~= nil and M.scene_name ~= nil
end

function M.clear()
    M.world      = nil
    M.scene_name = nil
    M.paused     = false
    save.clear()
end

-- Persiste run + idioma. No-op se não há run ativa (mas idioma sozinho não
-- justifica save — usamos settings_locale separado pra isso, ver bottom).
function M.persist()
    if not M.has_active() then return end
    local w = M.world
    save.save({
        version  = SAVE_VERSION,
        language = i18n.get_locale(),
        run = {
            match_number = w.match_number,
            region       = w.region,
            seed         = w.seed,
            power_stacks = w.power_stacks,
            power_chosen = w.power_chosen,
            scene        = M.scene_name,
        },
    })
end

-- Carrega save em runtime. Retorna true se restaurou run, false caso contrário.
-- Se não houver run mas idioma estiver salvo, aplica idioma.
function M.load_from_disk()
    local data = save.load()
    if not data then return false end
    if data.language then i18n.set_locale(data.language) end
    if not data.run then return false end

    local r = data.run
    local w = World.new()
    -- power_stacks tem que ser aplicado ANTES do prepare, pois o offer é
    -- sorteado lá dentro. Mas match_number tem que estar 1 a menos pro
    -- prepare incrementar pra match_number desejado.
    w.power_stacks = r.power_stacks or {}
    w.match_number = (r.match_number or 1) - 1
    w:prepare_next_match(r.region, r.seed)
    -- power_chosen restaurado APÓS o prepare (que zera o flag).
    -- Se o player já tinha escolhido antes do save, o stack já contém o
    -- incremento; manter chosen=true evita re-incrementar.
    if r.power_chosen then w.power_chosen = true end

    M.world      = w
    M.scene_name = r.scene or "pre_match"
    -- Por enquanto pause mid-match não é restaurado entre sessões;
    -- ao continuar do menu, o jogo cai no pre_match daquela rodada.
    if M.scene_name == "match" then M.scene_name = "pre_match" end
    M.paused     = false
    return true
end

return M
