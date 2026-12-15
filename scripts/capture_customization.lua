-- Temporary LÖVE entry point for the README recording.
local Editor = require('examples.editor')
local newEditor = Editor.new
local editor
function Editor.new(...)
  editor = newEditor(...)
  return editor
end
local catalog = require('examples.catalog')
Editor.new = newEditor

local fps, frameCount = 15, 145
local options = {'seed', 'eyesVariant', 'collarVariant', 'collarProbability', 'sceneProbability',
  'backgroundColor', 'furColor', 'borderRadius', 'animation'}

local function selectRow(name)
  for index, row in ipairs(editor.rows) do
    if row.name == name then
      editor:select(index)
      return
    end
  end
  error('Missing editor setting ' .. name)
end

local function typeValue(value)
  catalog.keypressed('e')
  catalog.textinput('e')
  catalog.textinput(value)
end

local timeline = {
  [0] = {caption = 'Happy eyes', active = 'eyesVariant'},
  [16] = {caption = 'Relaxed eyes', active = 'eyesVariant', edit = function() catalog.keypressed('right') end},
  [26] = {caption = 'Round eyes', active = 'eyesVariant', edit = function() catalog.keypressed('right') end},
  [40] = {edit = function() selectRow('collarVariant') end},
  [45] = {caption = 'Bell collar', active = 'collarVariant,collarProbability',
    edit = function() catalog.keypressed('right') end},
  [59] = {edit = function() selectRow('sceneVariant') end},
  [63] = {caption = 'Plain backdrop', active = 'sceneProbability', edit = function()
    typeValue('None')
    catalog.keypressed('return')
  end},
  [73] = {edit = function() selectRow('backgroundColor') end},
  [77] = {edit = function() typeValue('#b7dcd3') end},
  [88] = {caption = 'Mint background', active = 'backgroundColor', edit = function() catalog.keypressed('return') end},
  [102] = {edit = function() selectRow('furColor') end},
  [106] = {edit = function() typeValue('#d4b6f4') end},
  [117] = {caption = 'Lavender fur', active = 'furColor', edit = function() catalog.keypressed('return') end},
}

local frame, pending = 0, false
local directory, settings

function love.load()
  love.filesystem.setIdentity('love-dicebear-customization-capture')
  require('love_thorvg')
  catalog.load({'--style', 'cats'})
  love.mouse.getPosition = function() return 0, 0 end
  directory = assert(os.getenv('LOVE_DICEBEAR_CAPTURE_DIR'))
  settings = assert(io.open(directory .. '/settings.tsv', 'w'))
  assert(settings:write(fps .. '\t' .. frameCount .. '\n', 'frame\tcaption\tactive\t', table.concat(options, '\t'), '\n'))
end

function love.update()
  if pending or frame == frameCount then return end
  local step = timeline[frame]
  if step then
    if step.edit then step.edit() end
    if step.caption then
      local values = {frame, step.caption, step.active}
      for _, name in ipairs(options) do
        local value = editor.resolved[name]
        if name == 'collarVariant' and editor.resolved.collarProbability == 0 then
          values[#values + 1] = ''
        else
          values[#values + 1] = type(value) == 'string' and string.format('%q', value) or tostring(value)
        end
      end
      assert(settings:write(table.concat(values, '\t'), '\n'))
    end
  end
  catalog.update(1 / fps)
end

function love.draw()
  catalog.draw()
  if pending or frame == frameCount then return end
  pending = true
  love.graphics.captureScreenshot(function(image)
    assert(image:getWidth() == 760 and image:getHeight() == 820, 'Expected the catalog example window size')
    local png = image:encode('png')
    local file = assert(io.open(('%s/frame-%03d.png'):format(directory, frame), 'wb'))
    assert(file:write(png:getString()))
    assert(file:close())
    png:release()
    image:release()
    frame, pending = frame + 1, false
    if frame == frameCount then love.event.quit() end
  end)
end

function love.quit()
  if settings then assert(settings:close()) end
  catalog.quit()
end

function love.errorhandler(message)
  io.stderr:write(tostring(message) .. '\n')
  return function() return 1 end
end
