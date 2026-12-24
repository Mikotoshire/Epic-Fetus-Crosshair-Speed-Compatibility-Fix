-- Reticle Orbit | Vanilla Repentance+
local orbit = RegisterMod("Reticle Orbit", 1)
local target = EffectVariant.TARGET
local pair, gello = FamiliarVariant.TWISTED_BABY, FamiliarVariant.UMBILICAL_BABY
local incubus = FamiliarVariant.INCUBUS
local game = Game()
local key = "ReticleOrbit_v1"
local pendingTargets = false
local innate = "innate"
local skipVolley = key .. "_skip"

local epic, marked = CollectibleType.COLLECTIBLE_EPIC_FETUS, CollectibleType.COLLECTIBLE_MARKED
local buttons = ButtonAction

local function rawAim(player)
    local i = player.ControllerIndex
    return Vector(Input.GetActionValue(buttons.ACTION_SHOOTRIGHT, i) - Input.GetActionValue(buttons.ACTION_SHOOTLEFT, i),
        Input.GetActionValue(buttons.ACTION_SHOOTDOWN, i) - Input.GetActionValue(buttons.ACTION_SHOOTUP, i))
end

-- Commit the volley when the whip leaves, even if fire lasts only one tick.
local function startShot(player, f)
    local shot = { body = f, room = game:GetRoom():GetDecorationSeed(), born = game:GetFrameCount() }
    shot.position = player.Position
    shot.trigger = rawAim(player)
    if shot.trigger:Length() == 0 then shot.trigger = player:GetAimDirection() end
    player:GetData()[key] = shot
    pendingTargets = true
    return shot
end

-- Both babies use 240.0. Only the active's baby is born during item use.
orbit:AddCallback(ModCallbacks.MC_FAMILIAR_INIT, function(_, f)
    if f.SubType ~= 0 then return end
    local player = f.Player or (f.SpawnerEntity and f.SpawnerEntity:ToPlayer())
    if player and player:GetPlayerType() == PlayerType.PLAYER_LILITH_B then
        local kind = player:IsHoldingItem() and gello or innate
        f:GetData()[key] = kind
        if player:HasCollectible(epic) then
            if kind == innate then
                startShot(player, f)
            else
                -- A new Gello cannot join an attack already on the ground.
                local shot = player:GetData()[key]
                if shot and shot.main then f:GetData()[skipVolley] = shot.born end
            end
        end
    end
end, gello)

local function validShot(player, shot)
    return shot and player:GetPlayerType() == PlayerType.PLAYER_LILITH_B
        and not player:IsDead() and player:HasCollectible(epic)
        and shot.room == game:GetRoom():GetDecorationSeed()
end

-- Raising the active item suppresses fire input for several frames. Keep
-- the existing whip alive until its own volley has finished exploding.
orbit:AddCallback(ModCallbacks.MC_USE_ITEM, function(_, _, _, player)
    local shot = player:GetData()[key]
    if validShot(player, shot) and not shot.returning then shot.usingGello = true end
end, CollectibleType.COLLECTIBLE_GELLO)

-- Replay the tap only during windup. Once aiming, a pressed flag alone
-- keeps the whip out and the real input remains free to steer or coast.
orbit:AddCallback(ModCallbacks.MC_INPUT_ACTION, function(_, e, hook, action)
    if action < buttons.ACTION_SHOOTLEFT or action > buttons.ACTION_SHOOTDOWN
        or not e or e.Type ~= EntityType.ENTITY_PLAYER then return end
    local player = e:ToPlayer()
    local shot = player:GetData()[key]
    if not validShot(player, shot) or player:HasCollectible(marked)
        or game:IsPaused() or not player.ControlsEnabled or player:IsHoldingItem() then return end
    if shot.returning then
        if hook == InputHook.GET_ACTION_VALUE then return 0.0 end
        return false
    end
    if hook ~= InputHook.IS_ACTION_PRESSED and (shot.main or hook ~= InputHook.GET_ACTION_VALUE) then return end
    if not shot.body:Exists() or rawAim(player):Length() > 0 then return end
    if not shot.main then
        local dir = shot.trigger
        local value = action == buttons.ACTION_SHOOTLEFT and -dir.X
            or action == buttons.ACTION_SHOOTRIGHT and dir.X
            or action == buttons.ACTION_SHOOTUP and -dir.Y or dir.Y
        if value > 0 then
            if hook == InputHook.GET_ACTION_VALUE then return value end
            if hook == InputHook.IS_ACTION_PRESSED then return true end
        end
    elseif hook == InputHook.IS_ACTION_PRESSED and action == buttons.ACTION_SHOOTRIGHT
        and shot.main:Exists() then return true end
end)

