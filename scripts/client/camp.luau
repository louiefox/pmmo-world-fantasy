hook.Add("Draw", "Camp.hunts", function()
    if view.data.hunts == nil then return end
    local width = math.clamp(view.width - 272, 158, 208)
    draw.rect(16, 80, width, 36, "172622ed")
    draw.rect(16, 80, 4, 36, "ffce67")
    draw.text(32, 103, "Camp hunts    " .. view.data.hunts, 15, "ffce67")
end)
