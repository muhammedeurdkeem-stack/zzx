local UI = {}

function UI.Start(S, getCount, onUnload)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local Workspace = game:GetService("Workspace")
    local CoreGui = game:GetService("CoreGui")
    local player = Players.LocalPlayer
    local connections = {}
    local alive = true
    local function connect(signal, fn)
        local c = signal:Connect(fn)
        connections[#connections+1] = c
        return c
    end
    local C = {
        bg = Color3.fromRGB(13,14,16), sidebar = Color3.fromRGB(17,18,21),
        panel = Color3.fromRGB(9,12,12), border = Color3.fromRGB(35,38,40),
        row = Color3.fromRGB(20,23,24), text = Color3.fromRGB(221,222,226),
        muted = Color3.fromRGB(112,117,126), accent = Color3.fromRGB(161,79,230),
        white = Color3.new(1,1,1), off = Color3.fromRGB(48,51,55)
    }
    local function make(class,parent,props)
        local o = Instance.new(class)
        for k,v in pairs(props or {}) do o[k] = v end
        o.Parent = parent
        return o
    end
    local function round(o,r) make("UICorner",o,{CornerRadius=UDim.new(0,r)}) end
    local function stroke(o,color) make("UIStroke",o,{Color=color or C.border,Thickness=1}) end
    local function frame(parent,x,y,w,h,color)
        return make("Frame",parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=color,BorderSizePixel=0})
    end
    local function text(parent,value,x,y,w,h,size,color,font)
        return make("TextLabel",parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,
            Text=value,TextColor3=color or C.text,TextSize=size or 12,Font=font or Enum.Font.GothamMedium,TextXAlignment=Enum.TextXAlignment.Left})
    end
    local function button(parent,value,x,y,w,h,color)
        local b = make("TextButton",parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=color or C.row,
            BorderSizePixel=0,AutoButtonColor=false,Text=value,TextColor3=C.text,Font=Enum.Font.GothamMedium,TextSize=12})
        round(b,4); return b
    end
    local gui = make("ScreenGui",nil,{Name="VioletVisualsV2",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=100})
    local ok = pcall(function() gui.Parent = CoreGui end)
    if not ok then gui.Parent = player:WaitForChild("PlayerGui") end
    local main = make("Frame",gui,{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(780,420),
        BackgroundColor3=C.bg,BorderSizePixel=0,ClipsDescendants=true})
    round(main,8); stroke(main)
    local scale = make("UIScale",main,{Scale=1})
    local side = frame(main,0,0,136,420,C.sidebar)
    local accent = frame(side,15,25,3,23,C.accent); round(accent,2)
    text(side,"VIOLET",26,20,102,22,17,C.text,Enum.Font.GothamBold)
    text(side,"VISUAL INTERFACE",26,42,105,15,8,C.muted)
    text(side,"NAVIGATION",16,82,100,15,9,C.muted)
    local header = text(main,"MAIN  /  VISUAL",154,14,530,24,12,C.muted,Enum.Font.GothamBold)
    local close = button(main,"×",742,14,24,24,C.row); close.TextSize=18
    connect(close.Activated,function() gui.Enabled=false end)
    local pages, tabs = {},{}
    local function page(name,idx)
        local p = frame(main,150,50,616,350,C.bg); p.BackgroundTransparency=1
        pages[name]=p
        local b = button(side,"",10,105+(idx-1)*49,116,42,C.sidebar)
        local marker = frame(b,0,7,3,28,C.accent); round(marker,2)
        local labels={Visual="VISUAL",Combat="COMBAT",Misc="MISC"}
        local icon = text(b,({Visual="◉",Combat="⊕",Misc="≡"})[name],12,0,25,42,19,C.muted)
        local label = text(b,labels[name],41,0,70,42,11,C.text)
        tabs[name]={b=b,marker=marker,icon=icon,label=label}
        return p
    end
    local function selectTab(name)
        for key,p in pairs(pages) do
            local selected=key==name; p.Visible=selected
            local t=tabs[key]; t.marker.Visible=selected; t.b.BackgroundColor3=selected and C.row or C.sidebar
            t.icon.TextColor3=selected and C.accent or C.muted; t.label.TextColor3=selected and C.text or C.muted
        end
        header.Text="MAIN  /  "..string.upper(name)
    end
    local visual, combat, misc = page("Visual",1),page("Combat",2),page("Misc",3)
    for name,t in pairs(tabs) do connect(t.b.Activated,function() selectTab(name) end) end
    local status = text(side,"0 HUMANOIDS",16,365,111,20,10,C.accent)
    text(side,"RSHIFT  /  MENU",16,388,112,18,9,C.muted)
    local function panel(parent,title,x,y,w,h)
        local f=frame(parent,x,y,w,h,C.panel); round(f,5); stroke(f)
        text(f,title,12,7,w-24,23,11,C.muted,Enum.Font.GothamBold)
        return f
    end
    local function toggle(parent,label,description,key,y,w)
        local b=button(parent,"",10,y,w-20,40,C.panel)
        text(b,label,3,0,w-78,20,12,C.text)
        text(b,description,3,18,w-78,16,9,C.muted)
        local track=frame(b,w-56,11,34,17,C.off); round(track,10)
        local knob=frame(track,2,2,13,13,C.white); round(knob,8)
        local function refresh()
            track.BackgroundColor3=S[key] and C.accent or C.off
            knob.Position=UDim2.fromOffset(S[key] and 19 or 2,2)
        end
        connect(b.Activated,function() S[key]=not S[key]; refresh() end); refresh()
    end
    local activeSlider
    local function slider(parent,label,key,min,max,step,y,w)
        text(parent,label,14,y,w-70,20,11,C.text)
        local val=text(parent,"",w-68,y,54,20,11,C.text); val.TextXAlignment=Enum.TextXAlignment.Right
        local bar=frame(parent,15,y+26,w-30,5,C.row); round(bar,3)
        local fill=frame(bar,0,0,0,5,C.accent); round(fill,3)
        local knob=frame(bar,0,-4,13,13,C.bg); round(knob,7); stroke(knob,C.accent)
        local hit=make("TextButton",bar,{Position=UDim2.fromOffset(0,-9),Size=UDim2.new(1,0,0,23),BackgroundTransparency=1,Text="",AutoButtonColor=false})
        local function refresh()
            local a=(S[key]-min)/(max-min)
            fill.Size=UDim2.new(a,0,1,0); knob.Position=UDim2.new(a,-6,0,-4); val.Text=tostring(S[key])
        end
        local function set(x)
            local a=math.clamp((x-bar.AbsolutePosition.X)/math.max(1,bar.AbsoluteSize.X),0,1)
            S[key]=math.clamp(min+math.floor((max-min)*a/step+0.5)*step,min,max); refresh()
        end
        connect(hit.InputBegan,function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then activeSlider=set; set(i.Position.X) end end)
        refresh()
    end
    local v1=panel(visual,"ESP  /  COMPONENTS",0,0,330,222)
    toggle(v1,"ESP - ENABLE","Master rendering switch","Enabled",32,330)
    toggle(v1,"2D BOUNDING BOX","Projected body-part bounds","Box2D",77,330)
    toggle(v1,"3D BOUNDING BOX","Root-oriented wireframe","Box3D",122,330)
    toggle(v1,"SKELETON","R15 / R6 body connections","Skeleton",167,330)
    local v2=panel(visual,"ESP  /  RENDERING",342,0,274,222)
    slider(v2,"MAXIMUM DISTANCE","Distance",100,3000,50,34,274)
    slider(v2,"LINE THICKNESS","Thickness",1,4,1,94,274)
    slider(v2,"2D BOX PADDING","Padding",0,12,1,154,274)
    local v3=panel(visual,"ESP  /  COLOR",0,234,330,116)
    local palette={C.white,Color3.fromRGB(168,85,247),Color3.fromRGB(65,204,255),Color3.fromRGB(77,232,148),Color3.fromRGB(255,94,106),Color3.fromRGB(255,201,92)}
    local swatches={}
    for i,col in ipairs(palette) do
        local b=button(v3,"",15+(i-1)*51,44,39,34,col)
        local border=make("UIStroke",b,{Color=C.text,Thickness=2,Enabled=i==1})
        swatches[i]=border
        connect(b.Activated,function() S.Color=col; for j,s in ipairs(swatches) do s.Enabled=j==i end end)
    end
    local v4=panel(visual,"TARGET FILTER",342,234,274,116)
    text(v4,"HUMANOID REQUIRED",14,35,244,19,11,C.accent)
    text(v4,"Body geometry only / excludes equipment",14,56,248,19,10,C.muted)
    text(v4,"Local character and dead models ignored",14,75,248,19,10,C.muted)
    local c1=panel(combat,"COMBAT  /  RESERVED",0,0,616,106)
    text(c1,"No combat modules configured.",14,36,580,24,14,C.text)
    text(c1,"This tab is available for future authorized game features.",14,65,580,18,11,C.muted)
    local m1=panel(misc,"INTERFACE",0,0,330,120)
    toggle(m1,"SHOW TARGET COUNT","Display registered humanoid count","ShowCount",35,330)
    local hideBtn=button(m1,"HIDE MENU",13,82,304,25,C.row); connect(hideBtn.Activated,function() gui.Enabled=false end)
    local m2=panel(misc,"SESSION",342,0,274,120)
    local unload=button(m2,"UNLOAD INTERFACE",12,43,250,38,Color3.fromRGB(45,23,36))
    unload.TextColor3=Color3.fromRGB(255,147,163)
    local dragStart,dragPosition
    main.Active=true
    -- A separate top strip handles dragging without intercepting controls below it.
    local drag=make("TextButton",main,{Position=UDim2.fromOffset(137,0),Size=UDim2.fromOffset(600,46),BackgroundTransparency=1,Text="",AutoButtonColor=false,ZIndex=5})
    connect(drag.InputBegan,function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then dragStart=i.Position; dragPosition=main.Position end
    end)
    connect(UIS.InputChanged,function(i)
        if i.UserInputType~=Enum.UserInputType.MouseMovement then return end
        if activeSlider then activeSlider(i.Position.X) end
        if dragStart then
            local d=i.Position-dragStart
            main.Position=UDim2.new(dragPosition.X.Scale,dragPosition.X.Offset+d.X,dragPosition.Y.Scale,dragPosition.Y.Offset+d.Y)
        end
    end)
    connect(UIS.InputEnded,function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then activeSlider=nil; dragStart=nil end end)
    connect(UIS.InputBegan,function(i,processed) if not processed and i.KeyCode==S.MenuKey then gui.Enabled=not gui.Enabled end end)

    local function cleanup()
        if not alive then return end
        alive=false
        for _,c in ipairs(connections) do c:Disconnect() end
        table.clear(connections)
        gui:Destroy()
    end
    connect(unload.Activated,onUnload)
    selectTab("Visual")
    local lastCount,lastView,lastShow
    connect(RunService.RenderStepped,function()
        local cam=Workspace.CurrentCamera
        if cam then
            local view=cam.ViewportSize
            if view~=lastView then
                lastView=view
                scale.Scale=math.min(1,math.max(0.2,math.min((view.X-24)/780,(view.Y-24)/420)))
            end
        end
        local tracked=getCount()
        if lastCount~=tracked or lastShow~=S.ShowCount then
            lastCount=tracked; lastShow=S.ShowCount
            status.Text=tostring(tracked).." HUMANOIDS"; status.Visible=S.ShowCount
        end
    end)
    return {Destroy=cleanup}
end

return UI
