-- Concept meeple — 9 variantes (1=classico 2=explodindo 3=raio 4=fogo
-- 5=desintegrando 6=multiplicando 7=dancando 8=dormindo 9=sem perna).
-- Click esq = anda. ESC sai.

local W, H = 1000, 1000
local BG = { 0.13, 0.14, 0.18 }
local BODY_COLOR = { 1, 1, 1 }
local LIMB_COLOR = { 1, 1, 1 }

local SPEED = 120
local ARRIVE_DIST = 3
local FRAME_TIME = 0.13
local FRAMES = 4

local meeple
local variant = 1
local VARIANT_NAMES = {
    "classico", "explodindo", "raio na cabeca", "pegando fogo", "desintegrando",
    "multiplicando", "dancando", "dormindo", "sem perna",
}
local time = 0          -- tempo global pra animacoes contínuas

-- estado da explosão
local explosion = { active = false, t = 0, particles = {} }

------------------------------------------------------------
-- helper de membro reto rotacionado em volta do pivot
------------------------------------------------------------
local function draw_limb(px, py, length, width, angle_deg, color)
    love.graphics.push()
    love.graphics.translate(px, py)
    love.graphics.rotate(math.rad(angle_deg))
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", -width / 2, 0, width, length)
    love.graphics.pop()
end

local function frame_of(m)
    if not m.moving then return 0 end
    return math.floor(m.anim_t / FRAME_TIME) % FRAMES
end

------------------------------------------------------------
-- VARIANTE 1: CLASSICO (aprovado)
------------------------------------------------------------
local function draw_classico(m)
    local HEAD_W, HEAD_H = 5, 5
    local HEAD_GAP = -1
    local BODY_W, BODY_H = 7, 7
    local LIMB_W = 2; local ARM_L = 7; local LEG_L = 5
    local ARM_SWING = 60; local LEG_SWING = 38
    local BODY_BOB = 2; local BODY_LEAN = 8; local BODY_SWAY = 1.5
    local HEAD_LEAN = 18; local HEAD_BOB = 2; local HEAD_SWAY = 2

    local fr = frame_of(m)
    local arm_l, arm_r, leg_l, leg_r = 0, 0, 0, 0
    local body_dy, body_dx, body_lean = 0, 0, 0
    if m.moving then
        if fr == 1 then
            arm_l = ARM_SWING; arm_r = -ARM_SWING; leg_l = -LEG_SWING; leg_r = LEG_SWING
            body_dy = -BODY_BOB; body_dx = -BODY_SWAY; body_lean = -BODY_LEAN
        elseif fr == 3 then
            arm_l = -ARM_SWING; arm_r = ARM_SWING; leg_l = LEG_SWING; leg_r = -LEG_SWING
            body_dy = -BODY_BOB; body_dx = BODY_SWAY; body_lean = BODY_LEAN
        end
    end
    local cx, feet = m.x, m.y
    local hip = feet - LEG_L * 0.5
    local leg_off = BODY_W * 0.22
    draw_limb(cx - leg_off, hip, LEG_L, LIMB_W, leg_l, LIMB_COLOR)
    draw_limb(cx + leg_off, hip, LEG_L, LIMB_W, leg_r, LIMB_COLOR)

    love.graphics.push()
    love.graphics.translate(cx + body_dx, hip + body_dy)
    love.graphics.rotate(math.rad(body_lean))
    local body_top = -BODY_H
    local body_x = -BODY_W / 2
    local shoulder = body_top + 1
    draw_limb(body_x + 0.8, shoulder, ARM_L, LIMB_W, arm_l, LIMB_COLOR)
    draw_limb(body_x + BODY_W - 0.8, shoulder, ARM_L, LIMB_W, arm_r, LIMB_COLOR)
    love.graphics.setColor(BODY_COLOR)
    love.graphics.rectangle("fill", body_x, body_top, BODY_W, BODY_H)

    local hl, hb, hs = 0, 0, 0
    if m.moving then
        if fr == 1 then hl = HEAD_LEAN; hb = -HEAD_BOB; hs = HEAD_SWAY
        elseif fr == 3 then hl = -HEAD_LEAN; hb = -HEAD_BOB; hs = -HEAD_SWAY end
    end
    local neck = body_top - HEAD_GAP
    love.graphics.push()
    love.graphics.translate(hs, neck + hb)
    love.graphics.rotate(math.rad(hl))
    love.graphics.setColor(BODY_COLOR)
    love.graphics.rectangle("fill", -HEAD_W / 2, -HEAD_H, HEAD_W, HEAD_H)
    love.graphics.pop()
    love.graphics.pop()
