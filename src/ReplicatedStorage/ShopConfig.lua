local ShopConfig = {}

ShopConfig.RemoteName = "ShopRequest"
ShopConfig.FeedbackRemoteName = "ShopFeedback"

ShopConfig.Items = {
	{
		Id = "SpeedBoost",
		Name = "Super Speed",
		Price = 35,
		Description = "Run 25% faster for 45 seconds.",
		Effect = "speed",
		Duration = 45,
		Multiplier = 1.25,
	},
	{
		Id = "JumpBoost",
		Name = "Super Jump",
		Price = 40,
		Description = "Jump higher for 60 seconds.",
		Effect = "jump",
		Duration = 60,
		JumpPower = 72,
	},
	{
		Id = "SafetyBubble",
		Name = "Safety Bubble",
		Price = 55,
		Description = "Blocks one mistake and returns you to your checkpoint.",
		Effect = "shield",
		Charges = 1,
	},
	{
		Id = "SkipStage",
		Name = "Skip Stage",
		Price = 95,
		Description = "Skip to the next checkpoint, not the final win platform.",
		Effect = "skip",
	},
}

ShopConfig.Order = {
	"SpeedBoost",
	"JumpBoost",
	"SafetyBubble",
	"SkipStage",
}

function ShopConfig.getItem(itemId)
	for _, item in ipairs(ShopConfig.Items) do
		if item.Id == itemId then
			return item
		end
	end
	return nil
end

return ShopConfig
