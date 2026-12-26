local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local Liquid={}
function Liquid:CreateWindow(config)
    config=config or {}
    assert(player,"Liquid requires a LocalScript")
    local title=config.Title or "Liquid"
    local window={}
    local connections, animations, timers = {}, {}, {}
    local alive = true
    local rgb,xy,uv=Color3.fromRGB,UDim2.fromOffset,UDim2.fromScale
    local white,muted,ink=rgb(248,249,252),rgb(194,199,210),rgb(19,24,28)
    local colors={rgb(132,249,204),rgb(124,190,255),rgb(192,163,255),rgb(255,154,177),rgb(255,199,124),rgb(230,237,248)}
    local themes={
        Graphite={rgb(18,21,26),rgb(47,54,60),rgb(73,79,89)},
        Ocean={rgb(11,31,43),rgb(32,66,79),rgb(63,98,116)},
        Violet={rgb(34,24,49),rgb(67,50,87),rgb(102,88,124)},
        Midnight={rgb(14,20,41),rgb(37,49,81),rgb(65,79,115)}
    }
    local state={motion=true,scale=100,notifications=true,duration=4,accent=colors[1],theme="Graphite",menuKey=Enum.KeyCode.Home}
    state.menuKey=config.Key or Enum.KeyCode.Home
    state.theme=config.Theme or "Graphite"
    assert(themes[state.theme],"Unknown theme")
    state.accent=config.Accent or state.accent
    state.motion=config.Animations~=false
    local function make(class, parent, props)
        local obj = Instance.new(class)
        for k,v in pairs(props or {}) do obj[k] = v end
        obj.Parent = parent
        return obj
    end
    local function connect(signal, fn)
        local c = signal:Connect(function(...)
            if alive then fn(...) end
        end)
        table.insert(connections, c)
        return c
    end
    local function later(seconds, fn)
        local thread
        thread = task.delay(seconds, function()
            timers[thread] = nil
            if alive then fn() end
        end)
        timers[thread] = true
    end
    local function tween(obj,props,seconds)
        if not alive then return end
        local bucket=animations[obj] or {}
        animations[obj]=bucket
        for key,value in pairs(props) do
            if bucket[key] then bucket[key]:Cancel();bucket[key]:Destroy();bucket[key]=nil end
            if state.motion and seconds~=0 then
                local t=TweenService:Create(obj,TweenInfo.new(seconds or .24,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{[key]=value})
                bucket[key]=t
                t:Play()
            else
                obj[key]=value
            end
        end
    end
    local function round(obj,r)
        make("UICorner",obj,{CornerRadius=UDim.new(0,r)})
    end
    local function stroke(obj,transparency)
        return make("UIStroke",obj,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=white,Transparency=transparency or .72,Thickness=1})
    end
    local function box(parent,x,y,w,h,color,r)
        local f=make("Frame",parent,{Position=xy(x,y),Size=xy(w,h),BackgroundTransparency=color and 0 or 1,BackgroundColor3=color or white,BorderSizePixel=0})
        if r then round(f,r) end
        return f
    end
    local function label(parent,value,pos,size,font,color,bold)
        return make("TextLabel",parent,{BackgroundTransparency=1,Position=pos,Size=size,Text=value,TextColor3=color or white,TextSize=font or 16,Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
    end
    local function txt(parent,value,x,y,w,h,size,color,bold)
        return label(parent,value,xy(x,y),xy(w,h),size,color,bold)
    end
    local function textButton(parent,value,pos,size)
        local b=make("TextButton",parent,{Position=pos,Size=size,Text=value,TextSize=16,Font=Enum.Font.GothamMedium,TextColor3=white,BackgroundColor3=white,BackgroundTransparency=1,AutoButtonColor=false,BorderSizePixel=0})
        return b
    end
    local function hit(parent,x,y,w,h,fn)
        local b=textButton(parent,"",xy(x,y),xy(w,h))
        b.ZIndex=4
        if fn then connect(b.Activated,fn) end
        return b
    end
    local painters={}
    local function paint(fn)
        table.insert(painters,fn)
        fn(0)
    end
    local function tint(obj,key,index)
        paint(function(t)
            tween(obj,{[key]=index and themes[state.theme][index] or state.accent},t)
        end)
    end
    local function refresh()
        for _,fn in ipairs(painters) do fn(.42) end
    end
    local function curve(parent,nodes,closed,width)
        local points={}
        for i,n in ipairs(nodes) do
            points[i]=Path2DControlPoint.new(
                uv(n[1]/24,n[2]/24),
                uv((n[3] or 0)/24,(n[4] or 0)/24),
                uv((n[5] or 0)/24,(n[6] or 0)/24)
            )
        end
        local shape=Instance.new("Path2D")
        shape.Thickness=width or 1.85
        shape.Color3=white
        shape.Visible=true
        shape:SetControlPoints(points)
        shape.Closed=closed==true
        shape.Parent=parent
        return shape
    end
    local function circle(x,y,r)
        local k=r*.55228475
        return {{x,y-r,-k,0,k,0},{x+r,y,0,-k,0,k},{x,y+r,k,0,-k,0},{x-r,y,0,k,0,-k}}
    end
    local function cog()
        local nodes={}
        for tooth=0,5 do
            local angle=tooth*math.pi/3
            local c,s=math.cos(angle),math.sin(angle)
            local function node(x,y,ax,ay,bx,by)
                nodes[#nodes+1]={12+x*c-y*s,12+y*c+x*s,ax*c-ay*s,ay*c+ax*s,bx*c-by*s,by*c+bx*s}
            end
            node(-3.1,-7.55,-.78,.32,1.6,-.66)
            node(-.95,-10.25,-1.92,0,0,0)
            node(.95,-10.25,0,0,1.92,0)
            node(3.1,-7.55,-1.6,-.66,.78,.32)
        end
        return nodes
    end
    local tabIcons={}
    local function icon(p,n,index)
        local parts={}
        local function draw(nodes,closed,weight)
            parts[#parts+1]=curve(p,nodes,closed,weight)
        end
        if n==1 then
            draw({
                {5,3,-1.66,0},{19,3,0,0,1.66,0},{22,6,0,-1.66},{22,14,0,0,0,1.66},
                {19,17,1.66,0},{5,17,0,0,-1.66,0},{2,14,0,1.66},{2,6,0,0,0,-1.66}
            },true)
            draw({{12,17},{12,21}})
            draw({{7.5,21},{16.5,21}})
        elseif n==2 then
            draw({
                {7.4,5,-3.15,0},{16.6,5,0,0,3.15,0},{21.3,10.45,-.66,-3.12,.46,2.2},
                {22.4,16.75,0,-1.28,0,1.54},{20.1,19.1,1.28,0,-1.06,0},
                {16.45,16,1.52,1.62,-.48,-.5},{15.15,15.5,.57,0},
                {8.85,15.5,0,0,-.57,0},{7.55,16,.48,-.5,-1.52,1.62},
                {3.9,19.1,1.06,0,-1.28,0},{1.6,16.75,0,1.54,0,-1.28},{2.7,10.45,-.46,2.2,.66,-3.12}
            },true)
            draw({{5.5,10.4},{9.9,10.4}},false,1.7)
            draw({{7.7,8.2},{7.7,12.6}},false,1.7)
            draw(circle(14.9,11.65,.55),true,1.15)
            draw(circle(17.5,9.05,.55),true,1.15)
        elseif n==3 then
            draw({{12,1.9},{12,3.7}})
            draw({
                {12,3.7,-3.8,0,3.8,0},{18.4,10,0,-3.65,0,4.35},
                {20.55,16.7,0,-1.17,0,.92},{19.25,18,.84,0},
                {4.75,18,0,0,-.84,0},{3.45,16.7,0,.92,0,-1.17},{5.6,10,0,4.35,0,-3.65}
            },true)
            draw({{9.6,20.8,0,0,1,1.85},{14.4,20.8,-1,1.85}})
        else
            draw(cog(),true)
            draw(circle(12,12,3.35),true)
        end
        tabIcons[index]=parts
    end
    local gui=make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="Liquid",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=20})
    local root=make("CanvasGroup",gui,{AnchorPoint=Vector2.new(.5,.5),Position=uv(.5,.5),Size=xy(672,484),BackgroundTransparency=1})
    round(root,12)
    local backdrop=box(root,0,0,672,484,white,12)
    tint(backdrop,"BackgroundColor3",1)
    stroke(backdrop,.65)
    local scale=make("UIScale",root,{Scale=1})
    local function fit()
        local s=gui.AbsoluteSize
        scale.Scale=math.max(.1,math.min(state.scale/100,(s.X-16)/672,(s.Y-16)/484))
    end
    connect(gui:GetPropertyChangedSignal("AbsoluteSize"),fit)
    fit()
    local header=box(root,0,0,612,64)
    header.Active=true
    local logo=box(header,16,13,38,38)
    curve(logo,{{12,1.85,-.54,0,.54,0},{19.6,14.25,0,-4.2,0,4.2},{12,21.85,4.2,0,-4.2,0},{4.4,14.25,0,4.2,0,-4.2}},true,2.55)
    curve(logo,{{7.8,14.3,0,0,.15,2.1},{11.45,18.3,-1.85,-.22}},false,2.1)
    txt(header,title,59,0,540,64,31,white,true)
    local close=textButton(root,"",xy(618,10),xy(44,44))
    round(close,10)
    curve(close,{{7.65,7.65},{16.35,16.35}},false,2.25)
    curve(close,{{16.35,7.65},{7.65,16.35}},false,2.25)
    connect(close.MouseEnter,function() tween(close,{BackgroundTransparency=.87}) end)
    connect(close.MouseLeave,function() tween(close,{BackgroundTransparency=1}) end)
    local function divider(p,x,y,w,h)
        local f=box(p,x,y,w,h or 1,white)
        tint(f,"BackgroundColor3",3)
    end
    divider(root,0,64,672)
    divider(root,181,65,1,419)
    local function scroll(parent,x,y,w,h)
        return make("ScrollingFrame",parent,{Position=xy(x,y),Size=xy(w,h),CanvasSize=xy(0,0),ScrollingDirection=Enum.ScrollingDirection.Y,BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,ScrollBarImageColor3=muted})
    end
    local sidebar=scroll(root,0,65,181,419)
    local selected=box(sidebar,0,14,177,54,white,6)
    tint(selected,"BackgroundColor3",2)
    tint(box(selected,0,0,6,54,white,2),"BackgroundColor3")
    local tabs,pages={},{}
    local capturing,activeDrag,currentPage,confirm,editing
    local bindLabels={}
    local function stopCapture()
        if capturing then bindLabels[capturing].Text=capturing.key.Name end
        capturing=nil
    end
    local function endDrag()
        local old=activeDrag
        activeDrag=nil
        if old and old.finish then old.finish() end
    end
    local function colorTabs(t)
        for i,parts in ipairs(tabIcons) do
            local color=tabs[currentPage]==i and state.accent or rgb(223,227,235)
            for _,shape in ipairs(parts) do
                tween(shape,{Color3=color},t)
            end
        end
    end
    paint(colorTabs)
    local function selectTab(name)
        if editing then editing:ReleaseFocus(false) end
        stopCapture()
        endDrag()
        if confirm then confirm.Visible=false end
        currentPage=name
        colorTabs(.2)
        local index=tabs[name]
        local top=14+57*(index-1)
        local scrollY=sidebar.CanvasPosition.Y
        if top<scrollY or top+54>scrollY+419 then sidebar.CanvasPosition=Vector2.new(0,math.max(0,top-180)) end
        tween(selected,{Position=xy(0,14+57*(index-1))},.32)
        for key,p in pairs(pages) do p.Visible=key==name end
        local page=pages[name]
        page.Position=xy(state.motion and 216 or 206,65)
        tween(page,{Position=xy(206,65)},.28)
    end
    local function page(name,index,glyph)
        local tab=box(sidebar,0,14+(index-1)*57,177,54)
        icon(box(tab,22,15,24,24),glyph,index)
        sidebar.CanvasSize=xy(0,57*index+24)
        txt(tab,name,62,0,115,54,19,white,true)
        local b=textButton(tab,name,xy(0,0),xy(177,54))
        b.TextTransparency=1
        b.ZIndex=4
        connect(b.Activated,function() selectTab(name) end)
        round(b,6)
        connect(b.MouseEnter,function() tween(b,{BackgroundTransparency=.96},.15) end)
        connect(b.MouseLeave,function() tween(b,{BackgroundTransparency=1},.15) end)
        tabs[name]=index
        local p=scroll(root,206,65,456,419)
        p.Name=name
        p.Visible=false
        pages[name]=p
        return p
    end
    local function action(p,name,x,y,w,fn,color)
        local b=textButton(p,name,xy(x,y),xy(w,42))
        b.BackgroundTransparency=.93
        round(b,9)
        if color then b.TextColor3=color end
        connect(b.MouseEnter,function() tween(b,{BackgroundTransparency=.87}) end)
        connect(b.MouseLeave,function() tween(b,{BackgroundTransparency=.93}) end)
        connect(b.Activated,function()
            b.BackgroundTransparency=.78
            tween(b,{BackgroundTransparency=.93},.3)
            fn()
        end)
        return b
    end
    local function toggle(p,y,name,initial,callback,small)
        local w,h=small and 46 or 54,small and 26 or 30
        local x=small and 48 or 0
        txt(p,name,x,y-22,344-x,44,small and 19 or 24,small and muted or white,true)
        local track=box(p,442-w,y-h/2,w,h,white,h/2)
        local knob=box(track,3,3,h-6,h-6,white,h/2)
        local value=initial
        local function redraw(t)
            tween(track,{BackgroundColor3=value and state.accent or rgb(81,88,98)},t)
            tween(knob,{Position=xy(value and w-h+3 or 3,3),BackgroundColor3=value and ink or white},t)
        end
        paint(redraw)
        local function set(v)
            value=v
            redraw(.23)
            callback(value)
        end
        local touch=hit(p,x,y-22,442-x,44,function() set(not value) end)
        touch.Name=name
        return set
    end
    local sliding={}
    connect(game:GetService("RunService").RenderStepped,function(dt)
        if not next(sliding) then return end
        local alpha=state.motion and 1-math.exp(-dt*30) or 1
        for step in pairs(sliding) do
            if step(alpha) then sliding[step]=nil end
        end
    end)
    local function slider(p,y,name,low,high,initial,fn,suffix,small,commit)
        local x=small and 48 or 0
        txt(p,name,x,y-20,170-x,40,small and 18 or 17,small and muted or white,true)
        local unit=suffix or "%"
        local value=make("TextBox",p,{
            Name=name.."Value",Position=xy(386,y-17),Size=xy(56,34),
            BackgroundColor3=white,BackgroundTransparency=1,BorderSizePixel=0,
            Text="",TextSize=17,TextColor3=white,Font=Enum.Font.GothamBold,
            TextXAlignment=Enum.TextXAlignment.Right,ClearTextOnFocus=false,MultiLine=false
        })
        round(value,8)
        local border=stroke(value,1)
        local track=box(p,171,y-5,204,10,rgb(70,78,88),5)
        local fill=box(track,0,0,1,10,white,5)
        tint(fill,"BackgroundColor3")
        local thumb=box(track,0,5,19,19,ink,10)
        thumb.AnchorPoint=Vector2.new(.5,.5)
        tint(stroke(thumb,0),"Color")
        local area=hit(p,161,y-20,224,40)
        local current=initial
        local shown,target=0,0
        local function step(alpha)
            shown=shown+(target-shown)*alpha
            if math.abs(target-shown)<.0005 then shown=target end
            fill.Size=uv(shown,1)
            thumb.Position=uv(shown,.5)
            return shown==target
        end
        local function aim(pos,instant)
            target=math.clamp(pos,0,1)
            if instant or not state.motion then
                sliding[step]=nil
                step(1)
            else
                sliding[step]=true
            end
        end
        local function set(v,silent)
            local nextValue=math.clamp(math.round(v),low,high)
            aim(((silent and nextValue or v)-low)/(high-low),silent)
            if nextValue==current and not silent then return end
            current=nextValue
            value.Text=tostring(current)..(suffix or "%")
            if not silent then fn(current) end
        end
        local cancelled=false
        connect(value.MouseEnter,function()
            if editing~=value then tween(value,{TextColor3=state.accent},.14) end
        end)
        connect(value.MouseLeave,function()
            if editing~=value then tween(value,{TextColor3=white},.14) end
        end)
        connect(value.Focused,function()
            endDrag()
            stopCapture()
            editing=value
            cancelled=false
            value.Text=tostring(current)
            value.TextXAlignment=Enum.TextXAlignment.Center
            border.Color=state.accent
            tween(border,{Transparency=.25},.14)
            tween(value,{BackgroundTransparency=.91,TextColor3=state.accent},.14)
            later(0,function()
                if editing==value and value:IsFocused() then
                    value.CursorPosition=#value.Text+1
                    value.SelectionStart=1
                end
            end)
        end)
        connect(value.InputBegan,function(i)
            if editing==value and i.KeyCode==Enum.KeyCode.Escape then
                cancelled=true
                value:ReleaseFocus(false)
            end
        end)
        connect(value.FocusLost,function(_,input)
            if editing==value then editing=nil end
            local raw=value.Text:match("^%s*(.-)%s*$")
            if unit~="" and raw:sub(-#unit)==unit then raw=raw:sub(1,-#unit-1) end
            raw=raw:gsub(",",".")
            local num=tonumber(raw:match("^%s*([+-]?%d+%.?%d*)%s*$") or "")
            if num and not cancelled and not (input and input.KeyCode==Enum.KeyCode.Escape) then
                set(math.round(math.clamp(num,low,high)))
                if commit then commit(current) end
            end
            value.Text=tostring(current)..unit
            value.TextXAlignment=Enum.TextXAlignment.Right
            tween(border,{Transparency=1},.14)
            tween(value,{BackgroundTransparency=1,TextColor3=white},.14)
        end)
        local function move(pos)
            set(low+(high-low)*(pos.X-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X))
        end
        connect(area.InputBegan,function(i)
            if i.UserInputType~=Enum.UserInputType.MouseButton1 and i.UserInputType~=Enum.UserInputType.Touch then return end
            if editing then editing:ReleaseFocus(false) end
            endDrag()
            tween(thumb,{Size=xy(23,23)},.13)
            activeDrag={input=i,move=move,finish=function()
                tween(thumb,{Size=xy(19,19)},.15)
                aim((current-low)/(high-low))
                if commit then commit(current) end
            end}
            move(i.Position)
        end)
        set(initial,true)
        return set
    end
    local function segments(p,y,options,initial,fn,height)
        local h=height or 48
        local track=box(p,0,y,442,h,nil,10)
        tint(stroke(track,0),"Color",3)
        local slot=box(track,2,2,438,h-4)
        local pill=box(slot,0,0,1,h-4,white,8)
        local width=1/#options
        pill.Size=uv(width,1)
        tint(pill,"BackgroundColor3",2)
        local buttons={}
        local selectedValue=initial
        local function update(t)
            tween(pill,{Position=buttons[selectedValue].Position},t)
            for key,b in pairs(buttons) do
                tween(b,{TextColor3=key==selectedValue and state.accent or white},t)
            end
        end
        for i,name in ipairs(options) do
            local b=textButton(slot,name,uv((i-1)*width,0),uv(width,1))
            b.TextSize=#options==4 and 15 or 18
            b.Font=Enum.Font.GothamBold
            b.ZIndex=2
            buttons[name]=b
            connect(b.Activated,function()
                if selectedValue==name then return end
                endDrag()
                stopCapture()
                selectedValue=name
                update(.28)
                fn(name)
            end)
        end
        paint(update)
        return function(name)
            assert(buttons[name],"Unknown choice")
            if selectedValue~=name then
                selectedValue=name
                update(.25)
                fn(name)
            end
        end
    end
    local textService=game:GetService("TextService")
    local banner=make("CanvasGroup",gui,{
        Name="Notification",ZIndex=10,AnchorPoint=Vector2.new(.5,0),
        Position=uv(.5,0),Size=xy(180,36),BackgroundTransparency=.025,
        GroupTransparency=1,Visible=false,Active=false
    })
    round(banner,13)
    stroke(banner,.82)
    tint(banner,"BackgroundColor3",1)
    local titleText=txt(banner,"",0,0,1,1,13,white,true)
    local body=txt(banner,"",0,0,1,1,13,white)
    titleText.TextXAlignment=Enum.TextXAlignment.Center
    body.TextXAlignment=Enum.TextXAlignment.Center
    local queue={}
    local phase="idle"
    local revision=0
    local nextBanner
    local function measure()
        if phase~="shown" then return end
        local maxWidth=math.max(1,math.min(296,gui.AbsoluteSize.X-24))
        local pad=math.min(14,math.floor(maxWidth*.1))
        local room=math.max(1,maxWidth-pad*2)
        local function bounds(lbl,width)
            return textService:GetTextSize(lbl.Text,lbl.TextSize,lbl.Font,Vector2.new(width,10000))
        end
        local titleSize=bounds(titleText,10000)
        local bodySize=bounds(body,10000)
        local titleWidth=math.ceil(titleSize.X)+3
        local bodyWidth=math.ceil(bodySize.X)+3
        local gap=8
        if titleWidth+bodyWidth+gap<=room then
            local height=math.max(36,math.ceil(math.max(titleSize.Y,bodySize.Y))+16)
            banner.Size=xy(2*pad+titleWidth+gap+bodyWidth,height)
            titleText.Position=xy(pad,0)
            titleText.Size=xy(titleWidth,height)
            body.Position=xy(pad+titleWidth+gap,0)
            body.Size=xy(bodyWidth,height)
            body.TextWrapped=false
        else
            local width=math.min(room,math.max(titleWidth,bodyWidth))
            local line=math.max(16,math.ceil(bodySize.Y))
            local wrapped=bounds(body,math.max(1,width-2))
            local h=math.min(3*line,math.max(line,math.ceil(wrapped.Y)))+2
            local heading=math.max(16,math.ceil(titleSize.Y))
            banner.Size=xy(width+pad*2,heading+h+18)
            titleText.Position=xy(pad,8)
            titleText.Size=xy(width,heading)
            body.Position=xy(pad,heading+10)
            body.Size=xy(width,h)
            body.TextWrapped=true
        end
    end
    connect(gui:GetPropertyChangedSignal("AbsoluteSize"),measure)
    local function dismiss()
        if phase~="shown" then return end
        phase="leaving"
        revision=revision+1
        tween(banner,{Position=uv(.5,0),GroupTransparency=1},.17)
        later(state.motion and .18 or 0,function()
            banner.Visible=false
            phase="idle"
            nextBanner()
        end)
    end
    local function clearBanners()
        table.clear(queue)
        dismiss()
    end
    nextBanner=function()
        if phase~="idle" or #queue==0 then return end
        local entry=table.remove(queue,1)
        phase="shown"
        revision=revision+1
        local ticket=revision
        titleText.Text=entry[1]
        titleText.TextColor3=entry[3]=="Error" and rgb(255,144,153) or entry[3]=="Success" and colors[1] or state.accent
        body.Text=entry[2]
        measure()
        banner.Visible=true
        tween(banner,{Position=UDim2.new(.5,0,0,10),GroupTransparency=0},.23)
        later(state.duration,function() if ticket==revision then dismiss() end end)
    end
    local function notify(title,message,kind)
        if not alive or not state.notifications then return end
        if #queue>=5 then table.remove(queue,1) end
        table.insert(queue,{title,message,kind})
        nextBanner()
    end
    local opened=true
    local reopen=textButton(gui,title,UDim2.fromOffset(12,12),UDim2.fromOffset(84,38))
    reopen.BackgroundColor3=Color3.fromRGB(28,36,51)
    reopen.BackgroundTransparency=.1
    reopen.Visible=false
    local openRevision=0
    local function setOpen(v)
        stopCapture()
        endDrag()
        if confirm then confirm.Visible=false end
        activeDrag=nil
        opened=v
        reopen.Visible=not v
        openRevision=openRevision+1
        local revision=openRevision
        if v then root.Visible=true end
        tween(root,{GroupTransparency=v and 0 or 1},.22)
        if not v then later(state.motion and .24 or 0,function() if openRevision==revision then root.Visible=false end end) end
    end
    connect(reopen.Activated,function() setOpen(true) end)
    connect(close.Activated,function() setOpen(false) end)
    local function center() root.Position=UDim2.fromScale(.5,.5) end
    connect(gui:GetPropertyChangedSignal("AbsoluteSize"),center)
    connect(header.InputBegan,function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            endDrag()
            local start,origin=i.Position,root.AbsolutePosition-gui.AbsolutePosition+root.AbsoluteSize/2
            activeDrag={input=i,move=function(pos)
                local d=pos-start
                local screen=gui.AbsoluteSize
                local half=root.AbsoluteSize/2
                root.Position=UDim2.fromOffset(math.clamp(origin.X+d.X,half.X,math.max(half.X,screen.X-half.X)),math.clamp(origin.Y+d.Y,half.Y,math.max(half.Y,screen.Y-half.Y)))
            end}
        end
    end)
    connect(UIS.InputChanged,function(i)
        local d=activeDrag
        if d and (i==d.input or (d.input.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then d.move(i.Position) end
    end)
    connect(UIS.InputEnded,function(i)
        if activeDrag and i==activeDrag.input then
            if activeDrag.finish then activeDrag.finish() end
            activeDrag=nil
        end
    end)
    local bindings={}
    local function call(fn,...)
        if not fn or not alive then return end
        local ok,err=pcall(fn,...)
        if not ok then warn("Liquid: "..tostring(err)) end
    end
    local function release(binding)
        if binding.mode=="Hold" and binding.active then
            binding.active=false
            call(binding.fn,false)
        end
    end
    connect(UIS.InputBegan,function(i,processed)
        if i.UserInputType~=Enum.UserInputType.Keyboard then return end
        local key=i.KeyCode
        if editing or UIS:GetFocusedTextBox() then
            if key==Enum.KeyCode.Escape and editing then editing.Text="";editing:ReleaseFocus(false) end
            return
        end
        if capturing then
            local b=capturing
            if key==Enum.KeyCode.Escape then stopCapture();return end
            if key==Enum.KeyCode.Unknown then return end
            if key==b.key then stopCapture();return end
            if key==state.menuKey or (bindings[key] and bindings[key]~=b) then
                notify("Keybind","Key already in use","Error")
                return
            end
            if b.menu then
                state.menuKey=key
            else
                bindings[b.key]=nil
                bindings[key]=b
            end
            b.key=key
            stopCapture()
            return
        end
        if processed then return end
        if key==state.menuKey then setOpen(not opened);return end
        local b=bindings[key]
        if b then
            b.active=b.mode=="Hold" or not b.active
            call(b.fn,b.active)
        end
    end)
    connect(UIS.InputEnded,function(i)
        local b=bindings[i.KeyCode]
        if b then release(b) end
    end)
    connect(UIS.WindowFocusReleased,function()
        endDrag()
        stopCapture()
        for _,b in pairs(bindings) do release(b) end
    end)
    function window:Notify(t,msg,kind) notify(t,msg,kind or "Info") end
    function window:ClearNotifications() clearBanners() end
    function window:SetNotifications(v) state.notifications=v;if not v then clearBanners() end end
    function window:SetDuration(v) state.duration=math.clamp(v,1,30) end
    function window:SetTheme(v) assert(themes[v],"Unknown theme");state.theme=v;refresh() end
    function window:SetAccent(c) state.accent=c;refresh() end
    function window:SetScale(v) state.scale=math.clamp(v,65,125);fit();center() end
    function window:SetOpacity(v) backdrop.BackgroundTransparency=1-math.clamp(v,35,100)/100 end
    function window:SetAnimations(v) state.motion=v end
    function window:Show() setOpen(true) end
    function window:Hide() setOpen(false) end
    function window:Center() center() end
    function window:SelectPage(name) assert(pages[name],"Unknown page");selectTab(name) end
    local Page={}
    Page.__index=Page
    local function container(frame,onResize,small)
        return setmetatable({frame=frame,height=0,resize=onResize,small=small},Page)
    end
    function Page:_row(h)
        assert(alive,"Window closed")
        local y=self.height
        local row=box(self.frame,0,y,442,h)
        self.count=(self.count or 0)+1
        row.LayoutOrder=self.count
        if self.small then box(row,14,math.floor(h/2),17,2,rgb(115,124,138)) end
        self.height=y+h
        self.resize(self.height)
        return row
    end
    function window:AddPage(name,glyph)
        assert(alive and type(name)=="string" and name~="" and not pages[name],"Invalid or duplicate page")
        local n=#tabIcons+1
        local p=page(name,n,({Visuals=1,Controls=2,Alerts=3,Settings=4})[glyph or name] or 1)
        local content=box(p,0,10,442,1)
        make("UIListLayout",content,{SortOrder=Enum.SortOrder.LayoutOrder})
        local result=container(content,function(h)
            content.Size=xy(442,h)
            p.CanvasSize=xy(0,h+24)
        end)
        if n==1 then selectTab(name) end
        return result
    end
    function Page:Section(name)
        txt(self:_row(48),name,0,0,442,48,21,white,true)
        return self
    end
    function Page:Divider()
        divider(self:_row(24),0,12,442)
        return self
    end
    function Page:Label(text)
        local label=txt(self:_row(34),text,0,0,442,34,15,muted)
        return {Set=function(_,v) label.Text=tostring(v) end,Get=function() return label.Text end}
    end
    function Page:Custom(height)
        return self:_row(height)
    end
    function Page:Button(name,fn,color)
        return action(self:_row(52),name,0,5,442,function() call(fn) end,color)
    end
    function Page:Buttons(items)
        assert(#items>=1 and #items<=4,"Use 1-4 buttons")
        local row=self:_row(52)
        local width=(442-12*(#items-1))/#items
        for i,item in ipairs(items) do
            action(row,item[1],(i-1)*(width+12),5,width,function() call(item[2]) end,item[3])
        end
    end
    local function control(initial,fn,build)
        local current=initial
        local setter=build(function(v)
            if current==v then return end
            current=v
            call(fn,v)
        end)
        return {Get=function() return current end,Set=function(_,v) if alive then setter(v) end end}
    end
    function Page:Toggle(name,initial,fn)
        local row=self:_row(self.small and 50 or 60)
        return control(initial==true,fn,function(changed)
            local set=toggle(row,self.small and 25 or 30,name,initial==true,changed,self.small)
            return function(v) set(v==true) end
        end)
    end
    function Page:Slider(name,low,high,initial,fn,suffix,commit)
        assert(high>low and high%1==0 and low%1==0,"Invalid integer range")
        initial=math.clamp(math.round(initial),low,high)
        local row=self:_row(54)
        return control(initial,fn,function(changed)
            local set=slider(row,27,name,low,high,initial,changed,suffix,self.small,function(v) call(commit,v) end)
            return function(v)
                v=math.clamp(math.round(v),low,high)
                set(v)
                call(commit,v)
            end
        end)
    end
    function Page:Choice(name,items,initial,fn)
        assert(#items>=2 and #items<=5 and table.find(items,initial),"Choose 2-5 options and a valid default")
        local row=self:_row(94)
        txt(row,name,0,0,442,36,18,white,true)
        return control(initial,fn,function(changed) return segments(row,40,items,initial,changed,44) end)
    end
    function Page:Group(name,initial,fn)
        assert(not self.small,"Place groups directly on a page")
        local host=self:_row(60)
        local clip=box(host,0,60,442,0)
        clip.ClipsDescendants=true
        local branch=box(clip,14,0,2,0,rgb(115,124,138))
        local expanded=initial==true
        local previous=60
        local function layout(h)
            local children=expanded and h or 0
            local target=60+children
            local delta=target-previous
            previous=target
            self.height=self.height+delta
            self.resize(self.height)
            tween(host,{Size=xy(442,target)},.28)
            tween(clip,{Size=xy(442,children)},.28)
            branch.Size=xy(2,math.max(0,h-26))
        end
        local group=container(clip,layout,true)
        local set=toggle(host,30,name,expanded,function(v)
            expanded=v
            layout(group.height)
            call(fn,v)
        end)
        function group:Get() return expanded end
        function group:Set(v) set(v==true) end
        return group
    end
    function Page:Input(name,initial,fn)
        local row=self:_row(58)
        txt(row,name,0,0,174,58,16,white,true)
        local input=make("TextBox",row,{Position=xy(178,8),Size=xy(264,42),BackgroundColor3=white,BackgroundTransparency=.93,Text=initial or "",TextColor3=white,TextSize=15,Font=Enum.Font.GothamMedium,ClearTextOnFocus=false})
        round(input,9)
        local border=stroke(input,.87)
        connect(input.Focused,function() stopCapture();tween(border,{Color=state.accent,Transparency=.2}) end)
        connect(input.FocusLost,function() tween(border,{Transparency=.87});call(fn,input.Text) end)
        return {Get=function() return input.Text end,Set=function(_,v) input.Text=tostring(v);call(fn,input.Text) end}
    end
    local menuBinding
    function Page:MenuKey(name)
        assert(not menuBinding,"Menu key already displayed")
        local row=self:_row(56)
        txt(row,name or "Menu key",0,0,290,56,17,white,true)
        local b={menu=true,key=state.menuKey}
        menuBinding=b
        bindLabels[b]=action(row,b.key.Name,300,7,142,function()
            local cancel=capturing==b
            stopCapture()
            if not cancel then capturing=b;bindLabels[b].Text="Press a key" end
        end)
        function b:Get() return self.key end
        function b:Set(key)
            assert(not bindings[key],"Key already bound")
            stopCapture()
            state.menuKey=key
            self.key=key
            bindLabels[self].Text=key.Name
        end
        return b
    end
    function Page:Keybind(name,key,mode,fn)
        assert(mode=="Hold" or mode=="Toggle","Expected Hold or Toggle")
        assert(key~=state.menuKey and not bindings[key],"Key already bound")
        local row=self:_row(56)
        txt(row,name,0,0,290,56,17,white,true)
        local b={key=key,mode=mode,fn=fn,active=false}
        bindings[key]=b
        bindLabels[b]=action(row,key.Name,300,7,142,function()
            local cancel=capturing==b
            stopCapture()
            if not cancel then capturing=b;bindLabels[b].Text="Press a key" end
        end)
        function b:Get() return self.key end
        function b:Set(newKey)
            assert(newKey~=state.menuKey and (not bindings[newKey] or bindings[newKey]==self),"Key already bound")
            stopCapture()
            release(self)
            bindings[self.key]=nil
            self.key=newKey
            bindings[newKey]=self
            bindLabels[self].Text=newKey.Name
        end
        return b
    end
    function Page:Palette()
        local row=self:_row(58)
        txt(row,"Accent",0,0,120,58,17,white,true)
        for i,c in ipairs(colors) do
            local swatch=box(row,173+(i-1)*47,14,30,30,c,15)
            local ring=stroke(box(swatch,-4,-4,38,38,nil,19),1)
            paint(function(t) tween(ring,{Transparency=state.accent==c and 0 or 1},t) end)
            hit(swatch,-5,-5,40,40,function() window:SetAccent(c) end)
        end
    end
    local function unload()
        if not alive then return end
        alive=false
        activeDrag=nil
        capturing=nil
        for _,c in ipairs(connections) do c:Disconnect() end
        table.clear(connections)
        for _,bucket in pairs(animations) do for _,t in pairs(bucket) do t:Cancel();t:Destroy() end end
        table.clear(animations)
        for thread in pairs(timers) do task.cancel(thread) end
        table.clear(timers)
        gui:Destroy()
        table.clear(sliding)
        table.clear(painters)
        table.clear(bindings)
        if config.OnUnload then config.OnUnload() end
    end
    function window:Destroy() unload() end
    window.Unload=window.Destroy
    function window:AddSessionPage(name)
        local session=self:AddPage(name or "Session","Settings")
        session:Buttons({{"Center window",center},{"Hide menu",function() setOpen(false) end}})
        session:Divider()
        local holder=session:_row(168)
        local danger=rgb(255,129,140)
        action(holder,"Unload interface",0,0,442,function() confirm.Visible=true end,danger)
        confirm=box(holder,0,50,442,116)
        confirm.Visible=false
        txt(confirm,"Remove the menu for this session?",0,0,442,37,16,muted)
        action(confirm,"Cancel",0,46,215,function() confirm.Visible=false end)
        action(confirm,"Unload",227,46,215,unload,danger)
        return session
    end
    return window
end
return Liquid
