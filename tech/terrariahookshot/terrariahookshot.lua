require "/scripts/vec2.lua"

function init()
  self.maxRange = config.getParameter("maxRange", 42)
  self.pullSpeed = config.getParameter("pullSpeed", 42)
  self.controlForce = config.getParameter("controlForce", 600)
  self.stopDistance = config.getParameter("stopDistance", 1.15)
  self.visualProjectile = config.getParameter("visualProjectile", "terrariahookshotvisual")
  self.chainProjectile = config.getParameter("chainProjectile", "terrariahookshotchainvisual")
  self.anchorProjectile = config.getParameter("anchorProjectile", "terrariahookshotanchorvisual")
  self.visualSpeed = config.getParameter("visualSpeed", 95)
  self.visualDelayMinimum = config.getParameter("visualDelayMinimum", 0.035)
  self.visualDelayMaximum = config.getParameter("visualDelayMaximum", 0.18)
  self.missTimeToLive = config.getParameter("missTimeToLive", 0.46)
  self.stuckCancelTime = config.getParameter("stuckCancelTime", 0.18)
  self.chainVisualSpacing = config.getParameter("chainVisualSpacing", 1.05)
  self.chainVisualInterval = config.getParameter("chainVisualInterval", 0)
  self.chainVisualTimeToLive = config.getParameter("chainVisualTimeToLive", 0.022)
  self.chainVisualMaxSegments = config.getParameter("chainVisualMaxSegments", 32)
  self.tetherLineWidth = config.getParameter("tetherLineWidth", 2)
  self.tetherLineColor = config.getParameter("tetherLineColor", {130, 210, 255, 220})
  self.directVelocityPull = config.getParameter("directVelocityPull", true)
  self.retargetMaxDrop = config.getParameter("retargetMaxDrop", 0.18)
  self.retargetFireDelay = config.getParameter("retargetFireDelay", 0.01)
  self.anchorProbeDepth = config.getParameter("anchorProbeDepth", 0.42)
  self.anchorProbeOutside = config.getParameter("anchorProbeOutside", 0.12)
  self.anchorProbeInterval = config.getParameter("anchorProbeInterval", 0.035)
  self.jumpReleaseSuppressTime = config.getParameter("jumpReleaseSuppressTime", 0.14)
  self.jumpReleaseVelocityCap = config.getParameter("jumpReleaseVelocityCap", 0)
  self.clearControlsOnJumpRelease = config.getParameter("clearControlsOnJumpRelease", true)
  self.collisionSet = config.getParameter("collisionSet", {"Null", "Block", "Dynamic", "Slippery"})

  self.state = "idle"
  self.cooldown = 0
  self.special2Last = false
  self.jumpLast = false
  self.lastDistance = nil
  self.stuckTimer = 0
  self.chainVisualTimer = 0
  self.localDrawableFailed = false
  self.retargetStartPosition = nil
  self.retargetTimer = 0
  self.anchorProbeStart = nil
  self.anchorProbeEnd = nil
  self.anchorProbeTimer = 0
  self.releaseJumpSuppressTimer = 0
end

function uninit()
  cancelHook(false)
  clearLocalTether()
end

function update(args)
  local dt = args.dt or 0.016
  if self.cooldown > 0 then
    self.cooldown = math.max(0, self.cooldown - dt)
  end

  local moves = args.moves or {}
  local special2 = moves.special2 == true or moves.special2 == 1
  local jump = moves.jump == true or moves.jump == 1

  if special2 and not self.special2Last and self.cooldown <= 0 then
    if self.state == "idle" then
      fireHookshot(false)
    elseif self.state == "latched" then
      retargetHookshot()
    else
      cancelHook(true)
    end
  end

  if jump and not self.jumpLast and self.state ~= "idle" then
    releaseHookByJump()
  end

  if self.releaseJumpSuppressTimer > 0 then
    suppressReleaseJump(dt)
  end

  if self.state == "retargetdelay" then
    updateRetargetDelay(dt)
  elseif self.state == "firing" then
    updateFiring(dt)
  elseif self.state == "pulling" then
    updatePulling(dt)
  elseif self.state == "latched" then
    updateLatched(dt)
  else
    tech.setToolUsageSuppressed(false)
    clearLocalTether()
  end

  self.special2Last = special2
  self.jumpLast = jump
