-- Gerenciador de cenas. main.lua delega tudo pra scene atual.
-- Cada cena exporta lifecycle: enter(params), update(dt), draw(),
-- mousepressed/moved/released, keypressed, leave().

local M = { current = nil }

function M.set(scene, params)
    if M.current and M.current.leave then M.current.leave() end
    M.current = scene
    if scene and scene.enter then scene.enter(params or {}) end
end

local function dispatch(name, ...)
    if M.current and M.current[name] then
        return M.current[name](...)
    end
end

function M.update(dt)              return dispatch("update", dt) end
function M.draw()                  return dispatch("draw") end
function M.mousepressed(x, y, b)   return dispatch("mousepressed", x, y, b) end
function M.mousemoved(x, y)        return dispatch("mousemoved", x, y) end
function M.mousereleased(x, y, b)  return dispatch("mousereleased", x, y, b) end
function M.keypressed(key)         return dispatch("keypressed", key) end

return M