-- Bind by explicit weapon source only. Do not guess from proximity or entity order.
local function sourceOf(e)
    local source = e.SpawnerEntity
    if not source or not source:Exists() then return end
    if source.Type == EntityType.ENTITY_PLAYER then return source:ToPlayer(), 0 end
    local f = source:ToFamiliar()
    if not f or not f.Player then return end
    if f.Variant == incubus and f.SubType == 0 and f.Player:GetPlayerType() == PlayerType.PLAYER_LILITH then
        return f.Player, incubus
    end
    if f.Variant == pair and (f.SubType == 0 or f.SubType == 1)
        and f.Player:HasCollectible(CollectibleType.COLLECTIBLE_TWISTED_PAIR) then
        return f.Player, pair
    end
    if f.Variant == gello and f.SubType == 0 then
        if f.Player:GetPlayerType() == PlayerType.PLAYER_LILITH_B then
            local kind = f:GetData()[key]
            if kind then return f.Player, kind end
            return
        end
        return f.Player, gello
    end
end

orbit:AddCallback(ModCallbacks.MC_POST_EFFECT_INIT, function(_, e)
    local owner, kind = sourceOf(e)
    if not owner or not owner:HasCollectible(CollectibleType.COLLECTIBLE_EPIC_FETUS) then return end
    local lilith = owner:GetPlayerType() == PlayerType.PLAYER_LILITH_B
    if not lilith and kind == pair and owner:HasCollectible(marked) then return end
    local state = {
        owner = GetPtrHash(owner), kind = kind, start = e.Position,
        born = game:GetFrameCount(), relativeSpeed = Vector.Zero,
    }
    e:GetData()[key] = state
    if kind == innate then
        local shot = owner:GetData()[key]
        if not validShot(owner, shot) or GetPtrHash(shot.body) ~= GetPtrHash(e.SpawnerEntity) then
            shot = startShot(owner, e.SpawnerEntity:ToFamiliar())
        end
        shot.main = e
        state.shot, state.last = shot, e.Position
        pendingTargets = true
    elseif kind == pair and owner:GetPlayerType() == PlayerType.PLAYER_LILITH then
        state.lilithPair = true
        pendingTargets = true
    elseif kind ~= 0 and lilith then
        state.lilith = true
        if kind == gello then
            state.skip = e.SpawnerEntity:GetData()[skipVolley]
            e.Visible = false
        elseif not owner:HasCollectible(marked) then
            state.offset = e.Position - owner.Position
        end
        pendingTargets = true
    elseif kind == gello and owner:HasCollectible(marked) then
        pendingTargets = true
    end
end, target)

local function uniquePrimary(state)
    local selected
    for _,candidate in ipairs(Isaac.FindByType(EntityType.ENTITY_EFFECT, target)) do
        local info = candidate:GetData()[key]
        if info and info.owner == state.owner and info.born == state.born and info.kind == 0 then
            if selected then return end
            selected = candidate
        end
    end
    return selected
end

local function hold(e, position)
    e.Position = position
    e.Velocity = Vector.Zero
end

-- All rockets in a burst spawn together, with different timeouts.
local function alignRockets()
    for _, rocket in ipairs(Isaac.FindByType(EntityType.ENTITY_EFFECT, EffectVariant.ROCKET)) do
        local parent = rocket.Parent
        local state = parent and parent:Exists() and parent:GetData()[key]
        if state and state.shot then
            hold(rocket, parent.Position)
            if rocket:ToEffect().Timeout == 0 then state.lock = parent.Position end
        end
    end
