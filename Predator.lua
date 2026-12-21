-- Predator: MoP 5.4.8 signup and hunt UI.
-- Avoid C_Timer, C_Spell, SetColorTexture, and other post-MoP APIs.

PredatorDB = PredatorDB or {}
Predator = Predator or {}

BINDING_HEADER_PREDATOR = "Predator"

Predator.ZONES = {
    "Durotar",
    "Northern Barrens",
    "Southern Barrens",
    "Mulgore",
    "Orgrimmar",
    "Thunder Bluff",
    "Azshara",
    "Ashenvale",
    "Stonetalon Mountains",
    "Desolace",
    "Dustwallow Marsh",
    "Thousand Needles",
    "Feralas",
    "Tanaris",
    "Un'Goro Crater",
    "Silithus",
    "Felwood",
    "Winterspring",
    "Moonglade",
    "Teldrassil",
    "Darnassus",
    "Darkshore",
    "Azuremyst Isle",
    "Bloodmyst Isle",
    "The Exodar",
    "Westfall",
    "Elwynn Forest",
    "Stormwind City",
    "Redridge Mountains",
    "Duskwood",
    "Deadwind Pass",
    "Swamp of Sorrows",
    "Blasted Lands",
    "Burning Steppes",
    "Searing Gorge",
    "Badlands",
    "Loch Modan",
    "Wetlands",
    "Dun Morogh",
    "Ironforge",
    "Tirisfal Glades",
    "Undercity",
    "Silverpine Forest",
    "Hillsbrad Foothills",
    "Alterac Mountains",
    "The Hinterlands",
    "Arathi Highlands",
    "Western Plaguelands",
    "Eastern Plaguelands",
    "Northern Stranglethorn",
    "The Cape of Stranglethorn",
    "Eversong Woods",
    "Ghostlands",
    "Silvermoon City",
    "Isle of Quel'Danas",
    "Hellfire Peninsula",
    "Zangarmarsh",
    "Terokkar Forest",
    "Nagrand",
    "Blade's Edge Mountains",
    "Netherstorm",
    "Shadowmoon Valley",
    "Shattrath City",
    "Borean Tundra",
    "Howling Fjord",
    "Dragonblight",
    "Grizzly Hills",
    "Zul'Drak",
    "Sholazar Basin",
    "The Storm Peaks",
    "Icecrown",
    "Crystalsong Forest",
    "Wintergrasp",
    "Dalaran",
    "Mount Hyjal",
    "Deepholm",
    "Uldum",
    "Twilight Highlands",
    "Tol Barad",
    "Tol Barad Peninsula",
    "Kelp'thar Forest",
    "Shimmering Expanse",
    "Abyssal Depths",
    "The Jade Forest",
    "Valley of the Four Winds",
    "Krasarang Wilds",
    "Kun-Lai Summit",
    "Townlong Steppes",
    "Dread Wastes",
    "Vale of Eternal Blossoms",
    "Isle of Thunder",
    "Isle of Giants",
    "Timeless Isle",
    "Wandering Isle",
    "The Veiled Stair",
}

local ADDON_NAME = "Predator"
local MEDIA = "Interface\\AddOns\\Predator\\Media\\"
local FONT = MEDIA .. "UncialAntiqua-Regular.ttf"
local PREFIX = "|cffc39d48Predator|r"

local GOLD = { 0.765, 0.616, 0.282 }
local STONE = { 0.910, 0.878, 0.824 }
local MUTED = { 0.694, 0.655, 0.588 }

local FRAME_W, FRAME_H = 368, 508
local CONTENT_W = 292
local TITLE_FONT = "Fonts\\FRIZQT__.TTF"
local HUNT_ROWS = {
    { "app", "App" },
    { "server", "Server" },
    { "role", "Role" },
    { "class", "Class" },
    { "lock", "Queue lock" },
    { "kills", "Kills" },
    { "deaths", "Deaths" },
}
local HUNT_PULSE_SEC = 30
local HUNT_WARN_SEC = 4
local OK_COLOR = { 0.62, 0.78, 0.48 }
local DOWN_COLOR = { 0.82, 0.38, 0.30 }
local STATUS_ROWS = {
    { "signed", "Signed up" },
    { "bracket", "Bracket" },
    { "level", "Level" },
    { "group", "Group" },
    { "zone", "Zone" },
    { "position", "Position" },
    { "health", "Health" },
    { "lock", "Queue lock" },
}
local BRACKETS = {
    { id = 1, label = "Solo" },
    { id = 2, label = "Duo" },
    { id = 3, label = "Trio" },
    { id = 4, label = "4" },
    { id = 5, label = "5" },
}

local ui = {}
local lastHuntMessage = nil
local lastHuntText = nil
local lastStatusText = nil
local announceHuntMessage
local showPage

local function msg( ... )
    print( PREFIX .. ":", ... )
end

local LOCK_SEC = 300
local CLASS_LABELS = {
    WARRIOR = "Warrior",
    PALADIN = "Paladin",
    HUNTER = "Hunter",
    ROGUE = "Rogue",
    PRIEST = "Priest",
    DEATHKNIGHT = "Death Knight",
    SHAMAN = "Shaman",
    MAGE = "Mage",
    WARLOCK = "Warlock",
    MONK = "Monk",
    DRUID = "Druid",
}
local CLASS_BY_ID = {
    "Warrior",
    "Paladin",
    "Hunter",
    "Rogue",
    "Priest",
    "Death Knight",
    "Shaman",
    "Mage",
    "Warlock",
    "Monk",
    "Druid",
}

function Predator.ClassLabel( value )
    if type( value ) == "number" then
        return CLASS_BY_ID[ value ] or ""
    end
    local text = tostring( value or "" )
    if text == "" then
        return ""
    end
    local token = text:upper():gsub( "%s+", "" )
    if CLASS_LABELS[ token ] then
        return CLASS_LABELS[ token ]
    end
    return text
end

function Predator.PvPDropping()
    if IsPVPTimerRunning then
        return IsPVPTimerRunning() and true or false
    end
    local timer = GetPVPTimer and GetPVPTimer() or 301000
    return timer and timer > 0 and timer < 301000
end

function Predator.LockRemaining()
    local untilTime = tonumber( PredatorDB.lockUntil ) or 0
    if untilTime <= 0 then
        return 0
    end
    local left = untilTime - GetTime()
    if left <= 0 then
        PredatorDB.lockUntil = nil
        PredatorDB.forfeited = nil
        return 0
    end
    return math.ceil( left )
end

function Predator.MatchActive()
    local inbox = PredatorInbox or {}
    local role = tostring( inbox.role or "" ):lower()
    if role == "hunter" or role == "prey" then
        return true
    end
    local matchId = inbox.matchId
    return matchId ~= nil and matchId ~= ""
end

function Predator.EnableMatchPvP()
    if Predator.PvPDropping() then
        return
    end
    if SetPVP then
        SetPVP( 1 )
    end
end

function Predator.IsAfk()
    return UnitIsAFK and UnitIsAFK( "player" ) and true or false
end

function Predator.IsBanned()
    local inbox = PredatorInbox or {}
    return inbox.banned == true or inbox.banned == 1
end

function Predator.ForfeitMatch( reason )
    if PredatorDB.forfeited then
        return
    end
    PredatorDB.forfeited = true
    PredatorDB.signedUp = false
    PredatorDB.lockUntil = GetTime() + LOCK_SEC
    PredatorInbox = PredatorInbox or {}
    PredatorInbox.role = nil
    PredatorInbox.matchId = nil
    PredatorInbox.queued = false
    PredatorInbox.signedUp = false
    PredatorInbox.opponentClass = ""
    if reason == "afk" then
        PredatorInbox.message = "You went AFK. Hunt forfeited."
    elseif reason == "leave" then
        PredatorInbox.message = "You left the hunt."
    else
        PredatorInbox.message = "You turned off PvP. Queue locked for " .. LOCK_SEC .. "s."
    end
    announceHuntMessage( PredatorInbox.message )
    if Predator.Refresh then
        Predator.Refresh()
    end
end

