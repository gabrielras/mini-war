-- Entidade país. Núcleo State.io: troops + disco branco no centro.
local mathu  = require("src.utils.math")
local config = require("src.config")

local Country = {}
Country.__index = Country

local function key_for(owner)
    if owner == "player" or owner == "neutral" then return owner end
    return "ai"
end

local function cap_for(owner)     return config.cap[key_for(owner)]     or 50 end
local function produce_for(owner) return config.produce[key_for(owner)] or 0  end

function Country.new(opts)
    local self = setmetatable({}, Country)
    self.id = opts.id
    self.name = opts.name
    self.polys_lonlat = opts.polys_lonlat
    self.polys_screen = opts.polys_screen
    self.bbox_screen = opts.bbox_screen
    self.centroid = opts.centroid
    self.disc_max_r = opts.disc_max_r or math.huge
    self.area = opts.area
    self.neighbors = {}
    self.owner = opts.owner or "neutral"
    self.troops = opts.troops or 0
    self.cap = cap_for(self.owner)
    self.produce_rate = produce_for(self.owner)
    self.cooldown = 0
    self.flash_t = 0
    self.selected = false
    self._produce_acc = 0
    return self
end

function Country:set_owner(new_owner)
    self.owner = new_owner
    self.cap = cap_for(new_owner)
    self.produce_rate = produce_for(new_owner)
    if self.troops > self.cap then self.troops = self.cap end
end

function Country:update(dt)
    if self.cooldown > 0 then self.cooldown = math.max(0, self.cooldown - dt) end
    if self.flash_t > 0 then self.flash_t = math.max(0, self.flash_t - dt) end

    if self.produce_rate > 0 then
        self._produce_acc = self._produce_acc + self.produce_rate * dt
        while self._produce_acc >= 1 do
            if self.troops < self.cap then
                self.troops = self.troops + 1
            end
            self._produce_acc = self._produce_acc - 1
        end
    end
end

function Country:can_attack()
    return self.troops > config.combat.troops_left_on_send and self.cooldown <= 0
end

-- "deixa N, manda o resto" — N vem do config.
function Country:outgoing_count()
    return math.max(0, self.troops - config.combat.troops_left_on_send)
end

function Country:apply_send(count)
    self.troops = self.troops - count
    self.cooldown = config.combat.attack_cooldown
end

-- Raio do disco branco do indicador, função do número de tropas.
-- Capeado pelo maior círculo que cabe no polígono (disc_max_r).
function Country:disc_radius()
    local r = 18 + math.min(self.troops, 60) * 0.25
    if r > self.disc_max_r then return self.disc_max_r end
    return r
end

function Country:point_inside(x, y)
    for _, poly in ipairs(self.polys_screen) do
        if mathu.point_in_polygon(x, y, poly) then return true end
    end
    return false
end

return Country
