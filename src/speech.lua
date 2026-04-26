-- Sistema de balao de fala associado a um meeple. 1 balao por vez.
-- 30% chance ao tentar disparar. Fade in/out e acompanha posicao do meeple.

local fontm = require("src.managers.font")

local M = {}

local SHOW_TIME = 4.5
local FADE_IN = 0.25
local FADE_OUT = 0.5
local DEFAULT_CHANCE = 0.30
local FONT_SIZE = 14
local MAX_WIDTH = 240
local PAD_X, PAD_Y = 8, 5
local TAIL_H = 7

local current = nil      -- { meeple, text, t }

-- Cada evento tem chance propria + pool de frases satiricas/criticas.
-- Eventos cruciais (vitoria/derrota) tem chance 100% pq sao raros.
local EVENTS = {
    -- meeple do player, conquistou o pais alvo. Tom: arrogante, debochado, ironico.
    player_conquer = {
        chance = 0.35,
        lines = {
            "Mais um pra lista.",
            "Nada como o cheiro de territorio novo.",
            "Lider de voces fugiu?",
            "Ouviram falar em ajuda humanitaria?",
            "Voces serao livres.",
        },
    },
    -- meeple INIMIGO, tomou um pais do player. Tom: provocador, vitorioso.
    ai_conquer_player = {
        chance = 0.50,
        lines = {
            "Lider de voces ja se rendeu.",
            "Esse pais nunca foi de voces.",
            "Voces lutam mal.",
            "Devolvemos os corpos. Se quiserem.",
            "A bandeira de voces virou pano de chao aqui.",
            "Espero que nao tenham apego ao territorio.",
        },
    },
    -- meeple sobrevivente do player apos perder colegas em combate. Tom: triste, cinico.
    player_lost_troops = {
        chance = 0.20,
        lines = {
            "Mais amigos virando estatistica.",
            "Ja nem decoro o nome dos que morrem.",
            "Quantos mais ate eu virar numero?",
            "Eles disseram que era 'pela patria'.",
            "Lider promete medalha postuma. Folheto vai pelo correio.",
            "Quanta gente boa ficou la.",
            "A pensao da familia? Ah, vai cair... um dia.",
            "Mais um copo vazio na cantina hoje.",
            "Disseram que era pra defender 'valores'. Quais mesmo?",
        },
    },
    -- meeple do player, dominou tudo. Tom: arrogante satisfeito ou questionador.
    victory = {
        chance = 1.00,
        lines = {
            "Acabou. Posso voltar pra casa?",
            "Conquistei tudo. E agora o que eu faco?",
            "A historia vai me lembrar como heroi. Espero.",
            "Vitoria! Cade os meus camaradas pra comemorar?",
            "Guerra ganha. Hora de exigir aumento.",
            "Construam estatuas. Bem altas. Bem feias.",
            "Inimigos derrotados. Comecando a sentir falta deles.",
            "Lider vai aparecer agora pra ficar com o credito.",
        },
    },
    -- meeple INIMIGO, depois de eliminar o player. Tom: ironico, debochado.
    defeat = {
        chance = 1.00,
        lines = {
            "Acabou. Nao foi nem dificil.",
            "A historia lembrara de voces como rodape.",
        },
    },
}

function M.reset()
    current = nil
end

function M.try_say(event, meeple_ref)
    if current then return end
    if not meeple_ref then return end
    local cfg = EVENTS[event]
    if not cfg or not cfg.lines or #cfg.lines == 0 then return end
    if math.random() > (cfg.chance or DEFAULT_CHANCE) then return end
    current = {
        meeple = meeple_ref,
        text = cfg.lines[math.random(#cfg.lines)],
        t = 0,
    }
end

function M.update(dt)
    if not current then return end
    current.t = current.t + dt
    if current.t >= SHOW_TIME then current = nil end
end

function M.draw()
    if not current then return end
    local m = current.meeple
    if not m or not m.x or not m.y then current = nil; return end

    local font = fontm.get(FONT_SIZE)
    fontm.set(FONT_SIZE)

    local text = current.text
    local _, lines = font:getWrap(text, MAX_WIDTH)
    local longest = 0
    for _, ln in ipairs(lines) do
        local w = font:getWidth(ln)
        if w > longest then longest = w end
    end
    local box_w = math.min(MAX_WIDTH, longest + PAD_X * 2)
    local box_h = #lines * font:getHeight() + PAD_Y * 2

    local cx = m.x
    local by = m.y - 28 - box_h
    local bx = cx - box_w / 2

    -- fade in/out
    local fade = 1
    if current.t < FADE_IN then fade = current.t / FADE_IN
    elseif current.t > SHOW_TIME - FADE_OUT then fade = (SHOW_TIME - current.t) / FADE_OUT end

    -- balao
    love.graphics.setColor(1, 1, 1, 0.93 * fade)
    love.graphics.rectangle("fill", bx, by, box_w, box_h, 4, 4)
    -- cauda triangular apontando pro meeple
    love.graphics.polygon("fill",
        cx - 5, by + box_h,
        cx + 5, by + box_h,
        cx, by + box_h + TAIL_H)

    -- borda fina
    love.graphics.setColor(0.20, 0.22, 0.28, 0.85 * fade)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", bx, by, box_w, box_h, 4, 4)
    love.graphics.line(cx - 5, by + box_h, cx, by + box_h + TAIL_H)
    love.graphics.line(cx + 5, by + box_h, cx, by + box_h + TAIL_H)

    -- texto
    love.graphics.setColor(0.10, 0.10, 0.13, fade)
    love.graphics.printf(text, bx + PAD_X, by + PAD_Y, box_w - PAD_X * 2, "left")
end

return M