end

------------------------------------------------------------
-- VARIANTE 2: EXPLODINDO (animacao em loop: meeple aparece -> tremor ->
-- explode em particulas -> respawn)
------------------------------------------------------------
local CYCLE = 1.8
local function reset_explosion(m)
    explosion.t = 0
    explosion.particles = {}
    -- particulas mais lentas (voam menos longe)
    for i = 1, 16 do
        local a = math.random() * math.pi * 2
        local s = 25 + math.random() * 35       -- velocidade reduzida (era 80-200)
        table.insert(explosion.particles, {
            ox = (math.random() - 0.5) * 8,
            oy = -(math.random() * 14) - 4,
            vx = math.cos(a) * s,
            vy = math.sin(a) * s - 25,          -- leve bias pra cima
            size = 2 + math.random(0, 2),
        })
    end
end

local function draw_exploding(m, dt)
    explosion.t = explosion.t + dt
    if explosion.t >= CYCLE then reset_explosion(m) end

    local p = explosion.t / CYCLE
    local cx, feet = m.x, m.y

    if p < 0.55 then
        -- fase 1: aparece + treme cada vez mais
        local shake = (p > 0.25) and (math.sin(time * 60) * (p - 0.25) * 18) or 0
        local m_local = { x = cx + shake, y = feet, anim_t = 0, moving = false, facing = 1 }
        draw_classico(m_local)
    else
        -- fase 2: particulas voam (sem flash branco)
        local pt = (p - 0.55) / (1 - 0.55)
        love.graphics.setColor(BODY_COLOR)
        for _, particle in ipairs(explosion.particles) do
            local pdt = pt * 1.0
            local x = cx + particle.ox + particle.vx * pdt
            local y = feet + particle.oy + particle.vy * pdt + 80 * pdt * pdt   -- gravidade menor
            love.graphics.rectangle("fill", x, y, particle.size, particle.size)
        end
    end
end

------------------------------------------------------------
-- VARIANTE 3: RAIO NA CABECA (meeple parado, raio cai do topo,
-- bate na cabeca com flash, ciclo se repete)
------------------------------------------------------------
local lightning = { t = 0, segments = {} }
local LIGHT_CYCLE = 1.6

