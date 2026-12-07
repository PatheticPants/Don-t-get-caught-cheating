return game:GetService("HttpService"):JSONEncode({ creatorType = tostring(game.CreatorType), creatorId = game.CreatorId, userId = game:GetService("StudioService"):GetUserId() })
