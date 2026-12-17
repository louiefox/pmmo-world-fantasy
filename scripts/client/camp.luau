hook.Add("Draw", "Camp.hunts", function()
    if view.data.hunts == nil then return end
    draw.rect(16, 80, 208, 36, "172622ed")
    draw.rect(16, 80, 4, 36, "ffce67")
    draw.text(32, 103, "Camp hunts    " .. view.data.hunts, 15, "ffce67")
end)
