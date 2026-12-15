-- Both avatars stay on screen. The speech bubble follows the current speaker.
local M = {}
local newAvatar = require('love_dicebear.thorvg').new

local width, height = 760, 280
local portraitSize = 160
local bubbleWidth, padding = 304, 18
local bubbleX = (width - bubbleWidth) / 2
local characters = {
  {name = 'Miso', style = 'cats', background = 'efba76', x = 48},
  {name = 'Scout', style = 'dogs', background = '2b607d', x = width - 48 - portraitSize},
}
local dialogue = {
  {speaker = 1, eyes = 'wide', mouth = 'ooh', text = 'Did you bring a map?'},
  {speaker = 2, eyes = 'sideeye', mouth = 'line', text = 'I brought snacks. I thought you had the map.'},
  {speaker = 1, eyes = 'happy', mouth = 'grin', text = 'I did. It said to follow the trail markers.'},
  {speaker = 2, eyes = 'wink', mouth = 'smile', text = 'Perfect. The first one is right behind you.'},
}

local portraits = {}
local bodyFont, nameFont, idleShader
local turn
local animate

local function setExpression(line)
  local previous = portraits[line.speaker]
  if previous and previous.line == line then return end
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
  if previous then previous.document:release() end
  portraits[line.speaker] = {document = nextPortrait, line = line}
end

local function advance()
  local nextTurn = turn % #dialogue + 1
  setExpression(dialogue[nextTurn])
  turn = nextTurn
end

function M.load(args)
  M.quit()
  animate = true
  for _, arg in ipairs(args) do
    if arg == '--no-animate' then animate = false end
  end
  love.window.setMode(width, height)
  love.window.setTitle('love-dicebear / At the trailhead')
  bodyFont = love.graphics.newFont(22)
  nameFont = love.graphics.newFont(16)
  idleShader = love.graphics.newShader([[
    vec4 effect(vec4 color, Image image, vec2 uv, vec2 screenPosition) {
      vec4 pixel = Texel(image, uv);
      float gray = dot(pixel.rgb, vec3(0.299, 0.587, 0.114));
      return color * vec4(vec3(gray), pixel.a);
    }
  ]])
  local ok, message = pcall(function()
    for _, line in ipairs(dialogue) do
      if not portraits[line.speaker] then setExpression(line) end
    end
  end)
  if not ok then
    M.quit()
    error(message, 0)
  end
  turn = 1
end

function M.update(dt)
  portraits[dialogue[turn].speaker].document:update(dt)
end

function M.draw()
  local g = love.graphics
  local line = dialogue[turn]
  local speaker = characters[line.speaker]
  local textX, textWidth = bubbleX + padding, bubbleWidth - 2 * padding
  local _, wrapped = bodyFont:getWrap(line.text, textWidth)
  local textOffset = nameFont:getHeight() + 8
  local bubbleHeight = 2 * padding + textOffset + #wrapped * bodyFont:getHeight()
  local midY = height / 2
  local bubbleY = midY - bubbleHeight / 2
  g.clear(0.09, 0.14, 0.12)
  for i, character in ipairs(characters) do
    local speaking = i == line.speaker
    g.setShader(not speaking and idleShader or nil)
    g.setColor(1, 1, 1, speaking and 1 or 0.55)
    portraits[i].document:draw(character.x, midY - portraitSize / 2)
  end
  g.setShader()

  local side = line.speaker == 1 and -1 or 1
  local edge = side < 0 and bubbleX or bubbleX + bubbleWidth
  local tailBase = edge - side * 2
  g.setColor(1, 0.995, 0.98)
  g.rectangle('fill', bubbleX, bubbleY, bubbleWidth, bubbleHeight, 16, 16)
  g.polygon('fill', tailBase, midY - 10, tailBase, midY + 10, edge + side * 16, midY)

  local y = bubbleY + padding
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
  for _, portrait in pairs(portraits) do portrait.document:release() end
  portraits = {}
  if idleShader then idleShader:release() end
  idleShader = nil
end

return M
