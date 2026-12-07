-- Server (Studio play test): make the HUD behave as on a phone or tablet with no keyboard, and stop catching.
workspace:SetAttribute("DgccForceTouch", true)
workspace:SetAttribute("DgccNoCatch", true)
return "touch mode forced, no-catch on"