end

function fireHookshot(releaseCurrentOnMiss)
  local start = firePosition()
  local aim = tech.aimPosition()
  local aimVector = world.distance(aim, start)

  if vec2.mag(aimVector) < 0.1 then
    aimVector = {mcontroller.facingDirection(), 0}
  end

  local direction = vec2.norm(aimVector)
  local endpoint = vec2.add(start, vec2.mul(direction, self.maxRange))
  local collision = world.lineTileCollisionPoint(start, endpoint, self.collisionSet)

  if not collision then
    spawnHookVisual(start, direction, self.maxRange, self.missTimeToLive)
    if releaseCurrentOnMiss then
      cancelHook(false)
    end
    self.cooldown = 0.15
    return false
  end

  local hitPosition = collision[1]
  local hitNormal = collision[2] or vec2.mul(direction, -1)
  local anchor = vec2.add(hitPosition, vec2.mul(hitNormal, 0.18))
  local probeStart = vec2.add(hitPosition, vec2.mul(hitNormal, self.anchorProbeOutside))
  local probeEnd = vec2.add(hitPosition, vec2.mul(hitNormal, -self.anchorProbeDepth))
  local distance = world.magnitude(start, anchor)
  local visualDelay = clamp(distance / self.visualSpeed, self.visualDelayMinimum, self.visualDelayMaximum)

  spawnHookVisual(start, direction, distance, visualDelay + 0.04)

  self.anchor = anchor
  self.anchorProbeStart = probeStart
  self.anchorProbeEnd = probeEnd
  self.anchorProbeTimer = self.anchorProbeInterval
  self.fireDelay = visualDelay
  self.lastDistance = nil
  self.stuckTimer = 0
  self.chainVisualTimer = 0
  self.holdPosition = nil
  self.retargetStartPosition = nil
  self.state = "firing"
  animator.setAnimationState("hook", "pull")
  tech.setToolUsageSuppressed(false)
  return true
end

function retargetHookshot()
  -- Terraria-style spidering: while latched, pressing Secondary Tech Action
  -- releases the old anchor, allows a tiny gravity drop, then fires toward
  -- the new aim point. Jump remains the full release.
  self.retargetStartPosition = mcontroller.position()
  self.retargetTimer = self.retargetFireDelay
  self.anchor = nil
  self.anchorProbeStart = nil
  self.anchorProbeEnd = nil
  self.anchorProbeTimer = 0
  self.holdPosition = nil
  self.lastDistance = nil
  self.stuckTimer = 0
  self.chainVisualTimer = 0
  self.state = "retargetdelay"
  animator.setAnimationState("hook", "idle")
  tech.setToolUsageSuppressed(false)
  clearLocalTether()
end

function updateRetargetDelay(dt)
  tech.setToolUsageSuppressed(false)
  constrainRetargetDrop()
  self.retargetTimer = self.retargetTimer - dt

  if self.retargetTimer <= 0 then
    local previousPosition = self.retargetStartPosition
    local fired = fireHookshot(false)

    if fired then
      self.retargetStartPosition = previousPosition
    else
      cancelHook(false)
    end
  end
end

function updateFiring(dt)
  tech.setToolUsageSuppressed(false)
  constrainRetargetDrop()

  if not anchorStillValid(dt) then
    cancelHook(false)
    return
  end

  self.fireDelay = self.fireDelay - dt

  if self.fireDelay <= 0 then
    self.state = "pulling"
    self.retargetStartPosition = nil
    self.lastDistance = world.magnitude(mcontroller.position(), self.anchor)
    self.stuckTimer = 0
    self.chainVisualTimer = 0
    spawnAnchorVisual()
  end
end