end

-- Only the final native rocket can start the return countdown.
orbit:AddCallback(ModCallbacks.MC_POST_EFFECT_INIT, function(_, e)
    local rocket = e.SpawnerEntity
    if not rocket or rocket.Type ~= EntityType.ENTITY_EFFECT or rocket.Variant ~= EffectVariant.ROCKET then return end
    local parent = rocket.Parent
    local state = parent and parent:Exists() and parent:GetData()[key]
    local shot = state and state.shot
    if shot and state.kind == innate and shot.impact then shot.blast = e end
end, EffectVariant.BOMB_EXPLOSION)

-- Marked can predate Epic Fetus and has no matching shot frame.
local function uniqueMarkedAim(owner)
    local selected
    for _, candidate in ipairs(Isaac.FindByType(EntityType.ENTITY_EFFECT, target, 0)) do
        if candidate:Exists() and not candidate:IsDead() then
            local effect = candidate:ToEffect()
            local source = candidate.SpawnerEntity
            if effect and effect.LifeSpan == 0 and source and source:Exists()
                and source.Type == EntityType.ENTITY_PLAYER and GetPtrHash(source) == owner then
                if selected then return end
                selected = effect
            end
        end
    end
    return selected
end

-- The whip starts a few ticks before the target exists. Account for real
-- steering during those ticks without inheriting the baby's enemy tracking.
local function advanceAim(shot, player)
    local direction = rawAim(player)
    if direction:Length() > 1 then direction = direction:Normalized() end
    local desired = direction * 16
    shot.speed = shot.speed and (shot.speed + desired) * 0.5 or desired
    if shot.speed:Length() < 0.001 then shot.speed = Vector.Zero end
    shot.position = game:GetRoom():GetClampedPosition(shot.position + shot.speed, 0)
end

local function updateInnate(e, state, player)
    local shot = state.shot
    if e.FrameCount == 0 then e.SpriteScale = Vector(1, 1) end
    e.Visible = false
    if player:HasCollectible(marked) then
        state.draw, shot.speed = nil, nil
        local aim = uniqueMarkedAim(state.owner)
        if aim then
            shot.position = aim.Position
            hold(e, shot.position)
        end
        return
    end
    state.draw = e.FrameCount == 0 and shot.position or (state.last + shot.position) * 0.5
    state.last = shot.position
    hold(e, state.last)
end

-- Relative to the moving aim point: capped approach, then a damped spring.
local function chase(state, damping, stiffness)
    local distance = state.offset:Length()
    local velocity = state.relativeSpeed * damping - state.offset * stiffness
    local limit = math.min(18, 2 + 0.105 * distance)
    if velocity:Length() > limit then velocity = velocity:Resized(limit) end
    state.relativeSpeed = velocity
    state.offset = state.offset + velocity
end

local function releaseMarked(e, state)
    if state.marked and state.marked.hidden then e.Visible = true end
    state.marked = nil
end

local function markedAim(e, state, player, kind)
    if kind ~= gello or GetPtrHash(player) ~= state.owner
        or not player:HasCollectible(CollectibleType.COLLECTIBLE_EPIC_FETUS)
        or not player:HasCollectible(CollectibleType.COLLECTIBLE_MARKED) then return end
    local aim = uniqueMarkedAim(state.owner)
    local marked = state.marked
    if not aim or (marked and (marked.aim ~= GetPtrHash(aim)
        or marked.source ~= GetPtrHash(e.SpawnerEntity))) then return end
    return aim
end

local function markedPosition(aim, marked)
    return game:GetRoom():GetClampedPosition(aim.Position + marked.offset, 0)
end

local function trackAim(spring, position)
    if spring.lastAim then
        spring.offset = spring.offset - (position - spring.lastAim) * 0.12
        chase(spring, 0.87, 0.075)
        if spring.offset:Length() > 12 then spring.offset = spring.offset:Resized(12) end
    end
    spring.lastAim = Vector(position.X, position.Y)
