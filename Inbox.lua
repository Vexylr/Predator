PredatorInbox = { seq=1, name="", realm="", signedUp=false, queued=false, matchId="", role="", message="Addon strip not found.", opponentClass="", opponentNames={  }, opponentZone="", direction="", yards=0, lockRemaining=0, kills=0, deaths=0, rank=0, rating=0, forfeitStreak=0, banned=false, leaderboard={  }, serverOk=true, appOk=true }

Predator = Predator or {}

function Predator.ParseInboxLine( line )
    line = tostring( line or "" ):gsub( "^%s+", "" ):gsub( "%s+$", "" )
    if line == "" then
        return nil
    end
    local seq, role, queued, matchId, kills, deaths, message =
        line:match( "^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|(.*)$" )
    if seq == nil then
        return nil
    end
    role = tostring( role or "" ):gsub( "^%s+", "" ):gsub( "%s+$", "" ):lower()
    matchId = tostring( matchId or "" ):gsub( "^%s+", "" ):gsub( "%s+$", "" )
    return {
        seq = tonumber( seq ) or 0,
        role = role ~= "" and role or nil,
        queued = queued == "1" or tostring( queued ):lower() == "true",
        matchId = matchId ~= "" and matchId or nil,
        kills = tonumber( kills ) or 0,
        deaths = tonumber( deaths ) or 0,
        message = message or "",
    }
end

function Predator.ApplyInbox( data )
    if type( data ) ~= "table" then
        return false
    end
    PredatorInbox = PredatorInbox or {}
    for key, value in pairs( data ) do
        PredatorInbox[ key ] = value
    end
    if Predator.Refresh then
        Predator.Refresh()
    end
    return true
end