function constrainRetargetDrop()
  if not self.retargetStartPosition then return end

  local position = mcontroller.position()
  local minimumY = self.retargetStartPosition[2] - self.retargetMaxDrop

  if position[2] < minimumY then
    mcontroller.setPosition({position[1], minimumY})
    local velocity = mcontroller.velocity()
    if velocity[2] < 0 then
      mcontroller.setVelocity({velocity[1], 0})
    end
  end
end

function updatePulling(dt)
  tech.setToolUsageSuppressed(false)

  if not self.anchor then
    cancelHook(false)
    return
  end

  if not anchorStillValid(dt) then
    cancelHook(false)
    return
  end

  drawTether(dt)

  local position = mcontroller.position()
  local toAnchor = world.distance(self.anchor, position)
  local distance = vec2.mag(toAnchor)

  -- Latch a tiny bit early so direct high-speed pulls do not overshoot the target.
  if distance <= self.stopDistance or distance <= (self.pullSpeed * dt + self.stopDistance) then
    enterLatched()
    return
  end

  local direction = vec2.norm(toAnchor)
  local targetVelocity = vec2.mul(direction, self.pullSpeed)

  -- Terraria-style hooks should travel directly toward the stored anchor, not behave
  -- like a pendulum.  Direct velocity gives a straighter path than rope/reel force.
  if self.directVelocityPull then
    mcontroller.setVelocity(targetVelocity)
  else
    mcontroller.controlApproachVelocity(targetVelocity, self.controlForce)
  end

  -- If collision stops progress for several frames, cancel instead of endlessly
  -- pushing the player into an intervening wall or ceiling.
  if mcontroller.isColliding() and self.lastDistance and distance >= self.lastDistance - 0.04 then
    self.stuckTimer = self.stuckTimer + dt
    if self.stuckTimer >= self.stuckCancelTime then
      cancelHook(false)
      return
    end
  else
    self.stuckTimer = 0
  end

  self.lastDistance = distance
end

function enterLatched()
  self.state = "latched"
  self.holdPosition = mcontroller.position()
  self.stuckTimer = 0
  self.lastDistance = world.magnitude(self.holdPosition, self.anchor)
  mcontroller.setVelocity({0, 0})
  drawTether(0)
end

function updateLatched(dt)
  tech.setToolUsageSuppressed(false)

  if not self.anchor or not self.holdPosition then
    cancelHook(false)
    return
  end

  if not anchorStillValid(dt) then
    cancelHook(false)
    return
  end

  -- Hold the player at the arrival point until the tech key or jump cancels.
  -- This intentionally mimics Terraria's "remain affixed" behavior.
  mcontroller.setVelocity({0, 0})
  mcontroller.setPosition(self.holdPosition)
  drawTether(dt)
end

function drawTether(dt)
  if not self.anchor then return end

  local start = firePosition()

  -- Prefer a per-frame local drawable because localAnimator drawables can be
  -- cleared and redrawn every tick. This prevents old rope snapshots from
  -- fanning out while the player moves.
  if drawLocalLine(start, self.anchor) then
    return
  end

  -- Fallback: very short-lived chain projectiles. These are intentionally given
  -- near-frame-length TTLs so previous rope snapshots do not accumulate.
  drawChainSnapshot(dt, start)
end

function drawLocalLine(start, finish)
  if self.localDrawableFailed then return false end
  if type(localAnimator) ~= "table" then return false end
  if type(localAnimator.addDrawable) ~= "function" then return false end
  if type(localAnimator.clearDrawables) ~= "function" then return false end

  local ok = pcall(function()
    localAnimator.clearDrawables()
    localAnimator.addDrawable({
      line = {start, finish},
      width = self.tetherLineWidth,
      color = self.tetherLineColor,
      fullbright = true
    }, "Player-1")
  end)

  if not ok then
    self.localDrawableFailed = true
    clearLocalTether()
    return false
  end

  return true
end

function clearLocalTether()
  if type(localAnimator) == "table" and type(localAnimator.clearDrawables) == "function" then
    pcall(function()
      localAnimator.clearDrawables()
    end)
  end
