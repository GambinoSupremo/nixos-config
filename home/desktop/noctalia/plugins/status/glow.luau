--!nonstrict
-- Soft pulsing screen-edge glow while voxtype is listening or transcribing.

local state = noctalia.state.get("dictating.state") or "recording"
local phase = 0

local function draw()
  local color = state == "transcribing" and "tertiary" or "primary"
  local pulse = 0.65 + 0.35 * (0.5 + 0.5 * math.sin(phase))

  -- Concentric translucent border frames fade inward for a soft screen-edge glow.
  layer.render(
    ui.column({
      flexGrow = 1,
      opacity = pulse,
      border = color,
      borderWidth = 3,
      padding = 3,
    }, {
      ui.column({
        flexGrow = 1,
        border = color .. "/0.45",
        borderWidth = 5,
        padding = 5,
      }, {
        ui.column({
          flexGrow = 1,
          border = color .. "/0.22",
          borderWidth = 8,
          padding = 8,
        }, {
          ui.box({
            flexGrow = 1,
            border = color .. "/0.09",
            borderWidth = 14,
            softness = 14,
          }),
        }),
      }),
    })
  )
end

noctalia.state.watch("dictating.state", function(value)
  if type(value) == "string" then
    state = value
    draw()
  end
end)

function update()
  noctalia.setUpdateInterval(60)
  phase += 0.22
  draw()
end

draw()