local function gen_lightning_path(target_x, target_y)
    -- gera zigue-zague do topo da tela ate (target_x, target_y)
    local pts = { target_x, 0 }      -- comeca no topo
    local n = 8
    for i = 1, n do
        local t = i / n
        local y = target_y * t
        local jitter = (math.random() - 0.5) * 30 * (1 - t * 0.5)
        local x = target_x + jitter
        pts[#pts + 1] = x
        pts[#pts + 1] = y
    end
    return pts
end

local function reset_lightning(m)
    lightning.t = 0
    lightning.segments = gen_lightning_path(m.x, m.y - 16)
end

local function draw_lightning(m, dt)
    lightning.t = lightning.t + dt
    if lightning.t >= LIGHT_CYCLE then reset_lightning(m) end

    local p = lightning.t
    local cx, feet = m.x, m.y

    -- meeple base: leve treme proximo do impacto
    local shake = 0
    if p >= 0.40 and p < 0.65 then
        shake = math.sin(time * 80) * 2
    end
    local m_local = { x = cx + shake, y = feet, anim_t = 0, moving = false, facing = 1 }
    draw_classico(m_local)

    -- fases do raio:
    -- 0.00 - 0.40: nada (suspense)
    -- 0.40 - 0.50: raio visivel (linha branca espessa)
    -- 0.50 - 0.60: flash sutil
    -- 0.60 - 1.60: nada (loop espera)
    if p >= 0.40 and p < 0.50 then
        -- raio fino: linha branca de 1.5 com leve glow amarelo de 0.8 por cima
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.setLineWidth(1.5)
        love.graphics.setLineStyle("smooth")
        love.graphics.line(lightning.segments)
        love.graphics.setColor(1, 1, 0.55, 1)
        love.graphics.setLineWidth(0.8)
        love.graphics.line(lightning.segments)
    end
end

------------------------------------------------------------
-- VARIANTE 4: PEGANDO FOGO (chamas saem de cima da cabeca, meeple treme)
------------------------------------------------------------
local fire = { particles = {} }

local function draw_fire(m, dt)
    local cx, feet = m.x, m.y

    -- spawn ~50 particulas/s espalhadas POR TODO O CORPO (pe ate cabeca)
    local BODY_TOP = feet - 18              -- topo da cabeca aprox
    local BODY_BOT = feet                   -- pe
    local BODY_HALF_W = 4
    local spawn_chance = 50 * dt
    while spawn_chance > 0 do
        if math.random() < math.min(1, spawn_chance) then
            local y_origin = BODY_BOT - math.random() * (BODY_BOT - BODY_TOP)
            table.insert(fire.particles, {
                x = cx + (math.random() - 0.5) * BODY_HALF_W * 2,
                y = y_origin,
                vx = (math.random() - 0.5) * 12,
                vy = -25 - math.random() * 25,
                life = 0,
                max_life = 0.4 + math.random() * 0.45,
                size = 2 + math.random(0, 2),
            })
        end
        spawn_chance = spawn_chance - 1
    end

    -- meeple base com leve treme constante
    local shake = math.sin(time * 35) * 0.6
    local m_local = { x = cx + shake, y = feet, anim_t = 0, moving = false, facing = 1 }
    draw_classico(m_local)

    -- atualizar e desenhar particulas
    local i = 1
    while i <= #fire.particles do
        local p = fire.particles[i]
        p.life = p.life + dt
        if p.life >= p.max_life then
            table.remove(fire.particles, i)
        else
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            -- desacelera vertical (chamas perdem força)
            p.vy = p.vy * (1 - dt * 0.5)
            local t = p.life / p.max_life
            -- cor: amarelo brilhante -> laranja -> vermelho escuro
            local r, g, b
            if t < 0.3 then r, g, b = 1, 1, 0.45
            elseif t < 0.65 then r, g, b = 1, 0.55, 0.10
            else r, g, b = 1, 0.20, 0.05 end
            local alpha = 1 - t
            local size = p.size * (1 - t * 0.35)
            love.graphics.setColor(r, g, b, alpha)
            love.graphics.rectangle("fill", p.x - size / 2, p.y - size / 2, size, size)
            i = i + 1
        end
    end
end

------------------------------------------------------------
-- VARIANTE 5: DESINTEGRANDO (linha desce da cabeca aos pes; particulas
-- brotam na linha e caem no chao com gravidade)
------------------------------------------------------------
local disintegrate = { t = 0, particles = {} }
local DIS_CYCLE = 1.2
local DIS_GRAVITY = 200

local function reset_disintegrate()
    disintegrate.t = 0
    disintegrate.particles = {}
end

local function draw_disintegrate(m, dt)
    disintegrate.t = disintegrate.t + dt
    if disintegrate.t >= DIS_CYCLE then reset_disintegrate() end

    local cx, feet = m.x, m.y
    local TOP = feet - 18                     -- topo da cabeca
    local p = disintegrate.t / DIS_CYCLE      -- 0..1
    -- linha de desintegracao desce: comeca em TOP, termina em feet
    local dis_y = TOP + p * (feet - TOP)

    -- desenha meeple SO ABAIXO da linha (parte de cima ja foi)
    if p < 1 then
        love.graphics.setScissor(0, math.floor(dis_y), W, H - math.floor(dis_y))
        local m_local = { x = cx, y = feet, anim_t = 0, moving = false, facing = 1 }
        draw_classico(m_local)
        love.graphics.setScissor()
    end

    -- spawn particulas na linha enquanto ela desce
    if p < 1 then
        local rate = 90 * dt
        while rate > 0 do
            if math.random() < math.min(1, rate) then
                table.insert(disintegrate.particles, {
                    x = cx + (math.random() - 0.5) * 8,
                    y = dis_y + (math.random() - 0.5) * 1.5,
                    vx = (math.random() - 0.5) * 10,
                    vy = math.random() * 5,
                    life = 0,
                    max_life = 1.2 + math.random() * 0.6,
                    size = 1 + math.random(0, 1),
                    landed = false,
                })
            end
            rate = rate - 1
        end
    end

    -- atualiza e desenha particulas (cai no chao = altura dos pes)
    local FLOOR_Y = feet
    local i = 1
    while i <= #disintegrate.particles do
        local part = disintegrate.particles[i]
        part.life = part.life + dt
        if part.life >= part.max_life then
            table.remove(disintegrate.particles, i)
        else
            if not part.landed then
                part.vy = part.vy + DIS_GRAVITY * dt
                part.x = part.x + part.vx * dt
                part.y = part.y + part.vy * dt
                if part.y >= FLOOR_Y then
                    part.y = FLOOR_Y
                    part.landed = true
                    part.vx = 0
                    part.vy = 0
                end
            end
            local t = part.life / part.max_life
            local alpha = part.landed and (1 - t) * 0.7 or 1
            love.graphics.setColor(1, 1, 1, alpha)
            love.graphics.rectangle("fill", part.x, part.y, part.size, part.size)
            i = i + 1
        end
    end
end

------------------------------------------------------------
-- VARIANTE 6: MULTIPLICANDO (vibra, "POP", spawn de UM segundo meeple
-- real ao lado. Os dois ficam parados ali — n e so animacao)
------------------------------------------------------------
local mult = { phase = "vibrating", t = 0, copy = nil }
local MULT_VIBRATE_TIME = 0.6

local function reset_mult()
    mult.phase = "vibrating"
    mult.t = 0
    mult.copy = nil
end

local function draw_mult(m, dt)
    mult.t = mult.t + dt
    local cx, feet = m.x, m.y

    if mult.phase == "vibrating" then
        local p = mult.t / MULT_VIBRATE_TIME
        local intensity = p * 4
        local shake = math.sin(time * 60) * intensity
        local m_orig = { x = cx + shake, y = feet, anim_t = 0, moving = false, facing = 1 }
        draw_classico(m_orig)
        if mult.t >= MULT_VIBRATE_TIME then
            mult.phase = "spawned"
            mult.copy = { x = cx + 35, y = feet, anim_t = 0, moving = false, facing = -1 }
        end
    else
        -- ambos parados, original + copia. fica assim ate trocar de variante
        local m_orig = { x = cx, y = feet, anim_t = 0, moving = false, facing = 1 }
        draw_classico(m_orig)
        if mult.copy then draw_classico(mult.copy) end
    end
end

------------------------------------------------------------
-- VARIANTE 7: DANCANDO (poses ritmadas, BPM ~120, base oscila)
------------------------------------------------------------
local function draw_dancing(m, dt)
    local cx, feet = m.x, m.y
    local BODY_W, BODY_H = 7, 7
    local HEAD_W, HEAD_H = 5, 5
    local LIMB_W = 2; local ARM_L = 7; local LEG_L = 5

    -- batida BPM 120 = 2 batidas por segundo
    local beat_t = time * 2
    local pose = math.floor(beat_t) % 4         -- 4 poses ciclicas
    local sub = beat_t - math.floor(beat_t)     -- 0..1 dentro da batida

    local arm_l, arm_r = 0, 0
    local leg_l, leg_r = -10, 10
    local head_lean = 0
    local sway = math.sin(time * math.pi * 2) * 2     -- sway lateral
    local hop = math.abs(math.sin(beat_t * math.pi)) * 2

    if pose == 0 then
        -- bracos pra cima
        arm_l = 180; arm_r = 180
        head_lean = -8
    elseif pose == 1 then
        -- bracos pros lados
        arm_l = 90; arm_r = -90
        head_lean = 8
    elseif pose == 2 then
        -- bracos pra cima abertos
        arm_l = 200; arm_r = 160
        head_lean = -8
    else
        -- bracos pra baixo abertos
        arm_l = -30; arm_r = 30
        head_lean = 8
    end

    local hip = feet - LEG_L * 0.5
    local leg_off = BODY_W * 0.22
    draw_limb(cx - leg_off + sway * 0.5, hip, LEG_L, LIMB_W, leg_l, LIMB_COLOR)
    draw_limb(cx + leg_off + sway * 0.5, hip, LEG_L, LIMB_W, leg_r, LIMB_COLOR)

    love.graphics.push()
    love.graphics.translate(cx + sway, hip - hop)
    local body_top = -BODY_H
    local shoulder = body_top + 1
    draw_limb(-BODY_W / 2 + 0.8,           shoulder, ARM_L, LIMB_W, arm_l, LIMB_COLOR)
    draw_limb(BODY_W / 2 - 0.8,            shoulder, ARM_L, LIMB_W, arm_r, LIMB_COLOR)
    love.graphics.setColor(BODY_COLOR)
    love.graphics.rectangle("fill", -BODY_W / 2, body_top, BODY_W, BODY_H)
    love.graphics.push()
    love.graphics.translate(0, body_top + 1)
    love.graphics.rotate(math.rad(head_lean))
    love.graphics.rectangle("fill", -HEAD_W / 2, -HEAD_H - 1, HEAD_W, HEAD_H)
    love.graphics.pop()
    love.graphics.pop()
end

------------------------------------------------------------
-- VARIANTE 8: DORMINDO (deitado no chao, Z's saindo da cabeca)
------------------------------------------------------------
local sleep = { zs = {}, spawn_t = 0 }
local function reset_sleep() sleep.zs = {}; sleep.spawn_t = 0 end

local function draw_sleeping(m, dt)
    local cx, feet = m.x, m.y

    -- desenha meeple DEITADO (rotacionado 90 graus pro lado direito)
    -- pivot: pe do meeple
    love.graphics.push()
    love.graphics.translate(cx, feet)
    love.graphics.rotate(math.rad(-90))   -- deita pra direita; cabeça aponta pra direita
    local m_local = { x = 0, y = 0, anim_t = 0, moving = false, facing = 1 }
    draw_classico(m_local)
    love.graphics.pop()

    -- spawn Z's periodicamente em cima da "cabeca" (que agora aponta pra direita)
    sleep.spawn_t = sleep.spawn_t + dt
    if sleep.spawn_t >= 1.2 then
        sleep.spawn_t = 0
        table.insert(sleep.zs, {
            -- posicao da cabeca deitada: cx + (BODY_H + LEG_L + HEAD_GAP + HEAD_H/2) ish
            -- aproximacao: cx + 16, feet - 8
            x = cx + 16, y = feet - 8,
            life = 0,
            max_life = 2.5,
        })
    end

    -- desenha Z's subindo
    love.graphics.setLineStyle("rough")
    for i = #sleep.zs, 1, -1 do
        local z = sleep.zs[i]
        z.life = z.life + dt
        if z.life >= z.max_life then
            table.remove(sleep.zs, i)
        else
            local t = z.life / z.max_life
            local zx = z.x + math.sin(z.life * 3) * 4
            local zy = z.y - t * 30
            local size = 4 + t * 4
            love.graphics.setColor(1, 1, 1, 1 - t)
            -- desenha um Z com 3 linhas (barra superior, diagonal, barra inferior)
            love.graphics.setLineWidth(1.5)
            love.graphics.line(zx, zy, zx + size, zy)
            love.graphics.line(zx + size, zy, zx, zy + size)
            love.graphics.line(zx, zy + size, zx + size, zy + size)
        end
    end
end

------------------------------------------------------------
-- VARIANTE 9: SEM PERNA (igual classico, mas sem pernas — flutua)
------------------------------------------------------------
local function draw_no_legs(m)
    local HEAD_W, HEAD_H = 5, 5
    local HEAD_GAP = -1
    local BODY_W, BODY_H = 7, 7
    local LIMB_W = 2; local ARM_L = 7
    local ARM_SWING = 60
    local BODY_BOB = 2; local BODY_LEAN = 8; local BODY_SWAY = 1.5
    local HEAD_LEAN = 18; local HEAD_BOB = 2; local HEAD_SWAY = 2

    local fr = frame_of(m)
    local arm_l, arm_r = 0, 0
    local body_dy, body_dx, body_lean = 0, 0, 0
    if m.moving then
        if fr == 1 then
            arm_l = ARM_SWING; arm_r = -ARM_SWING
            body_dy = -BODY_BOB; body_dx = -BODY_SWAY; body_lean = -BODY_LEAN
        elseif fr == 3 then
            arm_l = -ARM_SWING; arm_r = ARM_SWING
            body_dy = -BODY_BOB; body_dx = BODY_SWAY; body_lean = BODY_LEAN
        end
    end

    -- pivot onde estariam os quadris (sem pernas, mas mantendo proporcao do classico)
    local cx = m.x
    local hip = m.y - 2.5      -- LEG_L * 0.5 implicito

    love.graphics.push()
    love.graphics.translate(cx + body_dx, hip + body_dy)
    love.graphics.rotate(math.rad(body_lean))
    local body_top = -BODY_H
    local body_x = -BODY_W / 2
    local shoulder = body_top + 1
    draw_limb(body_x + 0.8, shoulder, ARM_L, LIMB_W, arm_l, LIMB_COLOR)
    draw_limb(body_x + BODY_W - 0.8, shoulder, ARM_L, LIMB_W, arm_r, LIMB_COLOR)
    love.graphics.setColor(BODY_COLOR)
    love.graphics.rectangle("fill", body_x, body_top, BODY_W, BODY_H)

    local hl, hb, hs = 0, 0, 0
    if m.moving then
        if fr == 1 then hl = HEAD_LEAN; hb = -HEAD_BOB; hs = HEAD_SWAY
        elseif fr == 3 then hl = -HEAD_LEAN; hb = -HEAD_BOB; hs = -HEAD_SWAY end
    end
    local neck = body_top - HEAD_GAP
    love.graphics.push()
    love.graphics.translate(hs, neck + hb)
    love.graphics.rotate(math.rad(hl))
    love.graphics.setColor(BODY_COLOR)
    love.graphics.rectangle("fill", -HEAD_W / 2, -HEAD_H, HEAD_W, HEAD_H)
    love.graphics.pop()
    love.graphics.pop()
end

local DRAW_FUNCS = {
    function(m, dt) draw_classico(m) end,
    function(m, dt) draw_exploding(m, dt) end,
    function(m, dt) draw_lightning(m, dt) end,
    function(m, dt) draw_fire(m, dt) end,
    function(m, dt) draw_disintegrate(m, dt) end,
    function(m, dt) draw_mult(m, dt) end,
    function(m, dt) draw_dancing(m, dt) end,
    function(m, dt) draw_sleeping(m, dt) end,
    function(m, dt) draw_no_legs(m) end,
}

------------------------------------------------------------
-- Meeple base
------------------------------------------------------------
local function spawn(x, y)
    return { x = x, y = y, target_x = x, target_y = y,
             anim_t = 0, moving = false, facing = 1 }
end

local function update_meeple(m, dt)
    if m.moving then
        local dx = m.target_x - m.x
        local dy = m.target_y - m.y
        local d = math.sqrt(dx * dx + dy * dy)
        if d <= ARRIVE_DIST then
            m.x = m.target_x; m.y = m.target_y; m.moving = false
        else
            local k = math.min(SPEED * dt / d, 1)
            m.x = m.x + dx * k
            m.y = m.y + dy * k
            if math.abs(dx) > 1 then m.facing = dx > 0 and 1 or -1 end
            m.anim_t = m.anim_t + dt
        end
    end
end

------------------------------------------------------------
-- Love
------------------------------------------------------------
function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    meeple = spawn(W / 2, H / 2)
    reset_explosion(meeple)
    reset_lightning(meeple)
end

function love.update(dt)
    time = time + dt
    update_meeple(meeple, dt)
end

function love.draw()
    love.graphics.setColor(BG)
    love.graphics.rectangle("fill", 0, 0, W, H)

    local dt = love.timer.getDelta()
    DRAW_FUNCS[variant](meeple, dt)

    love.graphics.setColor(0.85, 0.85, 0.85)
    love.graphics.print(string.format("variante %d: %s   1-9 alterna   click esq = anda   ESC sai",
        variant, VARIANT_NAMES[variant]), 12, 12)
    love.graphics.print(string.format("FPS %d", love.timer.getFPS()), 12, 32)
end

function love.mousepressed(mx, my, button)
    if button == 1 then
        meeple.target_x = mx
        meeple.target_y = my
        meeple.moving = true
    end
end

function love.keypressed(key)
    if key == "escape" then love.event.quit()
    elseif key == "1" then variant = 1
    elseif key == "2" then variant = 2; reset_explosion(meeple)
    elseif key == "3" then variant = 3; reset_lightning(meeple)
    elseif key == "4" then variant = 4; fire.particles = {}
    elseif key == "5" then variant = 5; reset_disintegrate()
    elseif key == "6" then variant = 6; reset_mult()
    elseif key == "7" then variant = 7
    elseif key == "8" then variant = 8; reset_sleep()
    elseif key == "9" then variant = 9
    end
end