end

function drawChainSnapshot(dt, start)
  if self.chainVisualInterval > 0 then
    self.chainVisualTimer = self.chainVisualTimer - dt
    if self.chainVisualTimer > 0 then return end
    self.chainVisualTimer = self.chainVisualInterval
  end

  local toAnchor = world.distance(self.anchor, start)
  local distance = vec2.mag(toAnchor)
  if distance <= 0.25 then return end

  local direction = vec2.norm(toAnchor)
  local segments = math.floor(distance / self.chainVisualSpacing)
  if segments < 1 then segments = 1 end
  if segments > self.chainVisualMaxSegments then segments = self.chainVisualMaxSegments end

  for i = 1, segments do
    local t = i / (segments + 1)
    local point = vec2.add(start, vec2.mul(toAnchor, t))
    spawnProjectile(self.chainProjectile, point, direction, self.chainVisualTimeToLive, 0.01)
  end
end

function spawnAnchorVisual()
  if self.anchor then
    spawnProjectile(self.anchorProjectile, self.anchor, {0, 1}, 0.16, 0.01)
  end
end


function releaseHookByJump()
  -- Jump is the full hook release input, but it should not spend the leg-tech
  -- air jump on the same keypress.  We clear queued movement controls where the
  -- engine allows it and briefly clamp upward velocity as a fallback.
  self.releaseJumpSuppressTimer = self.jumpReleaseSuppressTime
  cancelHook(true)
  suppressReleaseJump(0)
end

function suppressReleaseJump(dt)
  if self.releaseJumpSuppressTimer <= 0 then return end

  if self.clearControlsOnJumpRelease and type(mcontroller.clearControls) == "function" then
    pcall(function()
      mcontroller.clearControls()
    end)
  end

  local velocity = mcontroller.velocity()
  if velocity[2] > self.jumpReleaseVelocityCap then
    mcontroller.setVelocity({velocity[1], self.jumpReleaseVelocityCap})
  end

  self.releaseJumpSuppressTimer = math.max(0, self.releaseJumpSuppressTimer - dt)
end

function anchorStillValid(dt)
  if not self.anchorProbeStart or not self.anchorProbeEnd then
    return true
  end

  self.anchorProbeTimer = self.anchorProbeTimer - dt
  if self.anchorProbeTimer > 0 then
    return true
  end

  self.anchorProbeTimer = self.anchorProbeInterval

  local collision = world.lineTileCollisionPoint(self.anchorProbeStart, self.anchorProbeEnd, self.collisionSet)
  return collision ~= nil
end

function cancelHook(applyCooldown)
  self.state = "idle"
  self.anchor = nil
  self.anchorProbeStart = nil
  self.anchorProbeEnd = nil
  self.anchorProbeTimer = 0
  self.fireDelay = 0
  self.holdPosition = nil
  self.lastDistance = nil
  self.stuckTimer = 0
  self.chainVisualTimer = 0
  self.retargetStartPosition = nil
  self.retargetTimer = 0
  animator.setAnimationState("hook", "idle")
  tech.setToolUsageSuppressed(false)
  clearLocalTether()

  if applyCooldown then
    self.cooldown = 0.12
  end
end

function firePosition()
  local position = mcontroller.position()
  return vec2.add(position, {0, 0.6})
end

function spawnHookVisual(start, direction, distance, timeToLive)
  spawnProjectile(self.visualProjectile, start, direction, timeToLive, self.visualSpeed)
end

function spawnProjectile(projectileName, position, direction, timeToLive, speed)
  local sourceEntity = 0
  if entity and entity.id then
    sourceEntity = entity.id()
  end

  world.spawnProjectile(
    projectileName,
    position,
    sourceEntity,
    direction,
    false,
    {
      speed = speed,
      timeToLive = timeToLive,
      power = 0,
      damageKind = "noDamage",
      damageType = "NoDamage",
      piercing = true
    }
  )
end

function clamp(value, minimum, maximum)
  if value < minimum then return minimum end
  if value > maximum then return maximum end
  return value
end
