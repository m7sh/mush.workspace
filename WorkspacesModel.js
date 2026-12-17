.pragma library

function clamp(value, min, max) {
  const n = Number(value)
  if (!isFinite(n)) return min
  return Math.max(min, Math.min(max, n))
}

function blockOf(id, slots) {
  const count = slots || 10
  return Math.floor((id - 1) / count)
}

function slotOf(id, slots) {
  const count = slots || 10
  return ((id - 1) % count) + 1
}

function workspaceSlotLabel(id, block, slots) {
  const count = slots || 10
  if (blockOf(id, count) !== block) return String(id)
  const slot = slotOf(id, count)
  return slot === count ? "0" : String(slot)
}

function parseMonitorBlocks(text) {
  const next = {}
  const lines = String(text || "").split("\n")
  for (let i = 0; i < lines.length; i++) {
    const fields = lines[i].split("\t")
    if (fields.length >= 3 && fields[1] !== "") {
      const parsed = parseInt(fields[0], 10)
      if (!isNaN(parsed)) next[fields[1]] = parsed
    }
  }
  return next
}

function parseWorkspaceMode(workspaceText, defaultText, tiledLayout) {
  const wsMatch = String(workspaceText || "").match(/mode\s*=\s*"([a-z]+)"/)
  if (wsMatch && wsMatch[1]) return wsMatch[1]

  const defMatch = String(defaultText || "").match(/default\s*=\s*"([a-z]+)"/)
  if (defMatch && defMatch[1]) return defMatch[1]

  const tiled = String(tiledLayout || "").trim()
  return tiled !== "" ? tiled : "dwindle"
}

function modeGlyph(mode) {
  if (mode === "scrolling") return "󰝥"
  if (mode === "floating") return "󰔶"
  return "󱓻"
}

function isSpecialWorkspace(ws) {
  if (!ws) return false
  const name = String(ws.name || "")
  if (ws.id < 0 || name.indexOf("special") === 0) {
    return name !== "special:minimized"
  }
  return false
}

// Encode an arbitrary string as a double-quoted Lua string literal so
// compositor-provided names cannot break out of quotes in Hyprland Lua expressions.
function luaQuote(value) {
  const s = String(value === undefined || value === null ? "" : value)
  let out = "\""
  for (let i = 0; i < s.length; i++) {
    const ch = s.charAt(i)
    const code = s.charCodeAt(i)
    if (ch === "\\") out += "\\\\"
    else if (ch === "\"") out += "\\\""
    else if (code === 10) out += "\\n"
    else if (code === 13) out += "\\r"
    else if (code === 9) out += "\\t"
    else if (code < 32 || code === 127) {
      out += "\\" + ("000" + String(code)).slice(-3)
    } else {
      out += ch
    }
  }
  out += "\""
  return out
}

// Neutralize control characters and HTML-like markup before sending dynamic
// window titles or workspace names into shared tooltip/notification sinks.
function sanitizeText(value, maxLen) {
  const limit = maxLen > 0 ? maxLen : 80
  let s = String(value || "").replace(/[\u0000-\u001F\u007F]+/g, " ").replace(/&/g, " ").replace(/[<>]/g, "")
  s = s.replace(/\s+/g, " ").trim()
  if (s.length > limit) s = s.slice(0, limit - 1) + "…"
  return s
}

function computeVisibleWorkspaceIds(options) {
  const workspaces = options.workspaces || []
  const monitorName = String(options.monitorName || "")
  const block = Number(options.block || 0)
  const slots = Number(options.slots || 10)
  const base = block * slots

  const activeId = Number(options.activeId || -1)
  const focusedId = Number(options.focusedId || -1)
  const hideEmpty = options.hideEmpty === true
  const dynamicMode = options.dynamic !== false
  const minWs = Math.max(1, Math.min(slots, Number(options.minWorkspaces || 2)))
  const maxWs = Math.max(minWs, Math.min(slots, Number(options.maxWorkspaces || slots)))

  const guests = []
  const guestSeen = {}
  const occupiedSlots = {}
  let maxSlot = 1

  for (let i = 0; i < workspaces.length; i++) {
    const ws = workspaces[i]
    if (!ws || ws.id <= 0) continue

    const hasWindows = !!(ws.toplevels && ws.toplevels.values && ws.toplevels.values.length > 0)
    const isUrgent = !!ws.urgent
    const wsMonitorName = ws.monitor ? String(ws.monitor.name || "") : ""
    const inBlock = blockOf(ws.id, slots) === block

    if (inBlock) {
      const slot = slotOf(ws.id, slots)
      if (hasWindows || isUrgent || ws.id === activeId || ws.id === focusedId) {
        occupiedSlots[slot] = true
        if (slot > maxSlot) maxSlot = slot
      }
    } else if (monitorName !== "" && wsMonitorName === monitorName) {
      if ((hasWindows || isUrgent || ws.id === activeId || ws.id === focusedId) && !guestSeen[ws.id]) {
        guests.push(ws.id)
        guestSeen[ws.id] = true
      }
    }
  }

  if (activeId > 0 && blockOf(activeId, slots) === block) {
    const activeSlot = slotOf(activeId, slots)
    occupiedSlots[activeSlot] = true
    if (activeSlot > maxSlot) maxSlot = activeSlot
  } else if (activeId > 0 && !guestSeen[activeId]) {
    guests.push(activeId)
    guestSeen[activeId] = true
  }

  guests.sort(function(a, b) { return a - b })

  if (hideEmpty) {
    const visible = []
    for (let s = 1; s <= slots; s++) {
      if (occupiedSlots[s]) visible.push(base + s)
    }
    if (visible.length === 0 && guests.length === 0) {
      visible.push(base + 1)
    }
    return visible.concat(guests)
  }

  let count = dynamicMode ? Math.max(minWs, maxSlot + 1) : Math.max(minWs, maxSlot)
  if (count > maxWs) count = maxWs

  const ids = []
  for (let j = 1; j <= count; j++) {
    ids.push(base + j)
  }
  return ids.concat(guests)
}
