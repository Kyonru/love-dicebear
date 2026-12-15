-- Each line draws its speaker on their side of the dialogue.
local M = {}
local newAvatar = require('love_dicebear.thorvg').new

local width, height = 760, 280
local portraitSize = 160
local textX, textWidth = 228, 304
local characters = {
  {name = 'Miso', style = 'cats', background = 'efba76', x = 48},
  {name = 'Scout', style = 'dogs', background = 'bad8ac', x = width - 48 - portraitSize},
}
local dialogue = {
  {speaker = 1, eyes = 'wide', mouth = 'ooh', text = 'Did you bring a map?'},
  {speaker = 2, eyes = 'sideeye', mouth = 'line', text = 'I brought snacks. I thought you had the map.'},
  {speaker = 1, eyes = 'happy', mouth = 'grin', text = 'I did. It said to follow the trail markers.'},
  {speaker = 2, eyes = 'wink', mouth = 'smile', text = 'Perfect. The first one is right behind you.'},
}

local portrait, bodyFont, nameFont
local turn
local animate

local function showLine(index)
  local line = dialogue[index]
  local speaker = characters[line.speaker]
  local nextPortrait = newAvatar(speaker.style, {
    seed = speaker.name,
    backgroundColor = speaker.background,
    borderRadius = 26,
    sceneProbability = 0,
    eyesVariant = line.eyes,
    mouthVariant = line.mouth,
    animation = animate,
  }, {width = portraitSize, height = portraitSize})
  if portrait then portrait:release() end
  portrait, turn = nextPortrait, index
end

local function advance()
  showLine(turn % #dialogue + 1)
end

function M.load(args)
  animate = true
  for _, arg in ipairs(args) do
    if arg == '--no-animate' then animate = false end
  end
  love.window.setMode(width, height)
  love.window.setTitle('love-dicebear / At the trailhead')
  bodyFont = love.graphics.newFont(24)
  nameFont = love.graphics.newFont(16)
  showLine(1)
end

function M.update(dt)
  portrait:update(dt)
end

function M.draw()
  local g = love.graphics
  local line = dialogue[turn]
  local speaker = characters[line.speaker]
  local _, wrapped = bodyFont:getWrap(line.text, textWidth)
  local textOffset = nameFont:getHeight() + 10
  local y = (height - textOffset - #wrapped * bodyFont:getHeight()) / 2
  g.clear(0.97, 0.95, 0.91)
  g.setColor(1, 1, 1)
  portrait:draw(speaker.x, (height - portraitSize) / 2)

  g.setColor(0.28, 0.35, 0.29)
  g.setFont(nameFont)
  g.printf(speaker.name, textX, y, textWidth, 'center')
  g.setColor(0.14, 0.18, 0.16)
  g.setFont(bodyFont)
  g.printf(line.text, textX, y + textOffset, textWidth, 'center')
end

function M.keypressed(key)
  if key == 'space' or key == 'return' then advance()
  elseif key == 'escape' then love.event.quit() end
end

function M.mousepressed(_, _, button)
  if button == 1 then advance() end
end

function M.quit()
  if portrait then portrait:release() end
  portrait = nil
end

return M
