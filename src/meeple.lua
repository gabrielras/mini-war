-- Render + animacao de 1 meeple. PORTADO IDENTICO de exemplo/meeple/main.lua.
-- Tudo branco (cabeca + corpo + membros). Diferenciacao de owner via indicador (balao).
local M = {}

-- proporcoes (px reais) — IDENTICAS ao exemplo
M.HEAD_W, M.HEAD_H   = 5, 5
M.HEAD_GAP           = -1
M.BODY_W, M.BODY_H   = 7, 7
M.LIMB_W             = 2
M.ARM_L              = 7
M.LEG_L              = 5

M.FRAMES             = 4
M.FRAME_TIME         = 0.13

M.ARM_SWING_DEG      = 60
M.LEG_SWING_DEG      = 38
M.BODY_BOB           = 2
M.BODY_LEAN_DEG      = 8
M.BODY_SWAY          = 1.5
M.HEAD_LEAN_DEG      = 18
M.HEAD_BOB           = 2
M.HEAD_SWAY          = 2

-- meeple inteiro branco (igual exemplo)
local FACTION = { primary = {1, 1, 1}, body = {1, 1, 1}, limb = {1, 1, 1} }

local function frame_of(m)
    if not m.moving then return 0 end
    return math.floor((m.anim_t or 0) / M.FRAME_TIME) % M.FRAMES
end

local function draw_limb(px, py, length, width, angle_deg, color)
    love.graphics.push()
    love.graphics.translate(px, py)
    love.graphics.rotate(math.rad(angle_deg))
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", -width / 2, 0, width, length)
    love.graphics.pop()
end

-- m: { x, y, anim_t, moving, facing }
-- body_color (opcional): cor do corpo+cabeca; default branco igual exemplo
function M.draw(m, body_color)
    body_color = body_color or FACTION.body
    local fr = frame_of(m)

    local arm_left, arm_right = 0, 0
    local leg_left, leg_right = 0, 0
    local body_dy, body_dx, body_lean = 0, 0, 0
    if m.moving then
        if fr == 1 then
            arm_left  =  M.ARM_SWING_DEG; arm_right = -M.ARM_SWING_DEG
            leg_left  = -M.LEG_SWING_DEG; leg_right =  M.LEG_SWING_DEG
            body_dy   = -M.BODY_BOB; body_dx = -M.BODY_SWAY; body_lean = -M.BODY_LEAN_DEG
        elseif fr == 3 then
            arm_left  = -M.ARM_SWING_DEG; arm_right =  M.ARM_SWING_DEG
            leg_left  =  M.LEG_SWING_DEG; leg_right = -M.LEG_SWING_DEG
            body_dy   = -M.BODY_BOB; body_dx =  M.BODY_SWAY; body_lean =  M.BODY_LEAN_DEG
        end
    end

    local cx = m.x
    local feet_y = m.y

    -- pivot dos quadris (sem desenhar pernas — meeple flutua)
    local hip_y = feet_y - M.LEG_L * 0.5

    -- corpo + bracos + cabeca sacolejam juntos
    love.graphics.push()
    love.graphics.translate(cx + body_dx, hip_y + body_dy)
    love.graphics.rotate(math.rad(body_lean))

    local body_top_y = -M.BODY_H
    local body_x = -M.BODY_W / 2

    -- bracos saem dos ombros (mesma cor do corpo/cabeca)
    local shoulder_y = body_top_y + 1
    draw_limb(body_x + 0.8,             shoulder_y, M.ARM_L, M.LIMB_W, arm_left,  body_color)
    draw_limb(body_x + M.BODY_W - 0.8,  shoulder_y, M.ARM_L, M.LIMB_W, arm_right, body_color)

    -- corpo (retangulo SEM arredondamento — igual exemplo)
    love.graphics.setColor(body_color)
    love.graphics.rectangle("fill", body_x, body_top_y, M.BODY_W, M.BODY_H)

    -- cabeca QUADRADA com sacolejo proprio
    local head_lean, head_bob, head_sway = 0, 0, 0
    if m.moving then
        if fr == 1 then
            head_lean =  M.HEAD_LEAN_DEG; head_bob = -M.HEAD_BOB; head_sway =  M.HEAD_SWAY
        elseif fr == 3 then
            head_lean = -M.HEAD_LEAN_DEG; head_bob = -M.HEAD_BOB; head_sway = -M.HEAD_SWAY
        end
    end
    local neck_y = body_top_y - M.HEAD_GAP
    love.graphics.push()
    love.graphics.translate(head_sway, neck_y + head_bob)
    love.graphics.rotate(math.rad(head_lean))
    love.graphics.setColor(body_color)
    love.graphics.rectangle("fill", -M.HEAD_W / 2, -M.HEAD_H, M.HEAD_W, M.HEAD_H)
    love.graphics.pop()

    love.graphics.pop()
end

function M.update(m, dt)
    if m.moving then m.anim_t = (m.anim_t or 0) + dt end
end

return M
