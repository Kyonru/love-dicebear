-- Two seeded avatars share a short conversation. Only the speaker's animation advances.
local M = {}

local characters = {
  {name = 'Miso', style = 'cats', background = 'efba76', highlight = {0.98, 0.88, 0.72}},
  {name = 'Scout', style = 'dogs', background = 'bad8ac', highlight = {0.88, 0.93, 0.82}},
}
local dialogue = {
  {speaker = 1, text = 'Did you bring a map?'},
  {speaker = 2, text = 'I brought snacks. I thought you had the map.'},
  {speaker = 1, text = 'I did. It said to follow the trail markers.'},
  {speaker = 2, text = 'Perfect. The first one is right behind you.'},
}

local portraits = {}
local turn
local titleFont, bodyFont, labelFont
local button = {x = 520, y = 508, width = 192, height = 42}

local function advance()
  turn = turn % #dialogue + 1
end

local function overButton(x, y)
  return x >= button.x and x <= button.x + button.width and y >= button.y and y <= button.y + button.height
end

function M.load(args)
  turn = 1
  local animate = true
  for _, arg in ipairs(args) do
    if arg == '--no-animate' then animate = false end
  end
  love.window.setMode(760, 582)
  love.window.setTitle('love-dicebear / At the trailhead')

  local newAvatar = require('love_dicebear.thorvg').new
  for i, character in ipairs(characters) do
    local ok, portrait = pcall(newAvatar, character.style, {
      seed = character.name, backgroundColor = character.background, borderRadius = 26, animation = animate,
    }, {width = 160, height = 160})
    if not ok then
      M.quit()
      error(portrait, 0)
    end
    portraits[i] = portrait
  end

  titleFont = love.graphics.newFont(32)
  bodyFont = love.graphics.newFont(22)
  labelFont = love.graphics.newFont(16)
end

function M.update(dt)
  portraits[dialogue[turn].speaker]:update(dt)
end

function M.draw()
  local g = love.graphics
  local line = dialogue[turn]
  g.clear(0.97, 0.95, 0.91)
  g.setColor(0.14, 0.18, 0.16)
  g.setFont(titleFont)
  g.print('At the trailhead', 48, 38)

  for i, character in ipairs(characters) do
    local x = 48 + (i - 1) * 340
    if i == line.speaker then g.setColor(character.highlight)
    else g.setColor(1, 0.99, 0.97) end
    g.rectangle('fill', x, 102, 324, 232, 18, 18)
    g.setColor(1, 1, 1)
    portraits[i]:draw(x + 82, 122)
    g.setColor(0.14, 0.18, 0.16)
    g.setFont(bodyFont)
    g.printf(character.name, x, 292, 324, 'center')
  end

  g.setColor(1, 0.99, 0.97)
  g.rectangle('fill', 48, 358, 664, 126, 18, 18)
  g.setColor(0.28, 0.35, 0.29)
  g.setFont(labelFont)
  g.print(characters[line.speaker].name, 72, 378)
  g.setColor(0.14, 0.18, 0.16)
  g.setFont(bodyFont)
  g.printf(line.text, 72, 409, 616)

  g.setFont(labelFont)
  g.setColor(0.28, 0.35, 0.29)
  g.print('Space or Enter to advance  /  Esc to quit', 48, 520)
  if overButton(love.mouse.getPosition()) then g.setColor(0.22, 0.34, 0.27)
  else g.setColor(0.14, 0.25, 0.20) end
  g.rectangle('fill', button.x, button.y, button.width, button.height, 12, 12)
  g.setColor(1, 1, 1)
  g.printf(turn < #dialogue and 'Next line' or 'Replay', button.x, button.y + 11, button.width, 'center')
end

function M.keypressed(key)
  if key == 'space' or key == 'return' then advance()
  elseif key == 'escape' then love.event.quit() end
end

function M.mousepressed(x, y, pressed)
  if pressed == 1 and overButton(x, y) then advance() end
end

function M.quit()
  for _, portrait in ipairs(portraits) do portrait:release() end
  portraits = {}
end

return M