end

local function followMarked(e, state, player, kind)
    local aim = markedAim(e, state, player, kind)
    if not aim then
        releaseMarked(e, state)
        return
    end
    local position = aim.Position
    local marked = state.marked
    if not marked then
        -- Every shot starts centered, including a late first binding.
        marked = {
            aim = GetPtrHash(aim), source = GetPtrHash(e.SpawnerEntity),
            offset = Vector.Zero, relativeSpeed = Vector.Zero,
        }
        state.marked = marked
    end
    trackAim(marked, position)
    e.Position = markedPosition(aim, marked)
    if e.Visible then
        marked.hidden = true
        e.Visible = false
    end
end

local function followPrimary(e, state, primary)
    primary = primary or uniquePrimary(state)
    if not primary then return end
    state.offset = state.offset or (state.start - primary:GetData()[key].start)
    if state.kind == gello then chase(state, 0.955, 0.0625) end
    e.Velocity = primary.Velocity + state.relativeSpeed
    e.Position = game:GetRoom():GetClampedPosition(primary.Position + state.offset, 0)
end

-- Lilith fires through Incubus. Pick once after all targets have spawned so
-- duplicate Incubi cannot switch the twins' reference when one hits a wall.
local function lilithAnchor(state, targets)
    local best, oldest
    for _, candidate in ipairs(targets) do
        local info = candidate:Exists() and candidate:GetData()[key]
        if info and info.owner == state.owner and info.born == state.born and not candidate:IsDead() then
            if info.kind == 0 then return candidate end
            if info.kind == incubus then
                local f = candidate.SpawnerEntity
                if f and f:Exists() and (not oldest or f.FrameCount > oldest.FrameCount
                    or (f.FrameCount == oldest.FrameCount and f.Index < oldest.Index)) then
                    best, oldest = candidate, f
                end
            end
        end
    end
    return best
end

-- The twins orbit the previous tick's Marked aim, even during the windup.
-- Move their native offsets to the current aim before the rockets sample them.
local function centerTwins(player, shot, targets)
    local owner = GetPtrHash(player)
    local aim = uniqueMarkedAim(owner)
    if not aim then return end
    for _, e in ipairs(targets) do
        local state = e:Exists() and e:GetData()[key]
        if state and state.kind == pair and state.lilith and state.owner == owner
            and (not state.shot or state.shot == shot) and state.born >= shot.born then
            local offset = Vector.Zero
            if e.FrameCount > 0 and shot.lastAim then offset = e.Position - shot.lastAim end
            e.Position = game:GetRoom():GetClampedPosition(aim.Position + offset, 0)
        end
    end
    shot.lastAim = aim.Position
end

local function followShot(e, state, player, shot)
    local primary = shot.main
    if not state.shot then
        if shot.impact or e.Timeout <= 0 then return end
        if state.kind == gello then
            local source = e.SpawnerEntity
            if state.skip == shot.born or not source or not source:Exists() then return end
            local id = GetPtrHash(source)
            shot.joined = shot.joined or {}
            if shot.joined[id] then return end
            shot.joined[id] = true
            e.Visible = true
            state.offset = Vector.Zero
        elseif state.born < shot.born then
            return
        end
        state.shot = shot
        e.Timeout = primary.Timeout
    end
    if state.shot ~= shot then return end
    if state.kind == gello and not player:HasCollectible(marked) then
        if state.marked then releaseMarked(e, state) end
        trackAim(state, primary.Position)
        hold(e, markedPosition(primary, state))
    elseif player:HasCollectible(marked) then
        -- The twins have native rotating offsets around the permanent aim.
        if state.kind == gello then followMarked(e, state, player, gello) end
    else
        if state.marked then releaseMarked(e, state) end
        followPrimary(e, state, primary)
    end
end

local function removeTargets(targets, shot, bodyOnly)
    for _, e in ipairs(targets) do
        local state = e:Exists() and e:GetData()[key]
        if state and state.shot == shot and (not bodyOnly or state.kind == innate) then e:Remove() end
    end
