-- PredatorLink: live game snapshot + pixel strip for the background app.
-- Strip sits at BOTTOMLEFT so it does not collide with HekiliPixel at TOPLEFT.
-- MoP 5.4.8: no C_Timer, no C_Spell, no SetColorTexture.

Predator = Predator or {}

local PIXEL_SIZE = 8
local PAYLOAD_PIXELS = 64
local UPDATE_INTERVAL = 0.05
local WHITE_TEX = "Interface\\AddOns\\Predator\\Media\\white.tga"

local SYNC_R, SYNC_G, SYNC_B = 201 / 255, 47 / 255, 19 / 255
local END_R, END_G, END_B = 19 / 255, 47 / 255, 201 / 255

local FLAG_SIGNED_UP = 1
local FLAG_COMBAT = 2
local FLAG_DEAD = 4
local FLAG_LEADER = 8
local FLAG_GHOST = 16
local FLAG_PVP = 32
local FLAG_PVP_DROPPING = 64
local FLAG_AFK = 128

local CLASS_IDS = {
    WARRIOR = 1,
    PALADIN = 2,
    HUNTER = 3,
    ROGUE = 4,
    PRIEST = 5,
    DEATHKNIGHT = 6,
    SHAMAN = 7,
    MAGE = 8,
    WARLOCK = 9,
    MONK = 10,
    DRUID = 11,
}

local seq = 0
local elapsedAcc = 0
local textures = {}
local cells = {}
local lastGoodPos = { x = 0, y = 0, mapId = 0, zone = "" }
local mapPrimed = false

local function ascii( text, limit )
    text = tostring( text or "" )
    text = text:gsub( "[^%w%-%s']", "?" )
    if #text > limit then
        text = text:sub( 1, limit )
    end
    return text
end