function Predator.SyncMatchPvP()
    Predator.LockRemaining()
    if Predator.IsBanned() then
        PredatorDB.signedUp = false
        return
    end
    if Predator.MatchActive() then
        if Predator.IsAfk() then
            Predator.ForfeitMatch( "afk" )
            return
        end
        if Predator.PvPDropping() then
            Predator.ForfeitMatch( "pvp" )
            return
        end
        PredatorDB.forfeited = nil
        Predator.EnableMatchPvP()
    end
end

local function trim( text )
    return ( tostring( text or "" ) ):gsub( "^%s+", "" ):gsub( "%s+$", "" )
end

local function inboxFed()
    local inbox = PredatorInbox
    if type( inbox ) ~= "table" then
        return false
    end
    if inbox.seq ~= nil then
        return true
    end
    if type( inbox.message ) == "string" and inbox.message ~= "" then
        return true
    end
    if inbox.serverOk ~= nil or inbox.appOk ~= nil then
        return true
    end
    if inbox.role ~= nil or inbox.queued ~= nil or inbox.matchId ~= nil then
        return true
    end
    if inbox.signedUp ~= nil or inbox.kills ~= nil or inbox.deaths ~= nil or inbox.leaderboard ~= nil then
        return true
    end
    return false
end

local function inboxQueued( inbox )
    local queued = inbox and inbox.queued
    return queued == true or queued == 1 or queued == "1"
end

local function huntRoleLabel( inbox )
    local role = tostring( inbox.role or "" ):lower()
    if role == "hunter" then
        return "Hunter"
    end
    if role == "prey" then
        return "Prey"
    end
    if inboxQueued( inbox ) then
        return "Queued"
    end
    return "Idle"
end

local function linkLabel( ok )
    if ok then
        return "Ok"
    end
    return "Down"
end

local function isTrackingMessage( text )
    text = tostring( text or "" ):lower()
    if text:find( "yards", 1, true ) then
        return true
    end
    if text:find( "your prey is", 1, true ) or text:find( "your hunter is", 1, true ) then
        return true
    end
    if text:find( "hunter is in", 1, true ) or text:find( "being hunted", 1, true ) then
        return true
    end
    if text:find( "heading", 1, true ) then
        return true
    end
    return false
end

local function titleCaseDirection( direction )
    direction = tostring( direction or "" ):gsub( "_", " " )
    direction = direction:gsub( "(%a)([%w]*)", function( first, rest )
        return first:upper() .. rest:lower()
    end )
    return direction
end

function Predator.PublicHuntMessage()
    local inbox = PredatorInbox or {}
    local classLabel = Predator.ClassLabel( inbox.opponentClass )
    local role = tostring( inbox.role or "" ):lower()
    if role == "hunter" then
        if classLabel ~= "" then
            return "Hunting a " .. classLabel .. "."
        end
        return "Hunting."
    end
    if role == "prey" then
        if classLabel ~= "" then
            return "Hunted by a " .. classLabel .. "."
        end
        return "You're being hunted."
    end
    local message = tostring( inbox.message or "" )
    if isTrackingMessage( message ) then
        return "Hunt in progress."
    end
    if message == "" then
        return "Waiting for a hunt update."
    end
    return message
end

local function aboutYards( yards )
    yards = math.floor( ( tonumber( yards ) or 0 ) + 0.5 )
    if yards <= 0 then
        return 0
    end
    local rounded = math.floor( ( yards / 50 ) + 0.5 ) * 50
    if rounded < 50 then
        rounded = 50
    end
    return rounded
end

function Predator.HuntPulseText()
    if not Predator.MatchActive or not Predator.MatchActive() then
        return nil
    end
    local inbox = PredatorInbox or {}
    local yards = math.floor( ( tonumber( inbox.yards ) or 0 ) + 0.5 )
    local direction = tostring( inbox.direction or "" ):gsub( "_", " " ):lower()
    if direction == "nearby" then
        return "They are nearby."
    end
    if direction == "" then
        direction = tostring( inbox.lastDirection or "" ):gsub( "_", " " ):lower()
    end
    if yards <= 0 or direction == "" or direction == "nearby" then
        return nil
    end
    return "About " .. aboutYards( yards ) .. " yards " .. titleCaseDirection( direction )
end

function Predator.ShowHuntWarning( text )
    text = tostring( text or "" )
    if text == "" then
        return
    end
    if RaidNotice_AddMessage and RaidWarningFrame and ChatTypeInfo and ChatTypeInfo[ "RAID_WARNING" ] then
        RaidNotice_AddMessage( RaidWarningFrame, text, ChatTypeInfo[ "RAID_WARNING" ], HUNT_WARN_SEC )
    end
    if PlaySound then
        PlaySound( "RaidWarning" )
    end
end

announceHuntMessage = function( text )
    text = tostring( text or "" )
    if text == "" or isTrackingMessage( text ) then
        lastHuntMessage = text
        return
    end
    if text ~= lastHuntMessage then
        lastHuntMessage = text
        msg( text )
    end
end

local function applyInboxSlash( payload )
    local seq, role, queued, matchId, kills, deaths, message =
        payload:match( "^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|(.*)$" )
    if seq == nil then
        msg( "inbox format: seq|role|queued|matchId|kills|deaths|message" )
        return
    end

    PredatorInbox = PredatorInbox or {}
    PredatorInbox.seq = tonumber( trim( seq ) ) or 0

    role = trim( role ):lower()
    if role == "" then
        PredatorInbox.role = nil
    else
        PredatorInbox.role = role
    end

    queued = trim( queued )
    PredatorInbox.queued = queued == "1" or queued:lower() == "true"

    matchId = trim( matchId )
    if matchId == "" then
        PredatorInbox.matchId = nil
    else
        PredatorInbox.matchId = matchId
    end

    PredatorInbox.kills = tonumber( trim( kills ) ) or 0
    PredatorInbox.deaths = tonumber( trim( deaths ) ) or 0
    PredatorInbox.message = message or ""
    announceHuntMessage( PredatorInbox.message )

    if Predator.Refresh then
        Predator.Refresh()
    end
end

local zonePending = nil
local zoneDigits = {}

local KEYBINDS = {
    { "SHIFT-F13", "PREDATOR_SIG_IDLE" },
    { "SHIFT-F14", "PREDATOR_SIG_QUEUED" },
    { "SHIFT-F15", "PREDATOR_SIG_HUNTED" },
    { "SHIFT-F16", "PREDATOR_SIG_PREY_ZONE" },
    { "SHIFT-F17", "PREDATOR_SIG_PREY_NEAR" },
    { "SHIFT-F18", "PREDATOR_SIG_HUNTER_NEAR" },
    { "SHIFT-F19", "PREDATOR_SIG_FORFEIT" },
    { "SHIFT-F20", "PREDATOR_SIG_LOCKED" },
    { "F13", "PREDATOR_SIG_PREY_N" },
    { "F14", "PREDATOR_SIG_PREY_NE" },
    { "F15", "PREDATOR_SIG_PREY_E" },
    { "F16", "PREDATOR_SIG_PREY_SE" },
    { "F17", "PREDATOR_SIG_PREY_S" },
    { "F18", "PREDATOR_SIG_PREY_SW" },
    { "F19", "PREDATOR_SIG_PREY_W" },
    { "F20", "PREDATOR_SIG_PREY_NW" },
    { "F21", "PREDATOR_SIG_HUNTER_N" },
    { "F22", "PREDATOR_SIG_HUNTER_NE" },
    { "F23", "PREDATOR_SIG_HUNTER_E" },
    { "F24", "PREDATOR_SIG_HUNTER_SE" },
    { "SHIFT-F21", "PREDATOR_SIG_HUNTER_S" },
    { "SHIFT-F22", "PREDATOR_SIG_HUNTER_SW" },
    { "SHIFT-F23", "PREDATOR_SIG_HUNTER_W" },
    { "SHIFT-F24", "PREDATOR_SIG_HUNTER_NW" },
    { "CTRL-F13", "PREDATOR_ZONE_0" },
    { "CTRL-F14", "PREDATOR_ZONE_1" },
    { "CTRL-F15", "PREDATOR_ZONE_2" },
    { "CTRL-F16", "PREDATOR_ZONE_3" },
    { "CTRL-F17", "PREDATOR_ZONE_4" },
    { "CTRL-F18", "PREDATOR_ZONE_5" },
    { "CTRL-F19", "PREDATOR_ZONE_6" },
    { "CTRL-F20", "PREDATOR_ZONE_7" },
}