end

local function updateShot(player, shot, targets)
    local now, f, main = game:GetFrameCount(), shot.body, shot.main
    if not validShot(player, shot) then
        removeTargets(targets, shot)
        return
    end
    if not shot.returning then
        if not f:Exists() or (main and not main:Exists()) then
            removeTargets(targets, shot)
            return
        end
        -- Using Gello can also interrupt the windup before the first target.
        -- Only protect that gap while the item is raised, within the usual limit.
        if shot.usingGello and f.State == 1
            and (main or (player:IsHoldingItem() and now - shot.born < 20)) then
            f.State = 0
        end
        if not shot.impact or now < shot.impact then
            if player:HasCollectible(marked) then
                centerTwins(player, shot, targets)
            elseif now > shot.born and (main or (now - shot.born <= 3 and not player:IsHoldingItem())) then
                advanceAim(shot, player)
            end
        end
        if not main then
            if f.State == 0 and now - shot.born < 20 then return true end
            -- Clean up unbound twins if the windup was interrupted.
            for _, e in ipairs(targets) do
                local state = e:Exists() and e:GetData()[key]
                if state and state.kind == pair and state.lilith and not state.shot and state.owner == GetPtrHash(player)
                    and state.born >= shot.born then e:Remove() end
            end
            return
        end
        if not shot.impact or now < shot.impact then
            updateInnate(main, main:GetData()[key], player)
            for _, e in ipairs(targets) do
                local state = e:Exists() and e:GetData()[key]
                if state and state.lilith and state.owner == GetPtrHash(player) then
                    followShot(e:ToEffect(), state, player, shot)
                end
            end
            -- Keep the native weapon occupied after its last rocket has launched.
            if main.Timeout == 1 then
                shot.impact = now + 2
                for _, e in ipairs(targets) do
                    local state = e:Exists() and e:GetData()[key]
                    if state and state.shot == shot then e:ToEffect().Timeout = 100 end
                end
            end
            return true
        end
        for _, e in ipairs(targets) do
            local state = e:Exists() and e:GetData()[key]
            if state and state.shot == shot then
                e.Visible, state.marked, state.draw = false, nil, nil
                -- Start the active baby's cooldown at impact. Its next target
                -- stays hidden until the next volley, even during the blast.
                if state.kind == gello then e:Remove() end
            end
        end
        -- Fallback for a missing explosion callback on J514.
        if shot.blast and shot.blast:Exists() or not shot.blast and now < shot.impact + 19 then return true end
        shot.returning = now
        shot.auto = player:HasCollectible(marked)
        if not shot.auto then removeTargets(targets, shot) end
    end
    local age = now - shot.returning
    if not shot.auto then
        if not f:Exists() then
            if shot.gone then return end
            shot.gone = true
        end
        return age < 30
    end
    -- Marked never releases fire. Bring only the innate baby home, then let
    -- its replacement finish winding up before releasing the parked followers.
    if age <= 6 and f:Exists() then
        hold(f, f.Position + (player.Position - f.Position) / (7 - age))
        if age == 6 then
            removeTargets(targets, shot, true)
            f:Remove()
        end
    end
    if age >= 10 then
        removeTargets(targets, shot)
        return
    end
    return true
end

