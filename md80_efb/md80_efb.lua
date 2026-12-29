-- MD-80 EFB 1.0 for the Rotate MD-80 (X-Plane 12, FlyWithLua NG+)
-- By Thorbjoern Schoenbeck (tristan2202). Free for non-commercial use, see LICENSE.txt.
-- Writes a small file every 2 seconds that the EFB page in AviTab Browser reads.
-- It changes nothing by itself. The buttons on the Ground page run the commands listed under ACTIONS below, and nothing else.
if MD80_EFB_LOADED then return end -- an older copy in the Scripts folder is already running
MD80_EFB_LOADED = true
-- Works as Scripts/md80_efb.lua and as Scripts/md80_efb/md80_efb.lua
local DIR = CURRENT_SCRIPT_DIRECTORY or SCRIPT_DIRECTORY
if not DIR:find("md80_efb[/\\]$") then DIR = DIR .. "md80_efb/" end
local OUT = DIR .. "state.js"
local refs, n, skip = {}, 0, false

local function ref(name)
  if not refs[name] then refs[name] = XPLMFindDataRef(name) end
  return refs[name]
end
local function f(name) local r = ref(name); if r then return XPLMGetDataf(r) end end
local function d(name) local r = ref(name); if r then return XPLMGetDatad(r) end end
local function fa(name, i) -- one element of a float array
  local r = ref(name); if not r then return nil end
  local t = XPLMGetDatavf(r, i, 1)
  return t and t[i]
end
local function num(x) -- JSON number or null
  if type(x) ~= "number" or x ~= x or x == math.huge or x == -math.huge then return "null" end
  return (string.format("%.4f", x):gsub(",", "."))
end

local function str(name, max, allowed) -- text dataref, reduced to safe characters
  local r = XPLMGetDatab and ref(name)
  local t = r and XPLMGetDatab(r, 0, max)
  return type(t) == "string" and (t:gsub("%z.*", ""):gsub("[^" .. allowed .. "]", "")) or ""
end

-- Ask simbrief_hub for the latest plan when the tablet returns from SimBrief to the EFB,
-- or when the EFB page reloads itself with ?fetch=<number> (its refresh button).
local last_url, last_ask, asked_at, asked_seq = "", "", nil, 0
local function seqno()
  local r = ref("sbh/seqno")
  return r and XPLMGetDatai(r) or -1
end
local function fetch_state() -- "", "busy" or "fail"
  local seq = seqno()
  if seq < 0 then return "none" end
  local url = str("avitab_browser/url", 400, "%w%p")
  local ask = url:match("md80_efb.*[?&]fetch=(%d+)") or last_ask
  if (url:find("md80_efb", 1, true) and last_url:find("simbrief.com", 1, true)) or ask ~= last_ask then
    command_once("sbh/fetch")
    asked_at, asked_seq = os.time(), seq
  end
  last_url, last_ask = url, ask
  if asked_at and seq ~= asked_seq then asked_at = nil end
  if not asked_at then return "" end
  return os.time() - asked_at < 25 and "busy" or "fail"
end

-- Flight plan from the optional simbrief_hub plugin, and X-Plane's METAR for its destination (once a minute)
local reports, watch = {}, {} -- watch: airports the page wants METARs for
local function metar(icao)
  local m, now = reports[icao], os.time()
  if XPLMGetMETARForAirport and (not m or now - m.at >= 60) then
    local t = (XPLMGetMETARForAirport(icao) or ""):gsub("[^%w%s/+%-]", ""):gsub("%s+", " "):sub(1, 250)
    m = {at = now, text = t}
    reports[icao] = m
  end
  return m and m.text or ""
