local ESP = {}

function ESP.Start(S)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local player = Players.LocalPlayer
    assert(Drawing and Drawing.new, "Drawing API is required")
    local cache, connections = {}, {}
    local alive, tracked = true, 0
    local function connect(signal, fn)
        local c = signal:Connect(fn)
        connections[#connections+1] = c
        return c
    end
    local names = {"Head","UpperTorso","LowerTorso","LeftUpperArm","LeftLowerArm","LeftHand",
        "RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot",
        "RightUpperLeg","RightLowerLeg","RightFoot","Torso","Left Arm","Right Arm","Left Leg","Right Leg"}
    local allowed = {}
    for _,name in ipairs(names) do allowed[name] = true end
    local bones15 = {{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
        {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
        {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
        {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
        {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"}}
    local bones6 = {{"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"}}
    local signs = {Vector3.new(-1,-1,-1),Vector3.new(1,-1,-1),Vector3.new(1,1,-1),Vector3.new(-1,1,-1),
        Vector3.new(-1,-1,1),Vector3.new(1,-1,1),Vector3.new(1,1,1),Vector3.new(-1,1,1)}
    local edges = {{1,2},{2,3},{3,4},{4,1},{5,6},{6,7},{7,8},{8,5},{1,5},{2,6},{3,7},{4,8}}
    local function newLines(n)
        local a = table.create(n)
        for i=1,n do
            local l = Drawing.new("Line")
            l.Visible = false; l.Color = S.Color; l.Thickness = 1; l.Transparency = 1
            a[i] = l
        end
        return a
    end
    local function hide(a)
        if a then for _,l in ipairs(a) do l.Visible = false end end
    end
    local function hideAll(d)
        if d.highlight then d.highlight:Destroy(); d.highlight = nil end
        if not d.hidden then hide(d.b2); hide(d.b3); hide(d.sk); d.hidden = true end
    end
    local function destroy(a)
        if a then for _,l in ipairs(a) do pcall(function() l:Destroy() end) end end
    end
    local function remove(model)
        local d = cache[model]
        if not d then return end
        cache[model] = nil; tracked -= 1
        for _,c in ipairs(d.events) do c:Disconnect() end
        destroy(d.b2); destroy(d.b3); destroy(d.sk)
        if d.highlight then d.highlight:Destroy(); d.highlight = nil end
    end
    local function register(h)
        local model = h.Parent
        if not model or not model:IsA("Model") or cache[model] or model == player.Character then return end
        local d = {h = h, parts = {}, events = {}, points = table.create(8), hidden = true}
        local function changed(p)
            if p:IsA("BasePart") and (allowed[p.Name] or p.Name == "Root" or p.Name == "HumanoidRootPart") then
                d.parts[p.Name] = p
            end
        end
        for _,p in ipairs(model:GetChildren()) do changed(p) end
        d.events[1] = model.ChildAdded:Connect(changed)
        d.events[2] = model.ChildRemoved:Connect(function(p)
            if d.parts[p.Name] == p then d.parts[p.Name] = nil end
        end)
        cache[model] = d; tracked += 1
    end
    connect(Workspace.DescendantAdded,function(o) if o:IsA("Humanoid") then register(o) end end)
    connect(Workspace.DescendantRemoving,function(o)
        if cache[o] then remove(o)
        elseif o:IsA("Humanoid") and cache[o.Parent] and cache[o.Parent].h == o then remove(o.Parent) end
    end)
    for _,o in ipairs(Workspace:GetDescendants()) do if o:IsA("Humanoid") then register(o) end end

    local function project(cam, p)
        local v = cam:WorldToViewportPoint(p)
        if v.Z <= 0.1 then return nil end
        return Vector2.new(v.X,v.Y)
    end
    local function line(l,a,b,viewport)
        if not a or not b or (a.X < 0 and b.X < 0) or (a.Y < 0 and b.Y < 0)
            or (a.X > viewport.X and b.X > viewport.X) or (a.Y > viewport.Y and b.Y > viewport.Y) then
            l.Visible = false; return
        end
        l.From = a; l.To = b; l.Color = S.Color; l.Thickness = 1; l.Visible = true
    end


    local function bounds(cam,d,root)
        local basis = root.CFrame
        local lx,ly,lz = math.huge,math.huge,math.huge
        local hx,hy,hz = -math.huge,-math.huge,-math.huge
        local x0,y0,x1,y1 = math.huge,math.huge,-math.huge,-math.huge
        local found, near = false,false
        for name,p in pairs(d.parts) do
            if allowed[name] then
                local cf,half = p.CFrame,p.Size*0.5
                for _,sign in ipairs(signs) do
                    local w = cf:PointToWorldSpace(sign*half)
                    found = true
                    if S.Box3D then
                        local v = basis:PointToObjectSpace(w)
                        lx = math.min(lx,v.X); ly = math.min(ly,v.Y); lz = math.min(lz,v.Z)
                        hx = math.max(hx,v.X); hy = math.max(hy,v.Y); hz = math.max(hz,v.Z)
                    end
                    if S.Box2D then
                        local q = project(cam,w)
                        if q then
                            x0 = math.min(x0,q.X); y0 = math.min(y0,q.Y)
                            x1 = math.max(x1,q.X); y1 = math.max(y1,q.Y)
                        else near = true end
                    end
                end
            end
        end
        return found,near,x0,y0,x1,y1,lx,ly,lz,hx,hy,hz,basis
    end
    local function updateBoxes(cam,d,root,view)
        if not S.Box2D and not S.Box3D then hide(d.b2); hide(d.b3); return end
        local found,near,x0,y0,x1,y1,lx,ly,lz,hx,hy,hz,basis = bounds(cam,d,root)
        if not found then hide(d.b2); hide(d.b3); return end
        if S.Box2D and not near and x1 >= 0 and y1 >= 0 and x0 <= view.X and y0 <= view.Y then
            d.b2 = d.b2 or newLines(4)
            local pad = 3
            local a,b = Vector2.new(x0-pad,y0-pad),Vector2.new(x1+pad,y0-pad)
            local c,e = Vector2.new(x1+pad,y1+pad),Vector2.new(x0-pad,y1+pad)
            line(d.b2[1],a,b,view); line(d.b2[2],b,c,view); line(d.b2[3],c,e,view); line(d.b2[4],e,a,view)
        else hide(d.b2) end
        if S.Box3D then
            local center = Vector3.new((lx+hx)*0.5,(ly+hy)*0.5,(lz+hz)*0.5)
            local half = Vector3.new((hx-lx)*0.5,(hy-ly)*0.5,(hz-lz)*0.5) + Vector3.new(0.03,0.03,0.03)
            local valid = true
            for i,sign in ipairs(signs) do
                d.points[i] = project(cam,basis:PointToWorldSpace(center+sign*half))
                if not d.points[i] then valid = false end
            end
            if valid then
                d.b3 = d.b3 or newLines(12)
                for i,e in ipairs(edges) do line(d.b3[i],d.points[e[1]],d.points[e[2]],view) end
            else hide(d.b3) end
        else hide(d.b3) end
    end
    local function updateSkeleton(cam,d,view)
        if not S.Skeleton then hide(d.sk); return end
        d.sk = d.sk or newLines(#bones15)
        local bones = d.parts.UpperTorso and bones15 or bones6
        for i,l in ipairs(d.sk) do
            local bone = bones[i]
            local a = bone and d.parts[bone[1]]
            local b = bone and d.parts[bone[2]]
            if a and b then line(l,project(cam,a.Position),project(cam,b.Position),view) else l.Visible = false end
        end
    end

    local function updateChams(model,d)
        if not S.Chams then
            if d.highlight then d.highlight:Destroy(); d.highlight = nil end
            return
        end
        if not d.highlight or not d.highlight.Parent then
            local h = Instance.new("Highlight")
            h.Name = "VioletOutline"
            h.Adornee = model
            h.FillTransparency = 1
            h.OutlineTransparency = 0
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.OutlineColor = S.ChamsColor
            h.Parent = model
            d.highlight = h
        elseif d.highlight.OutlineColor ~= S.ChamsColor then
            d.highlight.OutlineColor = S.ChamsColor
        end
    end
    connect(RunService.RenderStepped,function()
        local cam=Workspace.CurrentCamera
        if not cam then for _,d in pairs(cache) do hideAll(d) end; return end
        local view=cam.ViewportSize
        local cp=cam.CFrame.Position
        for model,d in pairs(cache) do
            if d.h.Parent~=model or not model:IsDescendantOf(Workspace) then remove(model)
            elseif not S.Enabled or not (S.Box2D or S.Box3D or S.Skeleton or S.Chams) or model==player.Character or d.h.Health<=0 then hideAll(d)
            else
                local root=d.parts.HumanoidRootPart or d.parts.Root or d.parts.UpperTorso or d.parts.Torso or d.parts.Head
                if not root or (root.Position-cp).Magnitude>S.Distance then hideAll(d)
                else

                    local p=cam:WorldToViewportPoint(root.Position)
                    local margin=math.max(120,view.Y*0.2)
                    if p.Z<=0.1 or p.X < -margin or p.Y < -margin or p.X > view.X+margin or p.Y > view.Y+margin then hideAll(d)
                    else d.hidden=false; updateBoxes(cam,d,root,view); updateSkeleton(cam,d,view); updateChams(model,d) end
                end
            end
        end
    end)

    local function cleanup()
        if not alive then return end
        alive=false
        for _,c in ipairs(connections) do c:Disconnect() end
        for model in pairs(cache) do remove(model) end
        table.clear(connections)
    end
    return {Destroy=cleanup, GetCount=function() return tracked end}
end

return ESP