orbit:AddCallback(ModCallbacks.MC_POST_UPDATE, function()
    if not pendingTargets then return end
    pendingTargets = false
    local targets = Isaac.FindByType(EntityType.ENTITY_EFFECT, target)
    for _, e in ipairs(targets) do
        local state = e:Exists() and e:GetData()[key]
        if state and state.resume then
            e.Position, e.Velocity = state.resume, state.velocity
            state.resume, state.velocity = nil, nil
        end
    end
    for i = 0, game:GetNumPlayers() - 1 do
        local player = Isaac.GetPlayer(i)
        local data = player:GetData()
        local shot = data[key]
        if shot then
            if updateShot(player, shot, targets) then pendingTargets = true
            else data[key] = nil end
        end
    end
    for _, e in ipairs(targets) do
        local state = e:Exists() and e:GetData()[key]
        if state and state.lilithPair then
            local player, kind = sourceOf(e)
            if kind ~= pair or GetPtrHash(player) ~= state.owner or player:HasCollectible(marked)
                or not player:HasCollectible(epic) or player:GetPlayerType() ~= PlayerType.PLAYER_LILITH then
                e:GetData()[key] = nil
            else
                state.anchor = state.anchor or lilithAnchor(state, targets)
                if state.anchor and state.anchor:Exists() and not state.anchor:IsDead() then
                    followPrimary(e, state, state.anchor)
                    pendingTargets = true
                end
            end
        elseif state and state.shot and state.shot.returning and state.shot.auto
            and game:GetFrameCount() >= state.shot.returning + 10 then
            e:Remove()
        elseif state and state.lilith and state.kind == gello and not state.shot then
            -- Occupy the native weapon without giving it an independent timer.
            local owner, kind = sourceOf(e)
            if kind ~= gello or GetPtrHash(owner) ~= state.owner or owner:IsDead()
                or not owner:HasCollectible(epic) then
                e:Remove()
            else
                e.Visible = false
                e:ToEffect().Timeout = 100
                hold(e, owner.Position)
                pendingTargets = true
            end
        elseif state and not state.shot and state.kind == gello and e.FrameCount == 0 and not e:IsDead() then
            followMarked(e, state, sourceOf(e))
        end
    end
    alignRockets()
end)

orbit:AddCallback(ModCallbacks.MC_POST_EFFECT_UPDATE, function(_, e)
    local state = e:GetData()[key]
    if not state or state.kind == 0 or state.kind == incubus then return end
    if state.lock then
        -- On its last tick the rocket reads its parent again before exploding.
        -- Preserve the visible aim for that read, then resume the native motion.
        state.resume, state.velocity = e.Position, e.Velocity
        hold(e, state.lock)
        state.lock = nil
    end
    if state.kind == innate or state.lilith then return end
    local player, kind = sourceOf(e)
    if not player or GetPtrHash(player) ~= state.owner or kind ~= state.kind then
        if state.marked then releaseMarked(e, state) end
        return
    end
    if kind == pair and player:HasCollectible(CollectibleType.COLLECTIBLE_MARKED) then
        -- Keep this pair reticle native even if Marked is lost before impact.
        e:GetData()[key] = nil
        return
    end
    if e.FrameCount == 0 then return end
    if kind == gello and (state.marked or player:HasCollectible(CollectibleType.COLLECTIBLE_MARKED)) then
        followMarked(e, state, player, kind)
        return
    end
    -- Apply before rockets sample this target. POST_UPDATE also catches
    -- the case where the selected Incubus updated after the twins.
    if state.lilithPair then
        if state.anchor and state.anchor:Exists() and not state.anchor:IsDead() then
            followPrimary(e, state, state.anchor)
        end
        return
    end
    followPrimary(e, state)
end, target)

-- Interpolation can restore Gello's native position between simulation ticks.
-- Draw the main aim halfway and then at its destination. Never interpolate
-- against the native entity, which can still turn toward an enemy.
orbit:AddCallback(ModCallbacks.MC_POST_RENDER, function()
    for _, e in ipairs(Isaac.FindByType(EntityType.ENTITY_EFFECT, target)) do
        local state = e:Exists() and e:GetData()[key]
        if state and state.draw and not e:IsDead() then
            e:GetSprite():Render(Isaac.WorldToScreen(state.draw), Vector.Zero, Vector.Zero)
            state.draw = state.last
        elseif state and state.marked and state.marked.hidden and not e:IsDead() then
            local aim = markedAim(e, state, sourceOf(e))
            if not aim then
                releaseMarked(e, state)
            elseif not e.Visible then
                local screen = Isaac.WorldToScreen(markedPosition(aim, state.marked))
                e:GetSprite():Render(screen, Vector.Zero, Vector.Zero)
            end
        end
    end
end)
