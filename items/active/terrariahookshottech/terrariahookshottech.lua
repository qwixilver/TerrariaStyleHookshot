function init()
  self.fireLast = false
  self.used = false
end

function update(dt, fireMode, shiftHeld)
  local firing = fireMode == "primary" or fireMode == "alt"
  if firing and not self.fireLast then
    unlockHookshotTech()
  end
  self.fireLast = firing
end

function activate(fireMode, shiftHeld)
  unlockHookshotTech()
end

function unlockHookshotTech()
  if self.used then return end
  self.used = true

  if player and player.makeTechAvailable then
    player.makeTechAvailable("terrariahookshot")
  end
  if player and player.enableTech then
    player.enableTech("terrariahookshot")
  end

  if animator and animator.setAnimationState then
    animator.setAnimationState("activation", "active")
  end

  if player and player.consumeItem then
    player.consumeItem({ name = "terrariahookshottech", count = 1 }, false, false)
    if player.cleanupItems then player.cleanupItems() end
  end
end