end
-- Route from the destination to the SimBrief alternate, without speeds, levels, SID and STAR names
local function alt_route()
  local w = {}
  for t in str("sbh/alt_route", 1500, "%w /"):gmatch("%S+") do
    t = t:gsub("/.*", "")
    if t:find("^%w+$") and not t:find("^%u%u%u+%d%u$") and not t:find("^%u%u%u%u+%d$") and t ~= str("sbh/destination", 8, "%w") and t ~= str("sbh/alternate", 8, "%w") then w[#w + 1] = t end
  end
  for x = #w, 1, -1 do if w[x] == "DCT" and (x == #w or w[x + 1] == "DCT") then table.remove(w, x) end end
  return table.concat(w, " ")
end
local function plan()
  local org, dst = str("sbh/origin", 8, "%w"), str("sbh/destination", 8, "%w")
  if #dst ~= 4 then return "null" end
  return string.format('{org:"%s",orw:"%s",dst:"%s",drw:"%s",metar:"%s",alt:"%s",via:"%s"}',
    org, str("sbh/origin_rwy", 8, "%w"), dst, str("sbh/destination_rwy", 8, "%w"), metar(dst), str("sbh/alternate", 8, "%w"), alt_route())
end

-- Ground page. The page sends a button name to a tiny server that only this PC can reach (127.0.0.1).
-- Every request needs the random key from state.js, which web pages cannot read.
-- Each entry: button name = commands to try in this order. Commands that are not installed hide the button.
local ACTIONS = {
  gpu = {"Rotate/md80/electrical/GPU_power_request_toggle"},
  air = {"Rotate/md80/air/gps_request_toggle"},
  fwd1 = {"Rotate/md80/doors/main_cabin_door_open"}, fwd0 = {"Rotate/md80/doors/main_cabin_door_close"},
  aft1 = {"Rotate/md80/doors/back_cabin_door_open"}, aft0 = {"Rotate/md80/doors/back_cabin_door_close"},
  cargo1 = {"Rotate/md80/doors/load_door_open"}, cargo0 = {"Rotate/md80/doors/load_door_close"},
  jet = {"sim/ground_ops/jetway"}, -- openSAM intercepts this one, for its own and for X-Plane jetways,
  plan = {"BetterPushback/start_planner"}, push = {"BetterPushback/start", "sim/ground_ops/pushback_straight"},
  slm_sb = {"SimLoadManager/ImportSimbrief"}, slm_load = {"SimLoadManager/StartLoading"},
  slm_turn = {"SimLoadManager/StartTurnaround"}, slm_ron = {"SimLoadManager/StartRON"},
  slm_reset = {"SimLoadManager/Reset"}, slm_win = {"SimLoadManager/ToggleWindow"},
}
local ANYTIME = {slm_win = true, slm_sb = true}
local NAMES = {}
for k in pairs(ACTIONS) do NAMES[#NAMES + 1] = k end
table.sort(NAMES)

local function find_command(name)
  for _, c in ipairs(ACTIONS[name]) do if XPLMFindCommand(c) then return c end end
end
local function i(name) local r = ref(name); if r then return XPLMGetDatai(r) end end
local function parked() -- on the ground and not moving
  return i("sim/flightmodel/failures/onground_any") == 1 and math.abs(f("sim/flightmodel/position/groundspeed") or 9) < 0.3
end

-- Ground power and ground air: Rotate's names for "connected" are not documented, so the script finds the right value itself.
-- It compares these before and after a button press and keeps the first one that switches between zero and not zero.
local SENSE = {
  gpu = {"Rotate/md80/electrical/GPU_power_on", "Rotate/md80/electrical/GPU_power_request", "Rotate/md80/electrical/GPU_power_available",
    "Rotate/md80/electrical/GPU_power_connected", "Rotate/md80/electrical/GPU_available", "Rotate/md80/electrical/GPU_power",
    "Rotate/md80/electrical/GPU_connected", "Rotate/md80/electrical/GPU_on",
    "sim/cockpit/electrical/gpu_on", "sim/cockpit2/electrical/GPU_generator_volts", "sim/cockpit2/electrical/GPU_generator_on"},
  air = {"Rotate/md80/air/gps_request", "Rotate/md80/air/gps_on", "Rotate/md80/air/gps_available", "Rotate/md80/air/gps_connected",
    "Rotate/md80/air/gps_power_request", "Rotate/md80/air/GPS_on", "Rotate/md80/air/GPS_available",
    "sim/cockpit2/bleedair/actuators/gpu_bleed", "sim/cockpit2/bleedair/indicators/bleed_available_center"},
}
local FOUND = DIR .. "found.txt"
local sensed, before, sense_at = {}, {}, {}
do
  local h = io.open(FOUND)
  if h then
    for line in h:lines() do local k, r = line:match("^(%l+)=(%S+)"); if k and SENSE[k] then sensed[k] = r end end
    h:close()
  end
end
local function on(name) -- 1, 0 or nil when it does not exist
  local r = ref(name)
  if r then return (XPLMGetDatai(r) ~= 0 or math.abs(XPLMGetDataf(r)) > 0.01) and 1 or 0 end
end
local function sense_start(k)
  if not SENSE[k] or sensed[k] then return end
  before[k], sense_at[k] = {}, os.time() + 4
  for _, c in ipairs(SENSE[k]) do before[k][c] = on(c) end
end
local function sense_check()
  for k, at in pairs(sense_at) do
    if os.time() >= at then
      sense_at[k] = nil
      local h = io.open(FOUND, "a")
      for _, c in ipairs(SENSE[k]) do
        local now = on(c)
        if now and before[k][c] and h then h:write("# " .. k .. " " .. c .. " " .. before[k][c] .. " > " .. now .. "\n") end
        if not sensed[k] and now and before[k][c] and now ~= before[k][c] then
          sensed[k] = c
          if h then h:write(k .. "=" .. c .. "\n") end
        end
      end
      if h then h:close() end
      break
    end
  end
end

local server, port, key, client, buf, since, clock
do
  local ok, core = pcall(require, "socket.core")
  local t = ok and type(core) == "table" and core.tcp and core.tcp()
  if t and t:bind("127.0.0.1", 0) and t:listen(8) then
    t:settimeout(0)
    local _, p = t:getsockname()
    server, port, clock = t, p, core.gettime
    math.randomseed(os.time() + math.floor(os.clock() * 1e6) % 1e6)
    key = ""
    for _ = 1, 24 do key = key .. string.char(96 + math.random(26)) end
  elseif logMsg then logMsg("MD-80 EFB: no local link, the Ground page buttons are off") end
end

function md80_efb_link()
  if not client then
    client = server:accept()
    if not client then return end
    client:settimeout(0)
    buf, since = "", clock()
  end
  local data, err, part = client:receive(1024)
  buf = buf .. (data or part or "")
  local k, name = buf:match("^GET /(%l+)/([%l%d_]+) HTTP/")
  if not buf:find("\r\n\r\n", 1, true) and err ~= "closed" and #buf < 8192 and clock() - since < 2 then return end
  local code = "403 Forbidden"
  local list = k == key and name:match("^wx_([%l%d_]+)$") -- the page asks for the METARs of these airports
  if list then
    watch = {}
    for icao in list:gmatch("%w%w%w%w") do if #watch < 20 then watch[#watch + 1] = icao:upper() end end
    code, skip = "204 No Content", true
  end
  if k == key and ACTIONS[name] then
    local c = find_command(name)
    if c and (ANYTIME[name] or parked()) then
      sense_start(name)
      command_once(c)
      code, skip = "204 No Content", true -- fresh data on the next write
    else code = "409 Conflict" end
  end
  client:send("HTTP/1.1 " .. code .. "\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
  client:close()
  client = nil
end

local function weather()
  local t = {}
  for _, icao in ipairs(watch) do t[#t + 1] = '"' .. icao .. '":"' .. metar(icao) .. '"' end
  return table.concat(t, ",")
end

local STEPS = {"crew_deplane", "deboarding", "cleaning", "crew_briefing", "catering", "boarding"}
local function ground()
  sense_check()
  local have = {}
  for _, name in ipairs(NAMES) do if find_command(name) then have[#have + 1] = name end end
  local s = string.format('{link:"%s",has:"%s",park:%s,fwd:%s,aft:%s,cargo:%s,jet:%s,bcn:%s,gpu:%s,air:%s',
    port and port .. "/" .. key or "", table.concat(have, " "), parked() and 1 or 0,
    num(f("Rotate/md80/doors/main_cabin_door_ratio")), num(f("Rotate/md80/doors/back_cabin_door_ratio")),
    num(f("Rotate/md80/doors/load_door_ratio")), num(i("opensam/jetway/status")), num(i("sim/cockpit2/switches/beacon_on")),
    num(sensed.gpu and on(sensed.gpu)), num(sensed.air and on(sensed.air)))
  local L = "SimLoadManager/"
  if ref(L .. "is_busy") then
    local now = {}
    for _, x in ipairs(STEPS) do if i(L .. x .. "_active") == 1 then now[#now + 1] = x end end
    if i(L .. "fuel_state") == 1 then now[#now + 1] = "fuel" end
    if i(L .. "cargo_state") == 1 then now[#now + 1] = "cargo" end
    s = s .. string.format(",slm:{now:'%s',busy:%s,mode:%s,pt:%s,pd:%s,pf:%s,cf:%s,ff:%s,ready:%s}",
      table.concat(now, " "), num(i(L .. "is_busy")), num(i(L .. "mode")), num(i(L .. "pax_total")), num(i(L .. "pax_done")),
      num(f(L .. "pax_fraction")), num(f(L .. "cargo_fraction")), num(f(L .. "fuel_fraction")),
      num(i(L .. "loadsheet_ready")))
  end
  return s .. "}"
end

function md80_efb_write()
  skip = not skip
  if skip then return end
  if not ref("Rotate/md80/instruments/speed_bugs_pilot") then return end -- other aircraft
  local qnh = f("sim/weather/aircraft/qnh_pas")
  if qnh and qnh > 80000 then qnh = qnh / 100 else
    qnh = f("sim/weather/barometer_sealevel_inhg"); qnh = qnh and qnh * 33.8639 end
  local ws = f("sim/weather/aircraft/wind_now_speed_msc")
  local wd = f("sim/weather/aircraft/wind_now_direction_degt")
  if ws and wd then ws = ws * 1.94384 else
    ws = f("sim/weather/wind_speed_kt"); wd = f("sim/weather/wind_direction_degt") end
  n = n + 1
  local b = {}
  for i = 0, 3 do b[#b + 1] = num(fa("Rotate/md80/instruments/speed_bugs_pilot", i)) end
  local g = ref("sim/flightmodel/failures/onground_any")
  local pf = fetch_state()
  local s = "EFB({n:" .. n
    .. ",kg:" .. num(f("sim/flightmodel/weight/m_total"))
    .. ",lat:" .. num(d("sim/flightmodel/position/latitude"))
    .. ",lon:" .. num(d("sim/flightmodel/position/longitude"))
    .. ",hdg:" .. num(f("sim/flightmodel/position/psi"))
    .. ",oat:" .. num(f("sim/cockpit2/temperature/outside_air_temp_degc"))
    .. ",qnh:" .. num(qnh) .. ",wd:" .. num(wd) .. ",ws:" .. num(ws)
    .. ",flap:" .. num(fa("sim/flightmodel2/wing/flap1_deg", 0))
    .. ",bugs:[" .. table.concat(b, ",") .. "]"
    .. ",gnd:" .. (g and tostring(XPLMGetDatai(g)) or "1")
    .. ",pf:\"" .. pf .. "\",ask:\"" .. last_ask .. "\",plan:" .. plan() .. ",wx:{" .. weather() .. "},g:" .. ground() .. "});\n"
  local h = io.open(OUT, "w")
  if h then h:write(s); h:close() end
end
do_often("md80_efb_write()")
if server then
  do_every_frame("md80_efb_link()")
  if do_on_exit then
    function md80_efb_stop() if client then client:close() end; server:close() end
    do_on_exit("md80_efb_stop()")
  end
end