local function groupRoster()
    local me = UnitName( "player" ) or "Unknown"
    local members = { me }
    local n = 1
    if GetNumGroupMembers then
        n = GetNumGroupMembers() or 0
    end
    if n > 1 then
        members = {}
        if GetNumRaidMembers and GetNumRaidMembers() > 0 then
            for i = 1, GetNumRaidMembers() do
                local name = UnitName( "raid" .. i )
                if name then
                    members[ #members + 1 ] = name
                end
            end
        else
            members[ 1 ] = me
            local party = GetNumPartyMembers and GetNumPartyMembers() or ( n - 1 )
            for i = 1, party do
                local name = UnitName( "party" .. i )
                if name then
                    members[ #members + 1 ] = name
                end
            end
        end
    end
    if #members < 1 then
        members[ 1 ] = me
        n = 1
    else
        n = #members
    end
    return n, members
end

local function restoreShownMap( mapShown, shownMapId, currentMapId )
    if mapShown and shownMapId and shownMapId ~= 0 and shownMapId ~= currentMapId and SetMapByID then
        SetMapByID( shownMapId )
    end
end

local function readCurrentZonePosition()
    local zone = GetRealZoneText() or ""
    local mapShown = WorldMapFrame and WorldMapFrame:IsShown()
    local shownMapId = GetCurrentMapAreaID and GetCurrentMapAreaID() or 0
    local needSet = ( not mapPrimed ) or ( not mapShown ) or lastGoodPos.zone ~= zone
    if mapShown and lastGoodPos.mapId ~= 0 and shownMapId ~= lastGoodPos.mapId then
        needSet = true
    end
    if needSet then
        SetMapToCurrentZone()
        mapPrimed = true
    end
    local x, y = GetPlayerMapPosition( "player" )
    local mapId = GetCurrentMapAreaID and GetCurrentMapAreaID() or 0
    if ( not x or not y or ( x == 0 and y == 0 ) ) then
        SetMapToCurrentZone()
        x, y = GetPlayerMapPosition( "player" )
        mapId = GetCurrentMapAreaID and GetCurrentMapAreaID() or mapId
    end
    restoreShownMap( mapShown, shownMapId, mapId )
    return x, y, mapId, zone
end

local function readPlayerPosition()
    local x, y, mapId, zone = readCurrentZonePosition()
    if x and y and not ( x == 0 and y == 0 ) then
        lastGoodPos.x = x
        lastGoodPos.y = y
        lastGoodPos.mapId = mapId
        lastGoodPos.zone = zone
        return x, y, mapId
    end
    if lastGoodPos.zone == zone and lastGoodPos.mapId ~= 0 then
        return lastGoodPos.x, lastGoodPos.y, lastGoodPos.mapId
    end
    return 0, 0, mapId
end

function Predator.PrimeMap()
    mapPrimed = false
    lastGoodPos.zone = ""
    readPlayerPosition()
end

function Predator.Collect()
    if Predator.SyncMatchPvP then
        Predator.SyncMatchPvP()
    end
    local x, y, mapId = readPlayerPosition()

    local groupSize, members = groupRoster()
    local healthMax = UnitHealthMax( "player" ) or 1
    if healthMax < 1 then healthMax = 1 end
    local health = math.floor( ( ( UnitHealth( "player" ) or 0 ) / healthMax ) * 100 + 0.5 )
    local _, classToken = UnitClass( "player" )
    local pvpTimer = GetPVPTimer and GetPVPTimer() or 301000
    local pvpDropping = false
    if IsPVPTimerRunning then
        pvpDropping = IsPVPTimerRunning() and true or false
    elseif pvpTimer and pvpTimer > 0 and pvpTimer < 301000 then
        pvpDropping = true
    end

    local snap = {
        name = ascii( UnitName( "player" ), 12 ),
        realm = ascii( GetRealmName(), 24 ),
        level = UnitLevel( "player" ) or 0,
        groupSize = groupSize,
        members = members,
        leader = ( groupSize == 1 ) or ( UnitIsGroupLeader and UnitIsGroupLeader( "player" ) ) or false,
        zone = ascii( GetRealZoneText(), 31 ),
        subZone = ascii( GetSubZoneText(), 31 ),
        mapId = mapId,
        x = x,
        y = y,
        facing = GetPlayerFacing and GetPlayerFacing() or 0,
        health = health,
        inCombat = UnitAffectingCombat( "player" ) and true or false,
        dead = UnitIsDead( "player" ) and true or false,
        ghost = UnitIsGhost( "player" ) and true or false,
        signedUp = PredatorDB.signedUp and true or false,
        bracket = PredatorDB.signedUp and ( PredatorDB.bracket or 1 ) or 0,
        faction = UnitFactionGroup( "player" ) or "",
        class = classToken or "",
        classId = CLASS_IDS[ classToken or "" ] or 0,
        pvp = UnitIsPVP( "player" ) and true or false,
        pvpDropping = pvpDropping,
        afk = UnitIsAFK and UnitIsAFK( "player" ) and true or false,
        unfair = Predator.FairFightUnfair and Predator.FairFightUnfair() or false,
    }
    PredatorDB.telemetry = snap
    return snap
end

local function addByte( buf, value )
    buf[ #buf + 1 ] = math.floor( value or 0 ) % 256
end

local function addString( buf, text, limit )
    text = ascii( text, limit )
    addByte( buf, #text )
    for i = 1, #text do
        addByte( buf, text:byte( i ) )
    end
end

local function pack( snap )
    local flags = 0
    if snap.signedUp then flags = flags + FLAG_SIGNED_UP end
    if snap.inCombat then flags = flags + FLAG_COMBAT end
    if snap.dead then flags = flags + FLAG_DEAD end
    if snap.leader then flags = flags + FLAG_LEADER end
    if snap.ghost then flags = flags + FLAG_GHOST end
    if snap.pvp then flags = flags + FLAG_PVP end
    if snap.pvpDropping then flags = flags + FLAG_PVP_DROPPING end
    if snap.afk then flags = flags + FLAG_AFK end

    seq = ( seq + 1 ) % 256
    local mapX = math.floor( ( snap.x or 0 ) * 65535 + 0.5 )
    local mapY = math.floor( ( snap.y or 0 ) * 65535 + 0.5 )
    local mapId = math.floor( snap.mapId or 0 ) % 65536

    local buf = {}
    addByte( buf, 3 )
    addByte( buf, seq )
    addByte( buf, flags )
    addByte( buf, snap.level )
    addByte( buf, snap.groupSize )
    addByte( buf, snap.bracket )
    addByte( buf, math.floor( mapX / 256 ) )
    addByte( buf, mapX % 256 )
    addByte( buf, math.floor( mapY / 256 ) )
    addByte( buf, mapY % 256 )
    addByte( buf, math.floor( mapId / 256 ) )
    addByte( buf, mapId % 256 )
    addByte( buf, snap.health )
    addString( buf, snap.name, 12 )
    addString( buf, snap.zone, 31 )
    addString( buf, snap.subZone, 31 )
    local members = snap.members or {}
    local count = math.min( #members, 5 )
    addByte( buf, count )
    for i = 1, count do
        addString( buf, members[ i ], 12 )
    end
    addString( buf, snap.realm, 24 )
    addByte( buf, snap.classId or 0 )
    addByte( buf, snap.unfair and 1 or 0 )

    local sum = 0
    for i = 1, #buf do
        sum = sum + buf[ i ]
    end
    addByte( buf, sum % 256 )
    return buf
end

local function paint( tex, r, g, b )
    tex:SetTexture( WHITE_TEX )
    tex:SetVertexColor( r, g, b, 1 )
end

local function paintByteTriple( index, buf, offset )
    local r = ( buf[ offset ] or 0 ) / 255
    local g = ( buf[ offset + 1 ] or 0 ) / 255
    local b = ( buf[ offset + 2 ] or 0 ) / 255
    paint( textures[ index ], r, g, b )
end

local function syncScale( frame )
    local parentScale = UIParent:GetEffectiveScale()
    if not parentScale or parentScale <= 0 then
        return
    end
    frame:SetScale( 1 / parentScale )
end

local unfair = false
local fairMatch = ""
local nameplateElapsed = 0
local PLAYER_MASK = 0x00000400
local FRIENDLY_MASK = 0x00000010

local function nameKey( name )
    name = tostring( name or "" )
    name = name:match( "^([^%-]+)" ) or name
    return name:lower()
end

local function soloHuntActive()
    local inbox = PredatorInbox or {}
    local matchId = tostring( inbox.matchId or "" )
    if matchId == "" then
        if fairMatch ~= "" then
            unfair = false
            fairMatch = ""
        end
        return false
    end
    if fairMatch ~= matchId then
        unfair = false
        fairMatch = matchId
    end
    local size = groupRoster and 1 or 1
    if GetNumGroupMembers and ( GetNumGroupMembers() or 0 ) > 1 then
        return false
    end
    if ( PredatorDB and PredatorDB.bracket or 1 ) ~= 1 then
        return false
    end
    return true
end

local function knownFighter( name )
    local key = nameKey( name )
    if key == "" then
        return true
    end
    if key == nameKey( UnitName( "player" ) ) then
        return true
    end
    if GetNumPartyMembers then
        for i = 1, GetNumPartyMembers() or 0 do
            if nameKey( UnitName( "party" .. i ) ) == key then
                return true
            end
        end
    end
    if GetNumRaidMembers then
        for i = 1, GetNumRaidMembers() or 0 do
            if nameKey( UnitName( "raid" .. i ) ) == key then
                return true
            end
        end
    end
    local names = PredatorInbox and PredatorInbox.opponentNames
    if type( names ) == "table" then
        for i = 1, #names do
            if nameKey( names[ i ] ) == key then
                return true
            end
        end
    end
    return false
end

local function noteOutside( name, friendlyHelp )
    if not soloHuntActive() or knownFighter( name ) then
        return
    end
    local names = PredatorInbox and PredatorInbox.opponentNames
    local named = type( names ) == "table" and #names > 0
    if friendlyHelp or named then
        unfair = true
    end
end

local function playerFlags( flags )
    flags = tonumber( flags ) or 0
    if bit and bit.band then
        return bit.band( flags, PLAYER_MASK ) > 0, bit.band( flags, FRIENDLY_MASK ) > 0
    end
    return false, false
end

function Predator.FairFightUnfair()
    if not soloHuntActive() then
        return false
    end
    return unfair
end

function Predator.NoteCombat( _, event, _, srcName, srcFlags, _, _, dstName )
    if not soloHuntActive() then
        return
    end
    local isPlayer, friendly = playerFlags( srcFlags )
    if not isPlayer then
        return
    end
    local helped = event == "SPELL_HEAL" or event == "SPELL_PERIODIC_HEAL"
    if helped then
        noteOutside( srcName, true )
        return
    end
    if event == "SWING_DAMAGE" or event == "SPELL_DAMAGE" or event == "SPELL_PERIODIC_DAMAGE" or event == "RANGE_DAMAGE" then
        noteOutside( srcName, friendly )
    end
end

local function nameplateName( plate )
    local regions = { plate:GetRegions() }
    for i = 1, #regions do
        local region = regions[ i ]
        if region and region.GetObjectType and region:GetObjectType() == "FontString" then
            local text = region:GetText()
            if text and text ~= "" then
                return text
            end
        end
    end
end

local function playerNameplate( plate )
    local health = plate.healthBar or select( 1, plate:GetChildren() )
    if not health or not health.GetStatusBarColor then
        return false
    end
    local r, g, b = health:GetStatusBarColor()
    r, g, b = r or 0, g or 0, b or 0
    local yellow = r > 0.8 and g > 0.8 and b < 0.3
    return not yellow
end

function Predator.ScanNameplates()
    if not soloHuntActive() or not WorldFrame or not WorldFrame.GetNumChildren then
        return
    end
    local count = WorldFrame:GetNumChildren() or 0
    for i = 1, count do
        local plate = select( i, WorldFrame:GetChildren() )
        if plate and plate:IsShown() and not plate:GetName() then
            local flash = plate:GetRegions()
            local texture = flash and flash.GetTexture and flash:GetTexture()
            if texture == "Interface\\TargetingFrame\\UI-TargetingFrame-Flash" and playerNameplate( plate ) then
                noteOutside( nameplateName( plate ), false )
            end
        end
    end
end

function Predator.CreateLink()
    if Predator.link then
        return
    end

    local total = PAYLOAD_PIXELS + 2
    local frame = CreateFrame( "Frame", "PredatorLinkFrame", UIParent )
    frame:SetSize( total * PIXEL_SIZE, PIXEL_SIZE )
    frame:SetPoint( "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 4, 4 )
    frame:SetFrameStrata( "TOOLTIP" )
    frame:SetFrameLevel( 128 )
    frame:EnableMouse( false )
    frame:SetClampedToScreen( false )
    if frame.SetIgnoreParentAlpha then
        frame:SetIgnoreParentAlpha( true )
    end
    syncScale( frame )

    for i = 1, total do
        local cell = CreateFrame( "Frame", nil, frame )
        cell:SetSize( PIXEL_SIZE, PIXEL_SIZE )
        cell:SetPoint( "BOTTOMLEFT", frame, "BOTTOMLEFT", ( i - 1 ) * PIXEL_SIZE, 0 )
        cell:EnableMouse( false )
        local tex = cell:CreateTexture( nil, "ARTWORK" )
        tex:SetAllPoints( cell )
        tex:SetTexture( WHITE_TEX )
        textures[ i ] = tex
        cells[ i ] = cell
    end

    frame:RegisterEvent( "COMBAT_LOG_EVENT_UNFILTERED" )
    frame:SetScript( "OnEvent", function( _, _, _, subevent, _, _, srcName, srcFlags )
        if Predator.NoteCombat then
            Predator.NoteCombat( nil, subevent, nil, srcName, srcFlags )
        end
    end )
    frame:SetScript( "OnUpdate", function( self, elapsed )
        elapsedAcc = elapsedAcc + elapsed
        if elapsedAcc < UPDATE_INTERVAL then
            return
        end
        elapsedAcc = 0
        nameplateElapsed = nameplateElapsed + UPDATE_INTERVAL
        if nameplateElapsed >= 0.5 then
            nameplateElapsed = 0
            if Predator.ScanNameplates then
                Predator.ScanNameplates()
            end
        end
        syncScale( self )

        local snap = Predator.Collect()
        local buf = pack( snap )
        local used = math.ceil( #buf / 3 )
        if used > PAYLOAD_PIXELS then
            used = PAYLOAD_PIXELS
        end
        paint( textures[ 1 ], SYNC_R, SYNC_G, SYNC_B )
        cells[ 1 ]:Show()
        for i = 1, PAYLOAD_PIXELS do
            if i <= used then
                paintByteTriple( i + 1, buf, ( i - 1 ) * 3 + 1 )
                cells[ i + 1 ]:Show()
            else
                cells[ i + 1 ]:Hide()
            end
        end
        local endCell = cells[ total ]
        endCell:ClearAllPoints()
        endCell:SetPoint( "BOTTOMLEFT", self, "BOTTOMLEFT", ( used + 1 ) * PIXEL_SIZE, 0 )
        paint( textures[ total ], END_R, END_G, END_B )
        endCell:Show()
        self:SetWidth( ( used + 2 ) * PIXEL_SIZE )

        if Predator.Refresh then
            Predator.Refresh()
        end
        if Predator.WatchInbox then
            Predator.WatchInbox()
        end
    end )

    Predator.link = frame
end

-- Fallback inbox helpers. Inbox.lua normally defines ParseInboxLine/ApplyInbox
-- after the data table. The background app rewrites Inbox.lua on disk; MoP only
-- loads that file on login or /reload. Live hunt updates arrive as silent key
-- signals handled in Predator.lua. /predator inbox is a debug fallback only.
local function inboxTrim( text )
    return ( tostring( text or "" ) ):gsub( "^%s+", "" ):gsub( "%s+$", "" )
end

local function inboxCopy( dest, src )
    for key, value in pairs( src ) do
        dest[ key ] = value
    end
end

if type( Predator.ParseInboxLine ) ~= "function" then
    function Predator.ParseInboxLine( line )
        line = inboxTrim( line )
        if line == "" then
            return nil
        end

        local lower = line:lower()
        if lower == "inbox" then
            return nil
        end
        if lower:sub( 1, 6 ) == "inbox " then
            line = inboxTrim( line:sub( 7 ) )
        end

        local seq, role, queued, matchId, kills, deaths, message =
            line:match( "^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|(.*)$" )
        if seq == nil then
            return nil
        end

        role = inboxTrim( role ):lower()
        if role == "" then
            role = nil
        end

        queued = inboxTrim( queued )
        matchId = inboxTrim( matchId )
        if matchId == "" then
            matchId = nil
        end

        return {
            seq = tonumber( inboxTrim( seq ) ) or 0,
            role = role,
            queued = queued == "1" or queued:lower() == "true",
            matchId = matchId,
            kills = tonumber( inboxTrim( kills ) ) or 0,
            deaths = tonumber( inboxTrim( deaths ) ) or 0,
            message = message or "",
        }
    end
end

if type( Predator.ApplyInbox ) ~= "function" then
    function Predator.ApplyInbox( data )
        if type( data ) ~= "table" then
            return false
        end

        PredatorInbox = PredatorInbox or {}
        inboxCopy( PredatorInbox, data )

        if PredatorInbox.role == "" then
            PredatorInbox.role = nil
        end
        if PredatorInbox.matchId == "" then
            PredatorInbox.matchId = nil
        end
        if PredatorInbox.queued == 1 or PredatorInbox.queued == "1" then
            PredatorInbox.queued = true
        elseif PredatorInbox.queued == 0 or PredatorInbox.queued == "0" then
            PredatorInbox.queued = false
        end

        PredatorDB = PredatorDB or {}
        PredatorDB.inbox = PredatorDB.inbox or {}
        inboxCopy( PredatorDB.inbox, PredatorInbox )

        if Predator.Refresh then
            Predator.Refresh()
        end
        return true
    end
end

local lastInboxSeq = nil
local lastInboxMessage = nil

function Predator.WatchInbox()
    PredatorInbox = PredatorInbox or {}
    local seq = PredatorInbox.seq
    local message = PredatorInbox.message
    if seq == lastInboxSeq and message == lastInboxMessage then
        return
    end
    lastInboxSeq = seq
    lastInboxMessage = message
    if Predator.Refresh then
        Predator.Refresh()
    end
end

local function restoreSavedInbox()
    PredatorDB = PredatorDB or {}
    PredatorInbox = PredatorInbox or {}
    local saved = PredatorDB.inbox
    if type( saved ) ~= "table" then
        return
    end
    local liveSeq = tonumber( PredatorInbox.seq )
    local savedSeq = tonumber( saved.seq )
    if Predator.ApplyInbox and savedSeq ~= nil and ( liveSeq == nil or savedSeq > liveSeq ) then
        Predator.ApplyInbox( saved )
    end
end

local function wrapInboxSlash()
    if Predator._inboxSlashWrapped then
        return
    end
    if not SlashCmdList or not SlashCmdList.PREDATOR then
        return
    end
    local orig = SlashCmdList.PREDATOR
    SlashCmdList.PREDATOR = function( input )
        local raw = input or ""
        local cmd, rest = raw:match( "^%s*(%S+)%s*(.-)%s*$" )
        if cmd and cmd:lower() == "inbox" then
            local data = Predator.ParseInboxLine and Predator.ParseInboxLine( rest or "" )
            if data and Predator.ApplyInbox then
                Predator.ApplyInbox( data )
                return
            end
        end
        orig( input )
    end
    Predator._inboxSlashWrapped = true
end

restoreSavedInbox()
wrapInboxSlash()
