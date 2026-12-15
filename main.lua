function love.load(args)
  local example = args[1] == '--dialogue' and require('examples.dialogue') or require('examples.catalog')
  for _, callback in ipairs({'update', 'draw', 'keypressed', 'mousepressed', 'textinput', 'wheelmoved', 'quit'}) do
    love[callback] = example[callback]
  end
  example.load(args)
end