local function clearZoneDigits()
    zonePending = nil
    zoneDigits = {}
end

local function zoneNameForIndex( index )
    index = tonumber( index ) or 0
    if index < 1 then
        return nil
    end
    local name = Predator.ZONES[ index ]
    if type( name ) == "string" and name ~= "" then
        return name
    end
    return nil
end

local function applyZoneIndex( index )
    local name = zoneNameForIndex( index )
    if zonePending == "prey_zone" then
        if name then
            PredatorInbox.opponentZone = name
            PredatorInbox.message = "Your prey is " .. name
        else
            PredatorInbox.opponentZone = ""
            PredatorInbox.message = "Your prey is in another zone"
        end
    elseif zonePending == "hunted" then
        if name then
            PredatorInbox.opponentZone = name
            PredatorInbox.message = "You're being hunted. Hunter is in " .. name
        else
            PredatorInbox.message = "You're being hunted"
        end
    end
    zonePending = "distance"
    zoneDigits = {}
    PredatorInbox.seq = ( tonumber( PredatorInbox.seq ) or 0 ) + 1
    if Predator.Refresh then
        Predator.Refresh()
    end
end

local function applyDistanceIndex( index )
    index = tonumber( index ) or 0
    local yards = index * 10
    PredatorInbox.yards = yards
    zonePending = "class"
    zoneDigits = {}
    PredatorInbox.seq = ( tonumber( PredatorInbox.seq ) or 0 ) + 1
    if Predator.Refresh then
        Predator.Refresh()
    end
end

local function applyClassIndex( index )
    index = tonumber( index ) or 0
    local label = Predator.ClassLabel( index )
    if label ~= "" then
        PredatorInbox.opponentClass = label
        local article = "a"
        if label:sub( 1, 1 ):lower():match( "[aeiou]" ) then
            article = "an"
        end
        announceHuntMessage( "Matched with " .. article .. " " .. label .. "." )
    end
    clearZoneDigits()
    PredatorInbox.seq = ( tonumber( PredatorInbox.seq ) or 0 ) + 1
    if Predator.Refresh then
        Predator.Refresh()
    end
end

function Predator_OnHuntSignal( signal )
    PredatorInbox = PredatorInbox or {}
    PredatorInbox.appOk = true
    signal = tostring( signal or "" )

    if signal == "idle" then
        clearZoneDigits()
        PredatorInbox.role = nil
        PredatorInbox.queued = false
        PredatorInbox.matchId = nil
        PredatorInbox.opponentZone = ""
        PredatorInbox.opponentClass = ""
        PredatorInbox.message = "Not signed up."
    elseif signal == "queued" then
        clearZoneDigits()
        PredatorInbox.role = nil
        PredatorInbox.matchId = nil
        PredatorInbox.queued = true
        PredatorInbox.opponentZone = ""
        PredatorInbox.opponentClass = ""
        PredatorInbox.message = "Queued. Waiting for a match."
    elseif signal == "locked" then
        clearZoneDigits()
        PredatorInbox.role = nil
        PredatorInbox.matchId = nil
        PredatorInbox.queued = false
        PredatorInbox.opponentClass = ""
        local left = Predator.LockRemaining()
        if left > 0 then
            PredatorInbox.message = "Queue locked for " .. left .. "s."
        else
            PredatorInbox.message = "Queue locked."
        end
    elseif signal == "forfeit" then
        clearZoneDigits()
        PredatorInbox.role = nil
        PredatorInbox.matchId = nil
        PredatorInbox.queued = false
        if Predator.IsBanned and Predator.IsBanned() then
            PredatorInbox.message = "Banned from Predator."
        elseif Predator.LockRemaining() > 0 or PredatorDB.forfeited then
            if not PredatorInbox.message or PredatorInbox.message == "" or PredatorInbox.message == "You're being hunted" then
                local left = Predator.LockRemaining()
                PredatorInbox.message = "Hunt forfeited. Queue locked for " .. math.max( left, 1 ) .. "s."
            end
        else
            local label = Predator.ClassLabel( PredatorInbox.opponentClass )
            if label ~= "" then
                PredatorInbox.message = "The " .. label .. " forfeited."
            else
                PredatorInbox.message = "Your opponent forfeited."
            end
            PredatorInbox.opponentClass = ""
        end
    elseif signal == "hunted" then
        clearZoneDigits()
        PredatorInbox.role = "prey"
        PredatorInbox.queued = false
        PredatorInbox.matchId = PredatorInbox.matchId or "live"
        PredatorInbox.opponentZone = ""
        PredatorInbox.message = "You're being hunted"
        zonePending = "hunted"
        Predator.EnableMatchPvP()
        if showPage then
            showPage( "hunt" )
        end
    elseif signal == "prey_zone" then
        clearZoneDigits()
        PredatorInbox.role = "hunter"
        PredatorInbox.queued = false
        PredatorInbox.matchId = PredatorInbox.matchId or "live"
        PredatorInbox.opponentZone = ""
        PredatorInbox.message = "Your prey is in another zone"
        zonePending = "prey_zone"
        Predator.EnableMatchPvP()
        if showPage then
            showPage( "hunt" )
        end
    elseif signal == "prey_near" then
        clearZoneDigits()
        PredatorInbox.role = "hunter"
        PredatorInbox.queued = false
        PredatorInbox.matchId = PredatorInbox.matchId or "live"
        PredatorInbox.direction = "nearby"
        PredatorInbox.message = Predator.PublicHuntMessage()
        zonePending = "distance"
        Predator.EnableMatchPvP()
        if showPage then
            showPage( "hunt" )
        end
    elseif signal == "hunter_near" then
        clearZoneDigits()
        PredatorInbox.role = "prey"
        PredatorInbox.queued = false
        PredatorInbox.matchId = PredatorInbox.matchId or "live"
        PredatorInbox.direction = "nearby"
        PredatorInbox.message = Predator.PublicHuntMessage()
        zonePending = "distance"
        Predator.EnableMatchPvP()
        if showPage then
            showPage( "hunt" )
        end
    elseif signal:sub( 1, 5 ) == "prey_" then
        clearZoneDigits()
        PredatorInbox.role = "hunter"
        PredatorInbox.queued = false
        PredatorInbox.matchId = PredatorInbox.matchId or "live"
        PredatorInbox.direction = signal:sub( 6 ):gsub( "_", " " )
        PredatorInbox.lastDirection = PredatorInbox.direction
        PredatorInbox.message = Predator.PublicHuntMessage()
        zonePending = "distance"
        Predator.EnableMatchPvP()
        if showPage then
            showPage( "hunt" )
        end
    elseif signal:sub( 1, 7 ) == "hunter_" then
        clearZoneDigits()
        PredatorInbox.role = "prey"
        PredatorInbox.queued = false
        PredatorInbox.matchId = PredatorInbox.matchId or "live"
        PredatorInbox.direction = signal:sub( 8 ):gsub( "_", " " )
        PredatorInbox.lastDirection = PredatorInbox.direction
        PredatorInbox.message = Predator.PublicHuntMessage()
        zonePending = "distance"
        Predator.EnableMatchPvP()
        if showPage then
            showPage( "hunt" )
        end
    else
        return
    end

    PredatorInbox.seq = ( tonumber( PredatorInbox.seq ) or 0 ) + 1
    announceHuntMessage( PredatorInbox.message )
    if Predator.Refresh then
        Predator.Refresh()
    end
end

