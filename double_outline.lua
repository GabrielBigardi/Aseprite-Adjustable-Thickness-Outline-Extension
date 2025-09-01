local function apply_thick_outline(color, size, inside, method)
  local sprite = app.activeSprite
  if not sprite or not app.activeCel then return end
  local cel = app.activeCel
  local image = cel.image
  local original_sel = Selection()
  original_sel:add(sprite.selection)
  local original_fg = app.fgColor
  local use_restrict = not original_sel.isEmpty
  local opaque_sel = Selection()
  local cel_pos = cel.position
  for it in image:pixels() do
    local pixel = it()
    if app.pixelColor.rgbaA(pixel) > 0 then
      local abs_x = cel_pos.x + it.x
      local abs_y = cel_pos.y + it.y
      if not use_restrict or original_sel:contains(abs_x, abs_y) then
        opaque_sel:add(Rectangle(abs_x, abs_y, 1, 1))
      end
    end
  end
  if opaque_sel.isEmpty then return end
  local brush_type = (method == 1) and "circle" or "square"
  local border_sel = Selection()
  if inside then
    sprite.selection = Selection()
    sprite.selection:add(opaque_sel)
    app.command.ModifySelection { ui = false, modifier = "contract", quantity = size, brush = brush_type }
    local inner_sel = Selection()
    inner_sel:add(sprite.selection)
    border_sel:add(opaque_sel)
    border_sel:subtract(inner_sel)
  else
    sprite.selection = Selection()
    sprite.selection:add(opaque_sel)
    app.command.ModifySelection { ui = false, modifier = "expand", quantity = size, brush = brush_type }
    local outer_sel = Selection()
    outer_sel:add(sprite.selection)
    border_sel:add(outer_sel)
    border_sel:subtract(opaque_sel)
  end
  sprite.selection = border_sel
  app.fgColor = color
  app.command.Fill { ui = false }
  app.fgColor = original_fg
  sprite.selection = original_sel
end

local function show_dialog(method)
  if not app.activeSprite or not app.activeCel then
    return app.alert("No active sprite or cel.")
  end
  local cel = app.activeCel
  dlg = Dialog{ title = "Double Outline "}
  dlg:color{ id = "color", label = "Color:", color = app.fgColor, onchange = function() update_preview() end }
  dlg:slider{ id = "size", label = "Size:", min = 1, max = 16, value=2, onchange = function() update_preview() end }
  dlg:combobox{ id = "position", label = "Position:", option = "Outside", options = {"Outside", "Inside"}, onchange = function() update_preview() end }
  dlg:check{ id = "preview", text = "Preview", selected = true, onclick = function() update_preview() end }
  dlg:check{ id = "square", text = "Square", selected = false, onclick = function() update_preview() end }
  dlg:button{ id = "ok", text = "OK", focus = true, onclick = function()
    if dlg.data.preview then app.undo() end
    app.transaction("Double Outline ", function()
      apply_thick_outline(dlg.data.color, dlg.data.size, dlg.data.position == "Inside", dlg.data.square and 2 or 1)
    end)
    app.refresh()
    dlg:close()
  end }
  dlg:button{ text = "Cancel", onclick = function()
    if dlg.data.preview then app.undo() end
    app.refresh()
    dlg:close()
  end }
  local is_preview_applied = false
  function update_preview()
    if is_preview_applied then
      app.undo()
      is_preview_applied = false
    end
    if dlg.data.preview then
      app.transaction("Preview", function()
        apply_thick_outline(dlg.data.color, dlg.data.size, dlg.data.position == "Inside", dlg.data.square and 2 or 1)
      end)
      is_preview_applied = true
      app.refresh()
    end
  end
  update_preview()
  dlg:show()
end

function init(plugin)
  plugin:newCommand{
    id = "double_outline_01",
    title = "Double Outline",
    group = "edit_fx",
    onclick = function()
      show_dialog(1)
    end,
    onenabled = function()
      return app.activeCel ~= nil
    end
  }
end