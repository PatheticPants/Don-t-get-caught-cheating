local pg = game.Players.LocalPlayer.PlayerGui
for _, g in { pg.DeskGuis.Booklet, pg.DeskGuis.Sheet } do g.Adornee.CanQuery = true end
return "canquery on"