function Predator_OnZoneDigit( digit )
    digit = tonumber( digit )
    if digit == nil or digit < 0 or digit > 7 then
        return
    end
    if not zonePending then
        return
    end
    PredatorInbox = PredatorInbox or {}
    zoneDigits[ #zoneDigits + 1 ] = digit
    if #zoneDigits < 3 then
        return
    end
    local index = zoneDigits[ 1 ] * 64 + zoneDigits[ 2 ] * 8 + zoneDigits[ 3 ]
    if zonePending == "distance" then
        applyDistanceIndex( index )
        return
    end
    if zonePending == "class" then
        applyClassIndex( index )
        return
    end
    applyZoneIndex( index )
end

local function bindHuntKeys()
    if InCombatLockdown and InCombatLockdown() then
        return false
    end
    for i = 1, #KEYBINDS do
        SetBinding( KEYBINDS[ i ][ 1 ], KEYBINDS[ i ][ 2 ] )
    end
    if SaveBindings and GetCurrentBindingSet then
        SaveBindings( GetCurrentBindingSet() )
    end
    return true
end

local COMPASS_NORTH = {
    north = 0,
    north_east = 0.785398,
    east = 1.570796,
    south_east = 2.356194,
    south = 3.141593,
    south_west = 3.926991,
    west = 4.712389,
    north_west = 5.497787,
}

function Predator.RelativeHunt( direction )
    direction = tostring( direction or "" ):gsub( " ", "_" )
    local bearing = COMPASS_NORTH[ direction ]
    if not bearing or not GetPlayerFacing then
        return nil
    end
    local facing = GetPlayerFacing()
    if not facing then
        return nil
    end
    -- GetPlayerFacing is 0 north, increasing counterclockwise.
    -- Compass bearings above increase clockwise from north.
    local facingClockwise = ( math.pi * 2 - facing ) % ( math.pi * 2 )
    local delta = ( bearing - facingClockwise + math.pi ) % ( math.pi * 2 ) - math.pi
    local absDelta = math.abs( delta )
    if absDelta <= 0.39 then
        return "ahead"
    end
    if absDelta >= 2.75 then
        return "behind"
    end
    if delta > 0 then
        return "right"
    end
    return "left"
end

local function huntState()
    local inbox = PredatorInbox or {}
    local fed = inboxFed()
    local classLabel = Predator.ClassLabel( inbox.opponentClass )
    local lockLeft = Predator.LockRemaining()
    local message
    if not fed then
        message = "The Predator app is not feeding hunt state yet. Keep it running, then sign up on the Queue tab."
    else
        message = Predator.PublicHuntMessage()
    end
    return {
        app = fed and linkLabel( inbox.appOk ) or "Down",
        server = fed and linkLabel( inbox.serverOk ) or "Down",
        role = fed and huntRoleLabel( inbox ) or "Idle",
        class = classLabel ~= "" and classLabel or "—",
        lock = lockLeft > 0 and ( lockLeft .. "s" ) or "—",
        kills = tostring( inbox.kills or 0 ),
        deaths = tostring( inbox.deaths or 0 ),
        message = message,
        appOk = fed and inbox.appOk and true or false,
        serverOk = fed and inbox.serverOk and true or false,
    }
end

local function applyTitleFont( fs, size )
    local ok = fs:SetFont( TITLE_FONT, size or 20, "" )
    if not ok then
        fs:SetFontObject( GameFontNormalLarge )
        local face = GameFontNormalLarge:GetFont()
        if face then
            fs:SetFont( face, size or 20, "" )
        end
    end
end

local function applyBodyFont( fs, size )
    fs:SetFontObject( GameFontHighlight )
    local face = GameFontHighlight:GetFont()
    if face then
        fs:SetFont( face, size or 12, "" )
    end
end

local function paint( fs, color )
    fs:SetTextColor( color[1], color[2], color[3] )
end

local function media( name )
    return MEDIA .. name
end

local function makeTexture( parent, layer, file )
    local tex = parent:CreateTexture( nil, layer or "ARTWORK" )
    tex:SetTexture( media( file ) )
    return tex
end

local function makeButton( parent, label, gold, width )
    local btn = CreateFrame( "Button", nil, parent )
    btn:SetSize( width or 120, 28 )

    local tex = btn:CreateTexture( nil, "BACKGROUND" )
    tex:SetAllPoints()
    btn.tex = tex
    btn.idle = gold and "button-gold.tga" or "button.tga"
    btn.hover = gold and "button-gold-hover.tga" or "button-hover.tga"
    tex:SetTexture( media( btn.idle ) )

    local fs = btn:CreateFontString( nil, "OVERLAY" )
    fs:SetPoint( "CENTER", 0, 1 )
    applyBodyFont( fs, 12 )
    paint( fs, gold and { 0.12, 0.09, 0.05 } or STONE )
    fs:SetText( label )
    btn.label = fs

    btn:SetScript( "OnEnter", function( self )
        self.tex:SetTexture( media( self.hover ) )
    end )
    btn:SetScript( "OnLeave", function( self )
        self.tex:SetTexture( media( self.idle ) )
    end )
    return btn
end

local function saveFramePosition( frame )
    local point, _, relPoint, x, y = frame:GetPoint( 1 )
    PredatorDB.frame = {
        point = point or "CENTER",
        relPoint = relPoint or "CENTER",
        x = x or 0,
        y = y or 0,
    }
end

local function restoreFramePosition( frame )
    local pos = PredatorDB.frame
    frame:ClearAllPoints()
    if pos and pos.point then
        frame:SetPoint( pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0 )
    else
        frame:SetPoint( "CENTER", UIParent, "CENTER", 0, 40 )
    end
end

local function setShown( shown )
    PredatorDB.shown = shown and true or false
    if not ui.frame then
        return
    end
    if shown then
        ui.frame:Show()
    else
        ui.frame:Hide()
    end
end

local function currentGroupSize()
    if Predator.Collect then
        return Predator.Collect().groupSize or 1
    end
    local n = GetNumGroupMembers and GetNumGroupMembers() or 0
    if n < 1 then
        return 1
    end
    return n
end

local function setBracket( bracket )
    PredatorDB.bracket = bracket
    if ui.bracketButtons then
        for id, btn in pairs( ui.bracketButtons ) do
            if id == bracket then
                btn.tex:SetTexture( media( "button-gold.tga" ) )
                paint( btn.label, { 0.12, 0.09, 0.05 } )
            else
                btn.tex:SetTexture( media( "button.tga" ) )
                paint( btn.label, STONE )
            end
        end
    end
    if Predator.Refresh then
        Predator.Refresh()
    end
end

local JOIN_PREFIX = "PREDATOR"
local JOIN_TIMEOUT = 30
local joinVote = nil

local function playerKey( name )
    name = tostring( name or "" )
    name = name:match( "^([^%-]+)" ) or name
    return name:lower()
end

local function groupChannel()
    if ( IsInRaid and IsInRaid() ) or ( GetNumRaidMembers and ( GetNumRaidMembers() or 0 ) > 0 ) then
        return "RAID"
    end
    return "PARTY"
end

local function isGroupLeader()
    if currentGroupSize() <= 1 then
        return true
    end
    if UnitIsGroupLeader then
        return UnitIsGroupLeader( "player" ) and true or false
    end
    if IsPartyLeader then
        return IsPartyLeader() and true or false
    end
    return false
end

local function groupMemberNames()
    local names = {}
    local seen = {}
    local function add( name )
        local key = playerKey( name )
        if key ~= "" and not seen[ key ] then
            seen[ key ] = true
            names[ #names + 1 ] = key
        end
    end
    add( UnitName( "player" ) )
    if ( GetNumRaidMembers and ( GetNumRaidMembers() or 0 ) > 0 ) then
        for i = 1, GetNumRaidMembers() do
            add( UnitName( "raid" .. i ) )
        end
    else
        local party = GetNumPartyMembers and GetNumPartyMembers() or 0
        for i = 1, party do
            add( UnitName( "party" .. i ) )
        end
    end
    table.sort( names )
    return names
end

local function senderIsLeader( sender )
    local key = playerKey( sender )
    if key == "" then
        return false
    end
    if key == playerKey( UnitName( "player" ) ) then
        return isGroupLeader()
    end
    if ( GetNumRaidMembers and ( GetNumRaidMembers() or 0 ) > 0 ) then
        for i = 1, GetNumRaidMembers() do
            local unit = "raid" .. i
            if playerKey( UnitName( unit ) ) == key then
                return UnitIsGroupLeader and UnitIsGroupLeader( unit ) and true or false
            end
        end
        return false
    end
    local party = GetNumPartyMembers and GetNumPartyMembers() or 0
    for i = 1, party do
        local unit = "party" .. i
        if playerKey( UnitName( unit ) ) == key then
            return UnitIsGroupLeader and UnitIsGroupLeader( unit ) and true or false
        end
    end
    return false
end

local function sendJoin( text )
    if SendAddonMessage and currentGroupSize() > 1 then
        SendAddonMessage( JOIN_PREFIX, text, groupChannel() )
    end
end

local function hideJoinPopup()
    if joinVote then
        joinVote.closing = true
    end
    if StaticPopup_Hide then
        StaticPopup_Hide( "PREDATOR_GROUP_JOIN" )
    end
end

local function clearJoinVote()
    hideJoinPopup()
    joinVote = nil
    if Predator.Refresh then
        Predator.Refresh()
    end
end

local function completeSignUp( bracket )
    PredatorDB.bracket = bracket or PredatorDB.bracket or 1
    PredatorDB.signedUp = true
    msg( "signed up for", PredatorDB.bracket .. " v " .. PredatorDB.bracket )
    if Predator.Refresh then
        Predator.Refresh()
    end
end

local function failJoin( reason, broadcast )
    if not joinVote then
        return
    end
    local id = joinVote.id
    local leader = joinVote.leader
    clearJoinVote()
    PredatorDB.signedUp = false
    if broadcast and leader then
        sendJoin( "JOINFAIL|" .. id .. "|" .. tostring( reason or "declined" ) )
    end
    msg( reason or "group join cancelled" )
end

local function allAccepted()
    if not joinVote or not joinVote.leader then
        return false
    end
    for i = 1, #joinVote.needed do
        if not joinVote.accepted[ joinVote.needed[ i ] ] then
            return false
        end
    end
    return #joinVote.needed > 0
end

local function finishJoinIfReady()
    if not allAccepted() then
        return
    end
    local id = joinVote.id
    local bracket = joinVote.bracket
    sendJoin( "JOINOK|" .. id .. "|" .. bracket )
    clearJoinVote()
    completeSignUp( bracket )
end

local function showJoinPopup( bracket )
    if not StaticPopupDialogs then
        return
    end
    local label = tostring( bracket ) .. "v" .. tostring( bracket )
    StaticPopupDialogs[ "PREDATOR_GROUP_JOIN" ] = StaticPopupDialogs[ "PREDATOR_GROUP_JOIN" ] or {
        text = "Join the Predator %s queue?",
        button1 = "Accept",
        button2 = "Decline",
        OnAccept = function()
            if Predator.AcceptJoin then
                Predator.AcceptJoin()
            end
        end,
        OnCancel = function( self, data, reason )
            if joinVote and joinVote.closing then
                return
            end
            if Predator.DeclineJoin then
                Predator.DeclineJoin( reason == "timeout" and "group join timed out" or "group join declined" )
            end
        end,
        timeout = JOIN_TIMEOUT,
        whileDead = 1,
        hideOnEscape = 1,
        preferredIndex = 3,
    }
    StaticPopup_Show( "PREDATOR_GROUP_JOIN", label )
end

function Predator.AcceptJoin()
    if not joinVote then
        return
    end
    joinVote.answered = true
    local me = playerKey( UnitName( "player" ) )
    if joinVote.leader then
        joinVote.accepted[ me ] = true
        finishJoinIfReady()
        if joinVote then
            msg( "waiting for the group to accept" )
            if Predator.Refresh then
                Predator.Refresh()
            end
        end
        return
    end
    sendJoin( "JOINYES|" .. joinVote.id )
    msg( "accepted Predator join, waiting for the group" )
    if Predator.Refresh then
        Predator.Refresh()
    end
end

function Predator.DeclineJoin( reason )
    if not joinVote or joinVote.closing then
        return
    end
    local id = joinVote.id
    if joinVote.leader then
        failJoin( reason or "group join declined", true )
        return
    end
    sendJoin( "JOINNO|" .. id )
    failJoin( reason or "group join declined", false )
end

local function startGroupJoin( bracket )
    if joinVote then
        msg( "already waiting on a group join" )
        return
    end
    local needed = groupMemberNames()
    if #needed ~= bracket then
        msg( "group size is", #needed, "but bracket is", bracket )
        return
    end
    joinVote = {
        id = tostring( math.floor( ( GetTime() or 0 ) * 1000 ) ) .. tostring( math.random( 100, 999 ) ),
        bracket = bracket,
        leader = true,
        needed = needed,
        accepted = {},
        expires = ( GetTime() or 0 ) + JOIN_TIMEOUT,
        answered = false,
        closing = false,
    }
    sendJoin( "JOINREQ|" .. joinVote.id .. "|" .. bracket .. "|" .. playerKey( UnitName( "player" ) ) )
    showJoinPopup( bracket )
    msg( "waiting for the group to accept" )
    if Predator.Refresh then
        Predator.Refresh()
    end
end

function Predator.HandleJoinMessage( prefix, message, channel, sender )
    if prefix ~= JOIN_PREFIX then
        return
    end
    message = tostring( message or "" )
    local kind, rest = message:match( "^([^|]+)|(.*)$" )
    if not kind then
        return
    end
    if kind == "JOINREQ" then
        local id, bracket, leaderName = rest:match( "^([^|]+)|([^|]+)|?(.*)$" )
        bracket = tonumber( bracket )
        if not id or not bracket or bracket < 2 or bracket > 5 then
            return
        end
        if not senderIsLeader( sender ) then
            return
        end
        if joinVote then
            return
        end
        if PredatorDB.signedUp or ( Predator.MatchActive and Predator.MatchActive() ) then
            SendAddonMessage( JOIN_PREFIX, "JOINNO|" .. id, groupChannel() )
            return
        end
        if Predator.IsBanned and Predator.IsBanned() then
            SendAddonMessage( JOIN_PREFIX, "JOINNO|" .. id, groupChannel() )
            return
        end
        if Predator.LockRemaining() > 0 then
            SendAddonMessage( JOIN_PREFIX, "JOINNO|" .. id, groupChannel() )
            return
        end
        joinVote = {
            id = id,
            bracket = bracket,
            leader = false,
            leaderName = leaderName,
            needed = groupMemberNames(),
            accepted = {},
            expires = ( GetTime() or 0 ) + JOIN_TIMEOUT,
            answered = false,
            closing = false,
        }
        showJoinPopup( bracket )
        msg( "Predator join request from the group leader" )
        if Predator.Refresh then
            Predator.Refresh()
        end
        return
    end
    if not joinVote then
        return
    end
    local id = rest:match( "^([^|]+)" )
    if id ~= joinVote.id then
        return
    end
    if kind == "JOINYES" and joinVote.leader then
        joinVote.accepted[ playerKey( sender ) ] = true
        finishJoinIfReady()
        return
    end
    if kind == "JOINNO" then
        failJoin( "group join declined", joinVote.leader )
        return
    end
    if kind == "JOINOK" then
        local bracket = tonumber( rest:match( "^[^|]+|(%d+)" ) ) or joinVote.bracket
        if not joinVote.answered and not joinVote.leader then
            failJoin( "group join cancelled", false )
            return
        end
        clearJoinVote()
        completeSignUp( bracket )
        return
    end
    if kind == "JOINFAIL" then
        local reason = rest:match( "^[^|]+|(.*)$" )
        failJoin( ( reason and reason ~= "" ) and reason or "group join cancelled", false )
    end
end

function Predator.TickJoinVote()
    if not joinVote then
        return
    end
    if ( GetTime() or 0 ) >= ( joinVote.expires or 0 ) then
        if joinVote.leader then
            failJoin( "group join timed out", true )
        else
            Predator.DeclineJoin( "group join timed out" )
        end
        return
    end
    local nowNames = table.concat( groupMemberNames(), "," )
    local needNames = table.concat( joinVote.needed or {}, "," )
    if nowNames ~= needNames then
        if joinVote.leader then
            failJoin( "group changed, join cancelled", true )
        else
            Predator.DeclineJoin( "group changed, join cancelled" )
        end
    end
end

local function signUp()
    if Predator.IsBanned and Predator.IsBanned() then
        msg( "banned from Predator" )
        return
    end
    local lockLeft = Predator.LockRemaining()
    if lockLeft > 0 then
        msg( "queue locked for", lockLeft .. "s" )
        return
    end
    if joinVote then
        msg( "waiting for the group to accept" )
        return
    end
    local level = UnitLevel( "player" ) or 0
    if level < 10 then
        msg( "Predator starts at level 10" )
        return
    end
    local bracket = PredatorDB.bracket or 1
    local size = currentGroupSize()
    if size ~= bracket then
        msg( "group size is", size, "but bracket is", bracket )
        return
    end
    if size > 1 then
        if not isGroupLeader() then
            msg( "only the group leader can start the join" )
            return
        end
        startGroupJoin( bracket )
        return
    end
    completeSignUp( bracket )
end

local function leaveQueue()
    if joinVote then
        if joinVote.leader then
            failJoin( "group join cancelled", true )
        else
            Predator.DeclineJoin( "group join declined" )
        end
        return
    end
    if Predator.MatchActive and Predator.MatchActive() then
        Predator.ForfeitMatch( "leave" )
        return
    end
    PredatorDB.signedUp = false
    msg( "left the Predator queue" )
    if Predator.Refresh then
        Predator.Refresh()
    end
end

function Predator.Refresh()
    if not ui.statusRows then
        return
    end
    if inboxFed() then
        local serverLock = tonumber( PredatorInbox.lockRemaining ) or 0
        if serverLock > 0 then
            PredatorDB.lockUntil = GetTime() + serverLock
        end
        if PredatorInbox.opponentClass and PredatorInbox.opponentClass ~= "" then
            PredatorInbox.opponentClass = Predator.ClassLabel( PredatorInbox.opponentClass )
        end
        if Predator.IsBanned and Predator.IsBanned() then
            PredatorDB.signedUp = false
        elseif Predator.MatchActive() then
            Predator.EnableMatchPvP()
        end
    end
    local snap = PredatorDB.telemetry or {}
    local signed = PredatorDB.signedUp and "Yes" or "No"
    local bracket = PredatorDB.bracket or 1
    local groupSize = snap.groupSize or currentGroupSize()
    local groupLabel = tostring( groupSize )
    if groupSize == 1 then
        groupLabel = "Solo"
    elseif groupSize == 2 then
        groupLabel = "Duo"
    elseif groupSize == 3 then
        groupLabel = "Trio"
    end
    local zone = tostring( snap.zone or GetRealZoneText() or "?" )
    local lockLeft = Predator.LockRemaining()
    local values = {
        signed = signed,
        bracket = bracket .. "v" .. bracket,
        level = tostring( snap.level or UnitLevel( "player" ) or "?" ),
        group = groupLabel,
        zone = zone,
        position = string.format( "%.2f, %.2f", snap.x or 0, snap.y or 0 ),
        health = tostring( snap.health or 0 ) .. "%",
        lock = lockLeft > 0 and ( lockLeft .. "s" ) or "",
    }
    local statusText = signed .. bracket .. values.level .. values.zone .. values.position .. values.health .. values.lock
    if Predator.MatchActive() then
        Predator.EnableMatchPvP()
    end
    if statusText ~= lastStatusText then
        lastStatusText = statusText
        if ui.statusRows then
            for i = 1, #ui.statusRows do
                local row = ui.statusRows[ i ]
                local value = values[ row.key ] or ""
                row.value:SetText( value )
                if row.key == "lock" then
                    if lockLeft > 0 and ui.page == "status" then
                        row.label:Show()
                        row.value:Show()
                    else
                        row.label:Hide()
                        row.value:Hide()
                    end
                end
            end
        end
    end
    if ui.huntRows then
        local hunt = huntState()
        local huntText = hunt.app .. hunt.server .. hunt.role .. hunt.class .. hunt.lock .. hunt.kills .. hunt.deaths .. hunt.message
        if huntText ~= lastHuntText then
            lastHuntText = huntText
            for i = 1, #ui.huntRows do
                local row = ui.huntRows[ i ]
                row.value:SetText( hunt[ row.key ] or "—" )
                if row.key == "app" then
                    paint( row.value, hunt.appOk and OK_COLOR or DOWN_COLOR )
                elseif row.key == "server" then
                    paint( row.value, hunt.serverOk and OK_COLOR or DOWN_COLOR )
                else
                    paint( row.value, STONE )
                end
            end
            if ui.huntMessage then
                ui.huntMessage:SetText( hunt.message )
            end
        end
    end
    if ui.signupBtn then
        if Predator.IsBanned and Predator.IsBanned() then
            ui.signupBtn.label:SetText( "Banned" )
        else
            if joinVote then
                ui.signupBtn.label:SetText( "Waiting" )
            else
                ui.signupBtn.label:SetText( PredatorDB.signedUp and "Leave" or "Join" )
            end
        end
    end
    if ui.rankRows then
        local board = ( PredatorInbox and PredatorInbox.leaderboard ) or {}
        local rankText = ""
        for i = 1, #ui.rankRows do
            local entry = board[ i ]
            local row = ui.rankRows[ i ]
            if type( entry ) == "table" then
                local line = tostring( entry.rank or i ) .. "   " .. tostring( entry.name or "?" ) .. "   " .. tostring( entry.kills or 0 )
                row.label:SetText( line )
                rankText = rankText .. line
            else
                row.label:SetText( i == 1 and "No ranked hunters yet." or "" )
            end
        end
        if ui.rankSelf then
            local inbox = PredatorInbox or {}
            local selfRank = tonumber( inbox.rank ) or 0
            local selfKills = tonumber( inbox.kills ) or 0
            if selfRank > 0 then
                ui.rankSelf:SetText( "Your rank: " .. selfRank .. "   Kills: " .. selfKills )
            else
                ui.rankSelf:SetText( "Your rank: —   Kills: " .. selfKills )
            end
        end
    end
end

local function hideRows( rows )
    if not rows then
        return
    end
    for i = 1, #rows do
        if rows[ i ].label then
            rows[ i ].label:Hide()
        end
        if rows[ i ].value then
            rows[ i ].value:Hide()
        end
    end
end

showPage = function( page )
    ui.page = page
    ui.tabStatus.active = page == "status"
    ui.tabHunt.active = page == "hunt"
    ui.tabRanks.active = page == "ranks"
    ui.tabStatus.tex:SetTexture( media( page == "status" and "tab-active.tga" or "tab.tga" ) )
    ui.tabHunt.tex:SetTexture( media( page == "hunt" and "tab-active.tga" or "tab.tga" ) )
    ui.tabRanks.tex:SetTexture( media( page == "ranks" and "tab-active.tga" or "tab.tga" ) )

    hideRows( ui.statusRows )
    hideRows( ui.huntRows )
    hideRows( ui.rankRows )
    if ui.huntMessage then
        ui.huntMessage:Hide()
    end
    if ui.rankSelf then
        ui.rankSelf:Hide()
    end
    ui.bracketBar:Hide()
    ui.signupBtn:Hide()

    if page == "hunt" then
        if ui.huntRows then
            for i = 1, #ui.huntRows do
                ui.huntRows[ i ].label:Show()
                ui.huntRows[ i ].value:Show()
            end
        end
        if ui.huntMessage then
            ui.huntMessage:Show()
        end
    elseif page == "ranks" then
        if ui.rankRows then
            for i = 1, #ui.rankRows do
                ui.rankRows[ i ].label:Show()
            end
        end
        if ui.rankSelf then
            ui.rankSelf:Show()
        end
    else
        if ui.statusRows then
            local lockLeft = Predator.LockRemaining()
            for i = 1, #ui.statusRows do
                local row = ui.statusRows[ i ]
                if row.key ~= "lock" or lockLeft > 0 then
                    row.label:Show()
                    row.value:Show()
                end
            end
        end
        ui.bracketBar:Show()
        ui.signupBtn:Show()
    end
    Predator.Refresh()
end

local function makeTab( parent, label )
    local btn = CreateFrame( "Button", nil, parent )
    btn:SetSize( 92, 26 )
    local tex = btn:CreateTexture( nil, "BACKGROUND" )
    tex:SetAllPoints()
    tex:SetTexture( media( "tab.tga" ) )
    btn.tex = tex
    local fs = btn:CreateFontString( nil, "OVERLAY" )
    fs:SetPoint( "CENTER", 0, 1 )
    applyBodyFont( fs, 12 )
    paint( fs, STONE )
    fs:SetText( label )
    btn:SetScript( "OnEnter", function( self )
        if not self.active then
            self.tex:SetTexture( media( "tab-hover.tga" ) )
        end
    end )
    btn:SetScript( "OnLeave", function()
        showPage( ui.page )
    end )
    return btn
end

local function placeMinimapButton( btn )
    local angle = PredatorDB.minimapAngle or 205
    local rad = math.rad( angle )
    btn:ClearAllPoints()
    btn:SetPoint( "CENTER", Minimap, "CENTER", math.cos( rad ) * 80, math.sin( rad ) * 80 )
end

local function createMinimapButton()
    local btn = CreateFrame( "Button", "PredatorMinimapButton", Minimap )
    btn:SetSize( 32, 32 )
    btn:SetFrameStrata( "MEDIUM" )
    btn:SetFrameLevel( 8 )
    btn:RegisterForClicks( "LeftButtonUp", "RightButtonUp" )
    btn:RegisterForDrag( "LeftButton" )

    local icon = btn:CreateTexture( nil, "BACKGROUND" )
    icon:SetAllPoints()
    icon:SetTexture( media( "icon.tga" ) )

    btn:SetScript( "OnClick", function( _, button )
        if button == "RightButton" then
            msg( "/predator toggles the window" )
            return
        end
        setShown( not ui.frame:IsShown() )
    end )
    btn:SetScript( "OnDragStart", function( self )
        self.dragging = true
        self:SetScript( "OnUpdate", function( dragBtn )
            local mx, my = Minimap:GetCenter()
            local px, py = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            px, py = px / scale, py / scale
            PredatorDB.minimapAngle = math.deg( math.atan2( py - my, px - mx ) )
            placeMinimapButton( dragBtn )
        end )
    end )
    btn:SetScript( "OnDragStop", function( self )
        self.dragging = false
        self:SetScript( "OnUpdate", nil )
    end )
    btn:SetScript( "OnEnter", function( self )
        GameTooltip:SetOwner( self, "ANCHOR_LEFT" )
        GameTooltip:AddLine( "Predator", GOLD[1], GOLD[2], GOLD[3] )
        GameTooltip:AddLine( "Left-click to toggle", 0.9, 0.9, 0.9 )
        GameTooltip:AddLine( "Drag to move", 0.7, 0.7, 0.7 )
        GameTooltip:Show()
    end )
    btn:SetScript( "OnLeave", function()
        GameTooltip:Hide()
    end )

    placeMinimapButton( btn )
    ui.minimap = btn
end

local function createFrame()
    local frame = CreateFrame( "Frame", "PredatorFrame", UIParent )
    frame:SetSize( FRAME_W, FRAME_H )
    frame:SetFrameStrata( "MEDIUM" )
    frame:SetMovable( true )
    frame:EnableMouse( true )
    frame:RegisterForDrag( "LeftButton" )
    frame:SetClampedToScreen( true )
    restoreFramePosition( frame )

    local fill = frame:CreateTexture( nil, "BACKGROUND" )
    fill:SetAllPoints()
    fill:SetTexture( media( "white.tga" ) )
    fill:SetVertexColor( 0.07, 0.06, 0.05, 1 )

    local bg = frame:CreateTexture( nil, "BORDER" )
    bg:SetAllPoints()
    bg:SetTexture( media( "backdrop.tga" ) )

    local tree = makeTexture( frame, "ARTWORK", "tree.tga" )
    tree:SetSize( 38, 38 )
    tree:SetPoint( "TOP", frame, "TOP", 0, -16 )

    local title = frame:CreateFontString( nil, "OVERLAY" )
    title:SetPoint( "TOP", frame, "TOP", 0, -78 )
    applyTitleFont( title, 20 )
    paint( title, GOLD )
    title:SetText( "PREDATOR" )

    local close = CreateFrame( "Button", nil, frame )
    close:SetSize( 24, 24 )
    close:SetPoint( "TOPRIGHT", frame, "TOPRIGHT", -22, -22 )
    local closeTex = close:CreateTexture( nil, "ARTWORK" )
    closeTex:SetAllPoints()
    closeTex:SetTexture( media( "close.tga" ) )
    close:SetScript( "OnClick", function()
        setShown( false )
    end )

    local tabBar = makeTexture( frame, "ARTWORK", "tabbar.tga" )
    tabBar:SetSize( CONTENT_W, 28 )
    tabBar:SetPoint( "TOP", title, "BOTTOM", 0, -12 )

    local tabStatus = makeTab( frame, "Queue" )
    tabStatus:SetPoint( "LEFT", tabBar, "LEFT", 8, 0 )
    tabStatus:SetScript( "OnClick", function()
        showPage( "status" )
    end )

    local tabHunt = makeTab( frame, "Hunt" )
    tabHunt:SetPoint( "CENTER", tabBar, "CENTER", 0, 0 )
    tabHunt:SetScript( "OnClick", function()
        showPage( "hunt" )
    end )

    local tabRanks = makeTab( frame, "Ranks" )
    tabRanks:SetPoint( "RIGHT", tabBar, "RIGHT", -8, 0 )
    tabRanks:SetScript( "OnClick", function()
        showPage( "ranks" )
    end )

    ui.statusRows = {}
    for i, info in ipairs( STATUS_ROWS ) do
        local label = frame:CreateFontString( nil, "OVERLAY" )
        label:SetPoint( "TOPLEFT", tabBar, "BOTTOMLEFT", 10, -18 - ( i - 1 ) * 22 )
        label:SetWidth( 96 )
        label:SetJustifyH( "LEFT" )
        applyBodyFont( label, 13 )
        paint( label, MUTED )
        label:SetText( info[ 2 ] )

        local value = frame:CreateFontString( nil, "OVERLAY" )
        value:SetPoint( "LEFT", label, "LEFT", 108, 0 )
        value:SetWidth( CONTENT_W - 118 )
        value:SetJustifyH( "LEFT" )
        applyBodyFont( value, 13 )
        paint( value, STONE )
        value:SetText( "" )

        ui.statusRows[ i ] = { key = info[ 1 ], label = label, value = value }
        if info[ 1 ] == "lock" then
            label:Hide()
            value:Hide()
        end
    end

    ui.huntRows = {}
    for i, info in ipairs( HUNT_ROWS ) do
        local y = -18 - ( i - 1 ) * 22
        if i >= 6 then
            y = -18 - ( i - 1 ) * 22 - 56
        end
        local label = frame:CreateFontString( nil, "OVERLAY" )
        label:SetPoint( "TOPLEFT", tabBar, "BOTTOMLEFT", 10, y )
        label:SetWidth( 96 )
        label:SetJustifyH( "LEFT" )
        applyBodyFont( label, 13 )
        paint( label, MUTED )
        label:SetText( info[ 2 ] )
        label:Hide()

        local value = frame:CreateFontString( nil, "OVERLAY" )
        value:SetPoint( "LEFT", label, "LEFT", 108, 0 )
        value:SetWidth( CONTENT_W - 118 )
        value:SetJustifyH( "LEFT" )
        applyBodyFont( value, 13 )
        paint( value, STONE )
        value:SetText( "" )
        value:Hide()

        ui.huntRows[ i ] = { key = info[ 1 ], label = label, value = value }
    end

    local huntMessage = frame:CreateFontString( nil, "OVERLAY" )
    huntMessage:SetWidth( CONTENT_W - 20 )
    huntMessage:SetPoint( "TOPLEFT", tabBar, "BOTTOMLEFT", 10, -18 - 5 * 22 - 8 )
    huntMessage:SetJustifyH( "LEFT" )
    huntMessage:SetJustifyV( "TOP" )
    applyBodyFont( huntMessage, 13 )
    if huntMessage.SetSpacing then
        huntMessage:SetSpacing( 2 )
    end
    paint( huntMessage, STONE )
    huntMessage:SetText( "" )
    huntMessage:Hide()
    ui.huntMessage = huntMessage

    ui.rankRows = {}
    for i = 1, 8 do
        local label = frame:CreateFontString( nil, "OVERLAY" )
        label:SetPoint( "TOPLEFT", tabBar, "BOTTOMLEFT", 10, -18 - ( i - 1 ) * 22 )
        label:SetWidth( CONTENT_W - 20 )
        label:SetJustifyH( "LEFT" )
        applyBodyFont( label, 13 )
        paint( label, STONE )
        label:SetText( "" )
        label:Hide()
        ui.rankRows[ i ] = { label = label }
    end

    local rankSelf = frame:CreateFontString( nil, "OVERLAY" )
    rankSelf:SetPoint( "TOPLEFT", tabBar, "BOTTOMLEFT", 10, -18 - 8 * 22 - 8 )
    rankSelf:SetWidth( CONTENT_W - 20 )
    rankSelf:SetJustifyH( "LEFT" )
    applyBodyFont( rankSelf, 13 )
    paint( rankSelf, GOLD )
    rankSelf:SetText( "" )
    rankSelf:Hide()
    ui.rankSelf = rankSelf

    local bracketBar = CreateFrame( "Frame", nil, frame )
    bracketBar:SetSize( CONTENT_W, 28 )
    bracketBar:SetPoint( "BOTTOM", frame, "BOTTOM", 0, 112 )

    ui.bracketButtons = {}
    for i, info in ipairs( BRACKETS ) do
        local btn = makeButton( bracketBar, info.label, false, 54 )
        btn:SetPoint( "LEFT", bracketBar, "LEFT", ( i - 1 ) * 58, 0 )
        btn:SetScript( "OnClick", function()
            setBracket( info.id )
        end )
        ui.bracketButtons[ info.id ] = btn
    end

    local signupBtn = makeButton( frame, "Join", true, 148 )
    signupBtn:SetSize( 148, 30 )
    signupBtn:SetPoint( "BOTTOM", frame, "BOTTOM", 0, 72 )
    signupBtn:SetScript( "OnClick", function()
        if Predator.IsBanned and Predator.IsBanned() then
            msg( "banned from Predator" )
            return
        end
        if PredatorDB.signedUp or joinVote then
            leaveQueue()
        else
            signUp()
        end
    end )

    frame:SetScript( "OnDragStart", function( self )
        self:StartMoving()
    end )
    frame:SetScript( "OnDragStop", function( self )
        self:StopMovingOrSizing()
        saveFramePosition( self )
    end )

    ui.frame = frame
    ui.tabStatus = tabStatus
    ui.tabHunt = tabHunt
    ui.tabRanks = tabRanks
    ui.huntBody = ui.huntMessage
    ui.bracketBar = bracketBar
    ui.signupBtn = signupBtn

    PredatorDB.bracket = PredatorDB.bracket or 1
    setBracket( PredatorDB.bracket )
    showPage( "status" )
    if PredatorDB.shown == false then
        frame:Hide()
    else
        frame:Show()
        PredatorDB.shown = true
    end
end

local function onAddonLoaded()
    PredatorDB.loadedAt = date( "%Y-%m-%d %H:%M:%S" )
    PredatorDB.version = GetAddOnMetadata( ADDON_NAME, "Version" ) or "0.5.0"
    PredatorDB.bracket = PredatorDB.bracket or 1
    if PredatorDB.signedUp == nil then
        PredatorDB.signedUp = false
    end
end

local function createHuntPulse()
    if Predator.pulseFrame then
        return
    end
    local frame = CreateFrame( "Frame", "PredatorHuntPulse", UIParent )
    frame.elapsed = 0
    frame.nextPulse = 0
    frame:SetScript( "OnUpdate", function( self, elapsed )
        self.elapsed = ( self.elapsed or 0 ) + elapsed
        if self.elapsed < 0.2 then
            return
        end
        self.elapsed = 0
        if not Predator.MatchActive or not Predator.MatchActive() then
            self.nextPulse = 0
            return
        end
        local now = GetTime()
        if self.nextPulse > 0 and now < self.nextPulse then
            return
        end
        local text = Predator.HuntPulseText and Predator.HuntPulseText()
        if not text then
            return
        end
        Predator.ShowHuntWarning( text )
        self.nextPulse = now + HUNT_PULSE_SEC
    end )
    Predator.pulseFrame = frame
end

local function onLogin()
    createFrame()
    createMinimapButton()
    createHuntPulse()
    if RegisterAddonMessagePrefix then
        RegisterAddonMessagePrefix( JOIN_PREFIX )
    end
    if Predator.CreateLink then
        Predator.CreateLink()
    end
    if Predator.PrimeMap then
        Predator.PrimeMap()
    end
    bindHuntKeys()
    if Predator.MatchActive and Predator.MatchActive() then
        showPage( "hunt" )
        Predator.EnableMatchPvP()
    end
    msg( "loaded. Type /predator" )
end

local events = CreateFrame( "Frame" )
events:RegisterEvent( "ADDON_LOADED" )
events:RegisterEvent( "PLAYER_LOGIN" )
events:RegisterEvent( "PLAYER_REGEN_ENABLED" )
events:RegisterEvent( "PLAYER_ENTERING_WORLD" )
events:RegisterEvent( "ZONE_CHANGED_NEW_AREA" )
events:RegisterEvent( "CHAT_MSG_ADDON" )
events:RegisterEvent( "PARTY_MEMBERS_CHANGED" )
events:RegisterEvent( "RAID_ROSTER_UPDATE" )
events:RegisterEvent( "GROUP_ROSTER_UPDATE" )
events:SetScript( "OnUpdate", function()
    if Predator.TickJoinVote then
        Predator.TickJoinVote()
    end
end )
events:SetScript( "OnEvent", function( self, event, arg1, arg2, arg3, arg4 )
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON_NAME then
            return
        end
        onAddonLoaded()
        self:UnregisterEvent( "ADDON_LOADED" )
        return
    end

    if event == "PLAYER_LOGIN" then
        onLogin()
        return
    end

    if event == "PLAYER_REGEN_ENABLED" then
        bindHuntKeys()
        return
    end

    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        if Predator.PrimeMap then
            Predator.PrimeMap()
        end
        return
    end

    if event == "CHAT_MSG_ADDON" then
        if Predator.HandleJoinMessage then
            Predator.HandleJoinMessage( arg1, arg2, arg3, arg4 )
        end
        return
    end

    if event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" or event == "GROUP_ROSTER_UPDATE" then
        if Predator.TickJoinVote then
            Predator.TickJoinVote()
        end
    end
end )

SLASH_PREDATOR1 = "/predator"
SLASH_PREDATOR2 = "/pred"
SlashCmdList.PREDATOR = function( input )
    input = trim( input or "" )
    local cmd, rest = input:match( "^(%S+)%s*(.-)$" )
    cmd = ( cmd or "" ):lower()
    rest = rest or ""

    if input == "" then
        if ui.frame then
            setShown( not ui.frame:IsShown() )
        end
        return
    end

    if cmd == "help" then
        msg( "/predator — toggle the window" )
        msg( "/predator signup | leave" )
        msg( "group join: leader starts, everyone must accept" )
        msg( "/predator solo | duo | trio | 4 | 5" )
        msg( "/predator inbox seq|role|queued|matchId|kills|deaths|message" )
        return
    end

    if cmd == "inbox" then
        applyInboxSlash( rest )
        return
    end

    if cmd == "signup" then
        signUp()
        return
    end

    if cmd == "leave" then
        leaveQueue()
        return
    end

    if cmd == "solo" then setBracket( 1 ) return end
    if cmd == "duo" then setBracket( 2 ) return end
    if cmd == "trio" then setBracket( 3 ) return end
    if cmd == "4" then setBracket( 4 ) return end
    if cmd == "5" then setBracket( 5 ) return end

    if cmd == "show" then
        setShown( true )
        return
    end

    if cmd == "hide" then
        setShown( false )
        return
    end

    if cmd == "status" then
        local snap = Predator.Collect and Predator.Collect() or {}
        msg( "signed up", PredatorDB.signedUp and "yes" or "no" )
        msg( "level", snap.level or "?", "zone", snap.zone or "?" )
        setShown( true )
        return
    end

    msg( "unknown command. Type /predator help" )
end
