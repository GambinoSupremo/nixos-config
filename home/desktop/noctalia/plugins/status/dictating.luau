-- Shows a mic and screen-edge glow while voxtype is listening or transcribing.
local stateFile = nil
local lastState = nil

local function show(state)
  if state == lastState then
    return
  end
  lastState = state
  local on = state == "recording" or state == "transcribing"
  noctalia.state.set("dictating.state", state)
  if on then
    noctalia.layer.show("dictating-glow")
  else
    noctalia.layer.hide("dictating-glow")
  end
  barWidget.setGlyph(state == "transcribing" and "loader" or "microphone")
  barWidget.setGlyphColor(state == "transcribing" and "tertiary" or "error")
  barWidget.setTooltip(on and ("Dictation: " .. state) or "")
  barWidget.setVisible(on)
end

noctalia.runAsync({ "sh", "-c", 'printf %s "$XDG_RUNTIME_DIR/voxtype/state"' }, function(res)
  stateFile = res.stdout
end)

function update()
  noctalia.setUpdateInterval(150)
  if not stateFile then
    show("idle")
    return
  end
  noctalia.readFileAsync(stateFile, function(contents)
    show(string.match(contents or "", "%a+") or "idle")
  end)
end
