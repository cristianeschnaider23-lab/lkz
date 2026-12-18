-- LKZ Painel PC V3.7 - identificacao de equipes e opacidade geral do ESP.
-- Use somente em experiencias em que esses recursos sao autorizados.
-- Opcional para pastas isoladas: cole o JSON de Aparencia > Exportar perfil
-- entre os delimitadores abaixo. Usado somente onde ainda nao existe um perfil global.
local portableProfile = [====[

]====]
-- Orcamento de tempo reservado a decoracao. Nao limita a camera nem a posicao dos elementos.
local perf = {menu=1/30, rgb=1/30, seconds=0, frames=0, streak=0, level=0}
local function sampleFrame(dt)
    if dt <= 0 or dt > 0.5 then return end
    perf.seconds, perf.frames = perf.seconds + dt, perf.frames + 1
    if perf.seconds < 0.75 then return end
    local fps = perf.frames / perf.seconds
    perf.seconds, perf.frames = 0, 0
    local level = fps < 32 and 2 or (fps < 49 and 1 or 0)
    if level > perf.level then
        perf.level, perf.streak = level, 0
    elseif level < perf.level and fps >= (perf.level == 2 and 38 or 55) then
        perf.streak = perf.streak + 1
        if perf.streak >= 4 then perf.level, perf.streak = level, 0 end
    else
        perf.streak = 0
    end
    perf.menu = 1/(perf.level == 2 and 8 or (perf.level == 1 and 15 or 30))
    perf.rgb = 1/(perf.level == 2 and 10 or (perf.level == 1 and 18 or 30))
end
local OrionLib = {}
local controlDescriptions = {
    ["Team check"] = "Universal: exclui aliados da selecao de mira quando o jogo usa Teams do Roblox. Jogadores neutros continuam elegiveis. Nao reconhece times personalizados.",
    ["Distancia maxima"] = "Universal: limita a distancia fisica dos alvos em studs. Zero desativa o limite.",
    ["Poeira no fundo"] = "Painel: mostra pequenas particulas pretas flutuando atras dos controles.",
    ["Quantidade de particulas"] = "Painel: controla a quantidade de pontos de poeira. Menos pontos reduzem o custo visual.",
    ["Ativar ataque TP"] = "Especifico/experimental: tenta lancar faca usando clique direito, apontando para a cabeca. Retorna a posicao guardada. Sem garantia de dano ou vitoria.",
    ["Ignorar aliados no TP"] = "Ataque TP: exclui jogadores no mesmo Team do Roblox. Nao reconhece sistemas de time personalizados.",
    ["Distancia do alvo"] = "Ataque TP: distancia atras do inimigo onde a tentativa acontece. Nao usa noclip.",
    ["Duracao do clique direito"] = "Ataque TP: tempo entre pressionar e soltar. Retorna imediatamente apos soltar. 0 ms envia ambos na mesma atualizacao; valores positivos dependem da taxa de quadros.",
    ["Intervalo entre tentativas"] = "Ataque TP: pausa minima entre ciclos. A duracao do clique tambem limita a frequencia.",
    ["Ativar ESP RGB"] = "Universal: destaca outros personagens com cores RGB, inclusive atraves de paredes. Depende de personagens compativeis com Highlight.",
    ["ESP Skeleton"] = "Mostra as articulacoes e membros de rigs R6/R15.",
    ["ESP Line"] = "Linha da base da tela ate o personagem visivel na tela.",
    ["Identificar aliado e inimigo"] = "Com um visual do ESP ligado, exibe ALIADO na mesma equipe, INIMIGO em outra e INDEFINIDO se faltar uma equipe do Roblox.",
    ["Opacidade geral do ESP"] = "0% oculta todo o ESP. 100% preserva o visual original, incluindo a transparencia do preenchimento. O painel e o FOV nao mudam.",
    ["ESP Name"] = "Mostra o nome acima do personagem.",
    ["ESP Vida"] = "Barra de vida e valor atual/maximo.",
    ["ESP Distancia"] = "Mostra a distancia em studs sem impor limite.",
    ["Ignorar aliados no ESP"] = "Oculta aliados quando a experiencia usa Teams do Roblox.",
    ["RGB nos elementos ESP"] = "Aplica a animacao RGB ao esqueleto, linhas e texto.",
    ["Espessura das linhas ESP"] = "Ajusta a espessura do esqueleto e do tracer.",
    ["Velocidade RGB"] = "Universal: controla a velocidade da troca de cores do ESP.",
    ["Transparencia do preenchimento"] = "Universal: 0% deixa o preenchimento solido; 100% deixa apenas o contorno.",
    ["Ativar Aimbot"] = "Ao segurar, a mira acompanha a cabeca visivel mais perto do cursor no FOV. Mantem o alvo ate perder a visao ou sair da area. Nao altera projeteis ou dano.",
    ["Mostrar circulo FOV"] = "Universal: mostra a area de selecao da mira. Desenhado na interface do jogo.",
    ["Raio do FOV"] = "Universal: tamanho em pixels da area ao redor do mouse usada para selecionar alvos.",
    ["Forca da mira"] = "Universal: valores maiores orientam a camera mais rapidamente para o alvo.",
    ["Animacao do fundo"] = "Painel: liga ou pausa o movimento do gradiente vermelho e preto.",
    ["Velocidade da animacao"] = "Painel: ajusta o ritmo de movimento do fundo.",
    ["Escala do painel"] = "Painel: aumenta ou reduz o tamanho da interface.",
    ["Centralizar janela"] = "Painel: reposiciona a janela no centro da tela.",
    ["Salvar configuracoes agora"] = "Painel: grava as opcoes atuais no arquivo local do executor.",
    ["Encerrar painel"] = "Painel: remove a interface, os destaques e as conexoes ativas."
}
local HttpService = game:GetService("HttpService")
local env = _G
if type(getgenv) == "function" then
    local ok, result = pcall(getgenv)
    if ok and type(result) == "table" then env = result end
end
local function writeShared(key, value)
    return pcall(function() env[key] = value end)
end
local servicePlayers = game:GetService("Players")
while not servicePlayers.LocalPlayer do
    servicePlayers:GetPropertyChangedSignal("LocalPlayer"):Wait()
end
local localGui = servicePlayers.LocalPlayer:WaitForChild("PlayerGui")
local reported = {}
local function issue(area, message)
    local now = os.clock()
    if reported[area] and now - reported[area] < 10 then return end
    reported[area] = now
    warn("[LKZ 3.7][" .. area .. "] " .. tostring(message))
end

-- Encerra a instancia anterior antes de carregar os dados.
local previous = env.OrionPCController
if type(previous) == "table" and type(previous.Destroy) == "function" then
    local ok, err = pcall(previous.Destroy)
    if not ok then warn("[LKZ Config] Instancia anterior: " .. tostring(err)) end
end

-- Um unico perfil local por pasta compartilhada. Nao usa IDs de jogo.
local paths = {"LKZ_Global_v3.json", "LKZ_Global_v3.backup.json"}
local oldPaths = {"LKZ_PC_Config_v2.json", "LKZ_PC_Config_v2.backup.json",
    "LKZ/LKZ_PC_Config_v2.json", "LKZ/LKZ_PC_Config_v2.backup.json"}
local cacheKey = "LKZ_Global_Preferences_v3"
local preferences, revision, edits = {}, 0, {}
local ready, dirty, closed, scheduled = false, false, false, false
local saving, importing = false, false
local configSetters = {}
local status = "Verificando perfil global..."
local statusChanged = function() end
local function setStatus(message)
    status = message
    pcall(statusChanged, message)
end
local function validValues(values)
    if type(values) ~= "table" then return false end
    local count = 0
    for key, value in pairs(values) do
        count = count + 1
        if count > 1000 or type(key) ~= "string" or #key > 250 then return false end
        local kind = type(value)
        if kind ~= "boolean" and kind ~= "string" and kind ~= "number" then return false end
        if kind == "number" and (value ~= value or math.abs(value) == math.huge) then return false end
        if kind == "string" and #value > 500 then return false end
    end
    return true
end
local function validRecord(record)
    return type(record) == "table" and record.schema == 2
        and type(record.revision) == "number" and record.revision >= 0
        and record.revision < 1e12 and record.revision % 1 == 0
        and validValues(record.values)
end
local function decode(raw)
    if type(raw) ~= "string" or #raw > 200000 then return nil end
    local ok, result = pcall(function() return HttpService:JSONDecode(raw) end)
    if ok then return result end
end
local function readJSON(path)
    if type(readfile) ~= "function" then return nil, "unavailable" end
    local ok, raw = pcall(readfile, path)
    if ok and type(raw) == "string" and raw ~= "" then
        local record = decode(raw)
        if record then return record, "read" end
        return nil, "broken"
    end
    if type(isfile) == "function" then
        local checked, exists = pcall(isfile, path)
        if not checked or exists then return nil, "blocked" end
    end
    if ok and raw == "" and type(isfile) ~= "function" then return nil, "broken" end
    return nil, "missing"
end
local function newest(files)
    local best, source, uncertain
    for _, path in ipairs(files) do
        local record, result = readJSON(path)
        if validRecord(record) then
            if not best or record.revision > best.revision then
                best, source = record, path
            end
        elseif result ~= "missing" and result ~= "unavailable" then
            uncertain = true
        end
    end
    return best, source, uncertain
end
local function localProfile()
    local best, source, uncertain = newest(paths)
    if best or uncertain then return best, source, uncertain end
    local seed = decode((portableProfile:match("^%s*(.-)%s*$")))
    if validRecord(seed) then return seed, "perfil incorporado" end
    best, source, uncertain = newest(oldPaths)
    local oldCache = env.LKZ_PC_Preferences_v2
    if validRecord(oldCache) and (not best or oldCache.revision > best.revision
        or (oldCache.dirty and oldCache.revision == best.revision)) then
        best, source = oldCache, "memoria V2"
    end
    if best then return best, source end
    local legacy = readJSON("LKZ_PC_Config_v1.json")
    if validValues(legacy) then
        return {schema = 2, revision = 0, values = legacy}, "V1"
    end
    return nil, nil, uncertain
end
local selected, origin, uncertain = localProfile()
local cached = env[cacheKey]
if validRecord(cached) and (not selected or cached.revision > selected.revision
    or (cached.dirty and cached.revision == selected.revision)) then
    selected, origin = cached, "memoria"
    dirty = cached.dirty == true
    if validValues(cached.edits) then edits = table.clone(cached.edits) end
end
if selected then
    preferences, revision = table.clone(selected.values), selected.revision
    dirty = dirty or (origin ~= paths[1] and origin ~= "memoria")
end
local function report()
    if type(readfile) ~= "function" or type(writefile) ~= "function" then
        setStatus("SOMENTE RAM | Sem leitura ou gravacao local. Use Exportar perfil.")
    elseif selected then
        setStatus("GLOBAL | Carregado de " .. origin .. " | Revisao " .. tostring(revision))
    elseif uncertain then
        setStatus("LEITURA PENDENTE | Arquivo inacessivel. Os padroes nao foram gravados.")
    else
        setStatus("GLOBAL | Nenhum perfil encontrado nesta pasta. Altere uma opcao ou salve.")
    end
end
report()
local function updateCache()
    writeShared(cacheKey,{schema = 2, revision = revision, values = table.clone(preferences),
        dirty = dirty, edits = table.clone(edits)})
end
local function exportConfig()
    return HttpService:JSONEncode({schema = 2, revision = revision, values = table.clone(preferences)})
end
local function applyValues(values, preserveEdits)
    importing = true
    local applied = 0
    for key, value in pairs(values) do
        local setter = configSetters[key]
        if setter and type(value) == type(preferences[key]) and (not preserveEdits or edits[key] == nil) then
            local ok, accepted = pcall(setter, value)
            if ok and accepted ~= false then applied = applied + 1 end
        end
    end
    importing = false
    return applied
end
-- Recupera uma leitura tardia sem perder as mudancas feitas enquanto a API iniciava.
local function recover(record, source)
    if not record then return end
    if selected and record.revision <= selected.revision then return end
    local pending = next(edits) ~= nil
    applyValues(record.values, true)
    selected, origin = record, source
    revision = math.max(revision, record.revision + (pending and 1 or 0))
    dirty = pending or source ~= paths[1]
    updateCache()
    report()
end
local function writeVerified(path, payload)
    local ok, verified = pcall(function()
        writefile(path, payload)
        return readfile(path) == payload
    end)
    return ok and verified == true
end
local function saveNow(force)
    if closed or saving or importing or not ready then return false end
    if not dirty and not force then return true end
    if type(readfile) ~= "function" or type(writefile) ~= "function" then
        updateCache()
        report()
        return false
    end
    saving = true
    local ok, success = pcall(function()
        local disk, source, blocked = newest(paths)
        if not disk and not selected and not blocked then
            disk, source, blocked = localProfile()
        end
        if blocked and not disk then
            setStatus("LEITURA FALHOU | Perfil protegido. Exporte os ajustes antes de sair.")
            return false
        end
        recover(disk, source)
        local version = revision
        local payload = exportConfig()
        assert(#payload <= 200000 and validRecord(decode(payload)), "Perfil invalido")
        -- Mantem a melhor copia intacta ate verificar a outra.
        local first = source == paths[2] and paths[1] or paths[2]
        local second = first == paths[1] and paths[2] or paths[1]
        local a = writeVerified(first, payload)
        local b = false
        if a or not disk or (source ~= paths[1] and source ~= paths[2]) then
            b = writeVerified(second, payload)
        end
        if not a and not b then
            setStatus("FALHA LOCAL | Nao foi possivel verificar a gravacao. Exporte o perfil.")
            return false
        end
        selected = decode(payload)
        origin = b and second or first
        dirty = version ~= revision
        if not dirty then edits = {} end
        setStatus(dirty and "PENDENTE | Novas alteracoes aguardam gravacao." or
            ("GLOBAL SALVO E VERIFICADO | Rev. " .. version .. " | " .. origin))
        return not dirty
    end)
    saving = false
    if not ok then
        setStatus("ERRO LOCAL | Exporte seu perfil. Nova tentativa em breve.")
        warn("[LKZ Config] " .. tostring(success))
    end
    if not ok or not success then dirty = true end
    updateCache()
    return ok and success == true
end
local function remember(key, value, deferWrite)
    if closed or preferences[key] == value then return end
    preferences[key] = value
    if not ready or importing then return end
    edits[key] = value
    revision = revision + 1
    dirty = true
    updateCache()
    if not deferWrite then
        if type(task.defer) == "function" then
            if not scheduled then
                scheduled = true
                task.defer(function()
                    scheduled = false
                    if not closed and dirty then saveNow() end
                end)
            end
        else
            saveNow()
        end
    elseif not scheduled then
        scheduled = true
        task.delay(0.25, function()
            scheduled = false
            if not closed then saveNow() end
        end)
    end
end
local function finishConfig()
    if closed then return end
    if ready and dirty then saveNow() end
    closed = true
end
local function importConfig(raw)
    local record = decode(raw)
    if not validRecord(record) then return false, "Perfil LKZ invalido." end
    local applied = applyValues(record.values, false)
    if applied == 0 then return false, "Nenhum ajuste reconhecido." end
    for key in pairs(record.values) do
        if configSetters[key] then edits[key] = preferences[key] end
    end
    revision = revision + 1
    dirty = true
    updateCache()
    local persisted = saveNow(true)
    return true, tostring(applied) .. " ajuste(s) aplicados. " .. (persisted and "Perfil salvo." or "Gravacao pendente.")
end
local function retryProfile()
    if closed or not ready or saving or importing then return end
    if dirty then saveNow() return end
    if not selected then
        local record, source, blocked = localProfile()
        uncertain = blocked
        if record then recover(record, source) else report() end
    end
end

do
    local Players = game:GetService("Players")
    local UIS = game:GetService("UserInputService")
    local player = Players.LocalPlayer
    local root, window, content, navigation
    local listeners, tabs = {}, {}
    local animationEnabled, animationSpeed = true, 1
    local dustEnabled, dustAmount = true, 24
    local bindingCapture = nil
    local function on(signal, fn)
        local c = signal:Connect(fn)
        table.insert(listeners, c)
        return c
    end
    local function make(class, properties, parent)
        local instance = Instance.new(class)
        for k, v in pairs(properties) do instance[k] = v end
        instance.Parent = parent
        return instance
    end
    local function round(object, radius)
        make("UICorner", {CornerRadius = UDim.new(0, radius or 6)}, object)
    end
    local function text(parent, value, size)
        return make("TextLabel", {BackgroundTransparency = 1, Text = value,
            TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamMedium,
            TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
            Size = size or UDim2.new(1,-16,1,0), Position = UDim2.fromOffset(8,0)}, parent)
    end
    local function button(parent, value, size, position)
        local b = make("TextButton", {Text = value, Size = size, Position = position or UDim2.new(),
            BackgroundColor3 = Color3.new(1,1,1), BorderSizePixel = 0,
            TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamMedium,
            TextSize = 14, AutoButtonColor = true}, parent)
        round(b)
        make("UIGradient", {Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0,Color3.fromRGB(4,4,6)),
            ColorSequenceKeypoint.new(0.7,Color3.fromRGB(12,7,10)),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(62,7,17))
        }), Rotation = 15}, b)
        -- O gradiente afeta o desenho do TextButton, mas nao o texto deste filho.
        b.TextTransparency = 1
        local caption = make("TextLabel", {Name = "ReadableCaption", BackgroundTransparency = 1,
            Size = UDim2.new(1,-12,1,0), Position = UDim2.fromOffset(6,0),
            Text = b.Text, TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamMedium,
            TextSize = 14, TextWrapped = true, TextStrokeColor3 = Color3.new(0,0,0),
            TextStrokeTransparency = 0.65, Active = false, ZIndex = b.ZIndex + 1}, b)
        on(b:GetPropertyChangedSignal("Text"), function() caption.Text = b.Text end)
        on(b:GetPropertyChangedSignal("Font"), function()
            caption.Font = b.Font == Enum.Font.Gotham and Enum.Font.GothamMedium or b.Font
        end)
        on(b:GetPropertyChangedSignal("ZIndex"), function() caption.ZIndex = b.ZIndex + 1 end)
        make("UIStroke", {Color = Color3.new(0,0,0), Thickness = 1, Transparency = 0.05, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
        return b
    end
    local function invoke(fn, value)
        if not fn then return true end
        local ok, err = pcall(fn, value)
        if not ok then issue("acao", err) end
        return ok
    end
    -- Uma entrada e tratada uma unica vez, mesmo quando varios controles usam a mesma tecla.
    local binds, blocked = {}, {}
    local mouseButtons = {MouseButton1 = true, MouseButton2 = true, MouseButton3 = true}
    local keyCodes = {}
    for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do
        if item.Name ~= "Unknown" and item.Name ~= "Escape" then keyCodes[item.Name] = item end
    end
    local function validBind(name)
        return type(name) == "string" and (name == "None" or mouseButtons[name] or keyCodes[name] ~= nil)
    end
    local function inputName(input)
        local kind = input.UserInputType.Name
        if mouseButtons[kind] then return kind end
        if kind == "Keyboard" or string.sub(kind,1,7) == "Gamepad" then
            local name = input.KeyCode.Name
            if name == "Escape" or keyCodes[name] then return name end
        end
    end
    local function cancelBind()
        local capture = bindingCapture
        bindingCapture = nil
        if capture then capture.display() end
    end
    local function insideWindow()
        if not window or not window.Visible or not root or not root.Enabled then return false end
        local inset = game:GetService("GuiService"):GetGuiInset()
        local pos, size = window.AbsolutePosition, window.AbsoluteSize
        local p = UIS:GetMouseLocation() - inset
        return p.X >= pos.X and p.Y >= pos.Y and p.X < pos.X + size.X and p.Y < pos.Y + size.Y
    end
    local guiService = game:GetService("GuiService")
    local function readMenu() return guiService.MenuIsOpen end
    local function menuOpen()
        local ok, value = pcall(readMenu)
        return ok and value == true
    end
    local function captureInput(name)
        local slot = bindingCapture
        if not slot then return end
        bindingCapture = nil
        blocked[name] = true
        slot.set(name == "Escape" and "None" or name)
    end
    on(UIS.InputBegan, function(input, processed)
        if closed or not ready then return end
        local name = inputName(input)
        if not name then return end
        if UIS:GetFocusedTextBox() then cancelBind() return end
        if bindingCapture then
            -- Um segundo clique sobre o proprio botao e tratado em Activated.
            if name == "MouseButton1" and insideWindow() then return end
            captureInput(name)
            return
        end
        if blocked[name] or menuOpen() then return end
        if name == "MouseButton1" and insideWindow() then return end
        if processed and input.UserInputType ~= Enum.UserInputType.Keyboard and not mouseButtons[name] then return end
        for _, slot in ipairs(binds) do
            if slot.value == name and slot.callback then invoke(slot.callback) end
        end
    end)
    on(UIS.InputEnded, function(input)
        local name = inputName(input)
        if name then blocked[name] = nil end
    end)
    on(UIS.WindowFocusReleased, function()
        cancelBind()
        table.clear(blocked)
    end)
    on(UIS.TextBoxFocused, cancelBind)
    -- Activated e MouseButton1Click podem vir no mesmo clique.
    local function activate(b, callback)
        local last, source = -math.huge, nil
        on(b.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then source = nil end
        end)
        local function fire(from, input)
            if closed then return end
            local now = os.clock()
            if source and from ~= source and now-last < 0.05 then
                source = nil
                return
            end
            source, last = from, now
            local ok, err = pcall(callback, input)
            if not ok then issue("controle",err) end
        end
        b.Active = true
        on(b.Activated,function(input) fire(1,input) end)
        if b.MouseButton1Click then
            on(b.MouseButton1Click,function()
                fire(2,{UserInputType=Enum.UserInputType.MouseButton1})
            end)
        end
    end
    function OrionLib:Destroy()
        for _, c in ipairs(listeners) do c:Disconnect() end
        table.clear(listeners)
        if root then root:Destroy() root = nil end
        self.Root = nil
    end
    function OrionLib:MakeNotification(options)
        warn("[LKZ Painel] " .. tostring(options.Content))
        if root then
            local label = text(root, options.Content, UDim2.new(0,590,0,48))
            label.Position = UDim2.new(0.5,-295,1,-65)
            label.BackgroundTransparency = 0
            label.BackgroundColor3 = Color3.fromRGB(28,28,28)
            label.TextWrapped = true
            round(label)
            task.delay(options.Time or 5, function() label:Destroy() end)
        end
    end
    function OrionLib:MakeWindow(options)
        root = make("ScreenGui", {Name = "LKZPainelPC", Enabled = false, ResetOnSpawn = false,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100}, localGui)
        self.Root = root
        window = make("Frame", {Size = UDim2.fromOffset(615,390),
            Position = UDim2.new(0.5,-307,0.5,-195), BackgroundColor3 = Color3.new(1,1,1),
            BorderSizePixel = 0}, root)
        round(window, 12)
        make("UIStroke", {Color = Color3.new(0,0,0), Thickness = 3, Transparency = 0}, window)
        local gradient = make("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(210,12,30)),
                ColorSequenceKeypoint.new(0.32, Color3.fromRGB(95,6,18)),
                ColorSequenceKeypoint.new(0.66, Color3.fromRGB(22,5,11)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(5,5,9))
            }), Rotation = 32
        }, window)
        -- Camadas decorativas ficam atras da interface e nao capturam cliques.
        local backdrop = make("Frame", {Name = "AnimatedBackdrop", Size = UDim2.fromScale(1,1),
            BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1, Active = false}, window)
        round(backdrop,12)
        local ribbons = {}
        for i = 1, 3 do
            local ribbon = make("Frame", {AnchorPoint = Vector2.new(0.5,0.5),
                Position = UDim2.fromScale(0.4,0.5), Size = UDim2.fromScale(1.8,0.85),
                BackgroundColor3 = i == 2 and Color3.fromRGB(1,1,3) or Color3.fromRGB(240,8,28),
                BackgroundTransparency = i == 2 and 0.3 or 0.73,
                BorderSizePixel = 0, ZIndex = 1, Active = false}, backdrop)
            make("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0.05),
                NumberSequenceKeypoint.new(1,1)
            })}, ribbon)
            ribbons[i] = ribbon
        end
        local dust = {}
        local random = Random.new(2819)
        for i = 1, 32 do
            local size = random:NextInteger(2,6)
            local dot = make("Frame", {Name = "Dust", Size = UDim2.fromOffset(size,size),
                BackgroundColor3 = Color3.new(0,0,0), BackgroundTransparency = 0.3,
                BorderSizePixel = 0, ZIndex = 2, Active = false}, backdrop)
            round(dot, size)
            dust[i] = {object = dot, x = random:NextNumber(0.03,0.97),
                y = random:NextNumber(), speed = random:NextNumber(0.015,0.035),
                phase = random:NextNumber(0, math.pi*2)}
        end
        -- Pool fixo: nenhum objeto ou conexao e criado por quadro. Pausa com a janela oculta.
        local elapsed, budget, lastElapsed, lastAmount = 0, 0, nil, nil
        on(game:GetService("RunService").Heartbeat, function(dt)
            if not window.Visible or not root.Enabled then return end
            if animationEnabled then elapsed = elapsed + dt * animationSpeed end
            budget = budget + dt
            if budget < perf.menu then return end
            budget = budget % perf.menu
            local amount = dustEnabled and dustAmount or 0
            if elapsed == lastElapsed and amount == lastAmount then return end
            lastElapsed, lastAmount = elapsed, amount
            gradient.Rotation = 32 + math.sin(elapsed * 0.24) * 36
            gradient.Offset = Vector2.new(math.sin(elapsed * 0.31) * 0.22, math.cos(elapsed * 0.22) * 0.17)
            for i, ribbon in ipairs(ribbons) do
                ribbon.Position = UDim2.fromScale(0.5 + math.sin(elapsed * 0.16 + i*2) * 0.23,
                    0.5 + math.cos(elapsed * 0.2 + i) * 0.35)
                ribbon.Rotation = -32 + math.sin(elapsed * 0.12 + i) * 24
            end
            for i, particle in ipairs(dust) do
                local dot = particle.object
                local visible = i <= amount
                if dot.Visible ~= visible then dot.Visible = visible end
                if visible then
                    dot.Position = UDim2.fromScale(math.clamp(particle.x + math.sin(elapsed*0.3+particle.phase)*0.035,0.025,0.975),
                        0.03 + ((particle.y-elapsed*particle.speed)%1)*0.92)
                    dot.BackgroundTransparency = 0.25 + (math.sin(elapsed*0.55+particle.phase)+1)*0.2
                end
            end
        end)
        local divider = make("Frame", {Position = UDim2.fromOffset(14,48),
            Size = UDim2.new(1,-28,0,1), BorderSizePixel = 0,
            BackgroundColor3 = Color3.new(0,0,0), BackgroundTransparency = 0.05, ZIndex = 5}, window)
        -- Atalho da janela configurado na aba Aparencia.
        local title = text(window, options.Name, UDim2.new(1,-90,0,48))
        title.ZIndex = 5
        title.Font = Enum.Font.GothamBold
        title.TextSize = 16
        local close = button(window,"X",UDim2.fromOffset(32,30),UDim2.new(1,-40,0,8))
        close.ZIndex = 5
        activate(close,function()
            if options.CloseCallback then invoke(options.CloseCallback) else self:Destroy() end
        end)
        navigation = make("Frame",{Position = UDim2.fromOffset(8,55),
            Size = UDim2.new(0,140,1,-63),BackgroundTransparency = 1, ZIndex = 5},window)
        make("UIListLayout",{Padding = UDim.new(0,6)},navigation)
        content = make("Frame",{Position = UDim2.fromOffset(158,55),
            Size = UDim2.new(1,-166,1,-63),BackgroundTransparency = 1, ZIndex = 5},window)
        local dragging, startMouse, startPosition
        title.Active = true
        on(title.InputBegan,function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true startMouse = UIS:GetMouseLocation() startPosition = window.Position
            end
        end)
        on(UIS.InputEnded,function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
        end)
        on(UIS.InputChanged,function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                local delta = UIS:GetMouseLocation() - startMouse
                window.Position = startPosition + UDim2.fromOffset(delta.X,delta.Y)
            end
        end)
        local api = {}
        function api:MakeTab(settings)
            local page = make("ScrollingFrame",{Size = UDim2.fromScale(1,1),
                BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = Color3.new(0,0,0),
                CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
                Visible = #tabs == 0},content)
            make("UIListLayout",{Padding = UDim.new(0,6),SortOrder = Enum.SortOrder.LayoutOrder},page)
            local selector = button(navigation,settings.Name,UDim2.new(1,0,0,34))
            selector.BackgroundTransparency = 0
            selector.BackgroundColor3 = Color3.new(1,1,1)
            selector.Font = #tabs == 0 and Enum.Font.GothamBold or Enum.Font.Gotham
            table.insert(tabs,{page = page,button = selector})
            activate(selector,function()
                cancelBind()
                for _, item in ipairs(tabs) do
                    item.page.Visible = item.page == page
                    item.button.BackgroundTransparency = 0
                    item.button.BackgroundColor3 = Color3.new(1,1,1)
                    item.button.Font = item.page.Visible and Enum.Font.GothamBold or Enum.Font.Gotham
                    local tabGradient = item.button:FindFirstChildOfClass("UIGradient")
                    if tabGradient then tabGradient.Rotation = item.page.Visible and 15 or 65 end
                end
            end)
            local tab, order = {}, 0
            local function row(height)
                order = order + 1
                local r = make("Frame",{Size = UDim2.new(1,-7,0,height),
                    BackgroundColor3 = Color3.fromRGB(9,8,11),BorderSizePixel = 0,
                    LayoutOrder = order, BackgroundTransparency = 0.17},page)
                round(r, 8)
                make("UIStroke", {Color = Color3.new(0,0,0), Thickness = 1.5, Transparency = 0.05}, r)
                local accent = make("Frame", {Size = UDim2.new(0,2,1,-16), Position = UDim2.fromOffset(0,8),
                    BackgroundColor3 = Color3.new(0,0,0), BorderSizePixel = 0}, r)
                round(accent, 2)
                return r
            end
            function tab:AddGameInfo()
                local card = row(100)
                local fallback = text(card, "JOGO", UDim2.fromOffset(76,76))
                fallback.Position = UDim2.fromOffset(12,12)
                fallback.TextXAlignment = Enum.TextXAlignment.Center
                local image = make("ImageLabel", {Size = UDim2.fromOffset(76,76),
                    Position = UDim2.fromOffset(12,12), BackgroundTransparency = 1,
                    Image = game.GameId > 0 and ("rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150") or ""}, card)
                round(image,8)
                local name = text(card, "Carregando nome do jogo...", UDim2.new(1,-112,0,48))
                name.Position = UDim2.fromOffset(100,10)
                name.TextWrapped = true
                name.Font = Enum.Font.GothamBold
                local ids = text(card, "Place: " .. tostring(game.PlaceId), UDim2.new(1,-112,0,26))
                ids.Position = UDim2.fromOffset(100,62)
                task.spawn(function()
                    local market = game:GetService("MarketplaceService")
                    local ok, info = pcall(function()
                        return market:GetProductInfoAsync(game.PlaceId, Enum.InfoType.Asset)
                    end)
                    if not ok then
                        ok, info = pcall(function() return market:GetProductInfo(game.PlaceId) end)
                    end
                    if name.Parent then
                        name.Text = ok and type(info) == "table" and tostring(info.Name or "Nome indisponivel") or "Nome indisponivel"
                    end
                end)
            end
            function tab:AddSection(s) text(row(28),s.Name) return self end
            function tab:AddParagraph(heading, body)
                local label = text(row(76),heading .. "\n" .. body)
                label.TextWrapped = true
            end
            function tab:AddBind(s)
                local r = row(40)
                text(r,s.Name,UDim2.new(1,-160,1,0))
                local selectKey = button(r,"",UDim2.fromOffset(140,28),UDim2.new(1,-148,0,6))
                local key = settings.Name .. ":bind:" .. s.Name
                local slot = {callback = s.Callback}
                slot.value = validBind(preferences[key]) and preferences[key] or (s.Default or "None")
                function slot.display()
                    selectKey.Text = slot.value == "None" and "Sem tecla" or slot.value
                end
                function slot.set(name)
                    if not validBind(name) then return false end
                    slot.value = name
                    slot.display()
                    remember(key,name)
                    return true
                end
                activate(selectKey, function(input)
                    if closed or not ready then return end
                    if bindingCapture == slot and input and input.UserInputType == Enum.UserInputType.MouseButton1 then
                        -- Activated ja ocorre na soltura do botao esquerdo.
                        bindingCapture = nil
                        slot.set("MouseButton1")
                        return
                    end
                    cancelBind()
                    local focused = UIS:GetFocusedTextBox()
                    if focused then focused:ReleaseFocus() end
                    bindingCapture = slot
                    selectKey.Text = "Tecla ou mouse?"
                    local timer = {}
                    slot.timer = timer
                    task.delay(12, function()
                        if not closed and bindingCapture == slot and slot.timer == timer then cancelBind() end
                    end)
                end)
                table.insert(binds, slot)
                slot.set(slot.value)
                configSetters[key] = slot.set
                return {Set = function(_,v) return slot.set(v) end,
                    Matches = function(_,input) return inputName(input) == slot.value end,
                    IsDown = function()
                    local name = slot.value
                    if closed or bindingCapture or blocked[name] or name == "None"
                        or UIS:GetFocusedTextBox() or menuOpen() then return false end
                    if mouseButtons[name] then
                        return UIS:IsMouseButtonPressed(Enum.UserInputType[name]) and (name ~= "MouseButton1" or not insideWindow())
                    end
                    return keyCodes[name] ~= nil and UIS:IsKeyDown(keyCodes[name])
                end}
            end
            function tab:AddToggle(s)
                if controlDescriptions[s.Name] then self:AddParagraph("Sobre esta funcao", controlDescriptions[s.Name]) end
                local r = row(40)
                text(r,s.Name,UDim2.new(1,-55,1,0))
                local hit = button(r,"",UDim2.fromScale(1,1))
                hit.BackgroundTransparency = 1
                local box = make("TextLabel",{Position = UDim2.new(1,-34,0,8),
                    Size = UDim2.fromOffset(24,24), BackgroundColor3 = Color3.fromRGB(63,29,39),
                    Text = "", TextColor3 = Color3.new(1,1,1),TextSize = 18,
                    Font = Enum.Font.GothamBold,BorderSizePixel = 0},hit)
                round(box,4)
                local key = settings.Name .. ":" .. s.Name
                local saved = preferences[key]
                local value = s.Default == true
                if type(saved) == "boolean" then value = saved end
                local function set(v)
                    value = v == true
                    box.Text = value and "✓" or ""
                    box.BackgroundColor3 = value and Color3.fromRGB(205,24,50) or Color3.fromRGB(63,29,39)
                    invoke(s.Callback,value)
                    remember(key,value)
                end
                activate(hit,function() cancelBind() set(not value) end)
                set(value)
                configSetters[key] = set
                self:AddBind({Name = "Atalho: " .. s.Name, Callback = function() set(not value) end})
                return {Set = function(_,v) set(v) end}
            end
            function tab:AddSlider(s)
                if controlDescriptions[s.Name] then self:AddParagraph("Sobre este ajuste", controlDescriptions[s.Name]) end
                local r = row(64)
                local label = text(r,"",UDim2.new(1,-16,0,26))
                local bar = button(r,"",UDim2.new(1,-20,0,18),UDim2.fromOffset(10,35))
                local fill = make("Frame",{BackgroundColor3 = Color3.fromRGB(225,35,60),
                    BorderSizePixel = 0,Size = UDim2.new()},bar)
                round(fill)
                local key = settings.Name .. ":" .. s.Name
                local saved = preferences[key]
                local value, sliding = type(saved) == "number" and saved == saved and math.abs(saved) < math.huge and saved or s.Default, false
                local function set(v)
                    local step = s.Increment or 1
                    value = math.clamp(s.Min + math.floor((v-s.Min)/step+0.5)*step,s.Min,s.Max)
                    fill.Size = UDim2.fromScale((value-s.Min)/(s.Max-s.Min),1)
                    label.Text = s.Name .. ": " .. tostring(value) .. " " .. (s.ValueName or "")
                    invoke(s.Callback,value)
                    remember(key,value,sliding)
                end
                local function move()
                    local inset = game:GetService("GuiService"):GetGuiInset()
                    local x = UIS:GetMouseLocation().X - inset.X
                    set(s.Min + math.clamp((x-bar.AbsolutePosition.X)/math.max(bar.AbsoluteSize.X,1),0,1)*(s.Max-s.Min))
                end
                on(bar.InputBegan,function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then cancelBind() sliding = true move() end
                end)
                on(UIS.InputChanged,function(input)
                    if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then move() end
                end)
                on(UIS.InputEnded,function(input)
                    if sliding and input.UserInputType == Enum.UserInputType.MouseButton1 then
                        sliding = false
                        if ready and not closed then saveNow() end
                    end
                end)
                set(value)
                configSetters[key] = set
                return {Set = function(_,v) set(v) end}
            end
            -- Lista de jogadores: selecao manual por UserId, sem seguir ou clicar automaticamente.
            function tab:AddPlayerPicker(s)
                local card = row(298)
                local heading = text(card,"JOGADORES DO SERVIDOR",UDim2.new(1,-16,0,23))
                heading.Font = Enum.Font.GothamBold
                local search = make("TextBox", {Position = UDim2.fromOffset(10,27),
                    Size = UDim2.new(1,-20,0,31), BackgroundColor3 = Color3.fromRGB(25,12,18),
                    TextColor3 = Color3.new(1,1,1), PlaceholderColor3 = Color3.fromRGB(170,150,155),
                    PlaceholderText = "Buscar nome ou @usuario", Text = "", ClearTextOnFocus = false,
                    TextSize = 14, Font = Enum.Font.GothamMedium, BorderSizePixel = 0},card)
                round(search,6)
                local list = make("ScrollingFrame", {Position = UDim2.fromOffset(10,64),
                    Size = UDim2.new(1,-20,0,158), CanvasSize = UDim2.new(),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4,
                    ScrollBarImageColor3 = Color3.fromRGB(205,24,50),
                    BackgroundColor3 = Color3.fromRGB(13,8,12), BorderSizePixel = 0},card)
                round(list,6)
                make("UIListLayout", {Padding = UDim.new(0,3), SortOrder = Enum.SortOrder.LayoutOrder},list)
                local selection = text(card,"Selecione um jogador",UDim2.new(1,-20,0,30))
                selection.Position = UDim2.fromOffset(10,224)
                selection.TextTruncate = Enum.TextTruncate.AtEnd
                local go = button(card,"TELEPORTAR PARA SELECIONADO",UDim2.new(1,-20,0,32),UDim2.fromOffset(10,259))
                local entries, selectedId = {}, nil
                local function refresh()
                    local items, alive = {}, {}
                    local myCharacter = player.Character
                    local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")
                    local query = string.lower(search.Text)
                    for _, other in ipairs(Players:GetPlayers()) do
                        if other ~= player then
                            local id = other.UserId
                            alive[id] = true
                            local character = other.Character
                            local targetRoot = character and character:FindFirstChild("HumanoidRootPart")
                            local hum = character and character:FindFirstChildOfClass("Humanoid")
                            local distance = math.huge
                            if myRoot and targetRoot and hum and hum.Health > 0 then
                                distance = (targetRoot.Position-myRoot.Position).Magnitude
                            end
                            local matches = query == "" or string.find(string.lower(other.Name),query,1,true)
                                or string.find(string.lower(other.DisplayName),query,1,true)
                                or string.find("@"..string.lower(other.Name),query,1,true)
                            if matches then
                                table.insert(items,{player=other,id=id,distance=distance})
                            end
                        end
                    end
                    for id, item in pairs(entries) do
                        if not alive[id] then
                            item.object:Destroy()
                            entries[id] = nil
                        else
                            item.object.Visible = false
                        end
                    end
                    if selectedId and not alive[selectedId] then selectedId = nil end
                    table.sort(items,function(a,b)
                        if a.distance == b.distance then return a.id < b.id end
                        return a.distance < b.distance
                    end)
                    for index, info in ipairs(items) do
                        local id = info.id
                        local item = entries[id]
                        if not item then
                            local b = make("TextButton", {Size = UDim2.new(1,-6,0,31),
                                BackgroundColor3 = Color3.fromRGB(33,13,20), BorderSizePixel = 0,
                                Text = "", TextColor3 = Color3.new(1,1,1),
                                Font = Enum.Font.GothamMedium, TextSize = 13,
                                TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = true},list)
                            round(b,5)
                            item = {object = b}
                            entries[id] = item
                            -- A identidade pertence ao botao; a ordenacao nunca troca seu alvo.
                            b.Activated:Connect(function()
                                selectedId = id
                                refresh()
                            end)
                        end
                        local label = info.player.DisplayName .. " (@" .. info.player.Name .. ")"
                        local distance = info.distance == math.huge and "indisponivel" or (math.floor(info.distance+0.5).." studs")
                        local b = item.object
                        b.Text = (selectedId == id and "[X] " or "") .. label .. "  |  " .. distance
                        b.BackgroundColor3 = selectedId == id and Color3.fromRGB(137,21,40) or Color3.fromRGB(33,13,20)
                        b.LayoutOrder = index
                        b.Visible = true
                    end
                    local selected = selectedId and Players:GetPlayerByUserId(selectedId)
                    selection.Text = selected and ("Selecionado: @" .. selected.Name) or "Selecione um jogador"
                    go.Text = selected and ("TELEPORTAR: @"..selected.Name) or "TELEPORTAR PARA SELECIONADO"
                    go.Active = selected ~= nil
                    if #items == 0 and not selected then selection.Text = "Nenhum jogador encontrado" end
                end
                on(search:GetPropertyChangedSignal("Text"),refresh)
                activate(go,function()
                    local selected = selectedId and Players:GetPlayerByUserId(selectedId)
                    if selected then invoke(s.Callback,selected) end
                    refresh()
                end)
                local elapsed = 0.6
                on(game:GetService("RunService").Heartbeat,function(dt)
                    if not page.Visible or not window.Visible or not root.Enabled then return end
                    elapsed = elapsed + dt
                    if elapsed < 0.6 then return end
                    elapsed = 0
                    refresh()
                end)
                local ok, err = pcall(refresh)
                if not ok then issue("lista",err) end
            end
            function tab:AddConfigProfile()
                local card = row(178)
                local label = text(card,status,UDim2.new(1,-20,0,42))
                label.Position = UDim2.fromOffset(10,3)
                label.TextWrapped = true
                label.TextSize = 12
                statusChanged = function(message)
                    if label.Parent then label.Text = message end
                end
                local field = make("TextBox", {Position = UDim2.fromOffset(10,50),
                    Size = UDim2.new(1,-20,0,73), BackgroundColor3 = Color3.fromRGB(20,9,13),
                    BorderSizePixel = 0, TextColor3 = Color3.new(1,1,1),
                    TextSize = 12, Font = Enum.Font.Code, Text = "", MultiLine = true,
                    ClearTextOnFocus = false, TextWrapped = true,
                    PlaceholderText = "Exporte ou cole seu perfil JSON aqui"}, card)
                round(field,6)
                local exportButton = button(card,"Exportar perfil",UDim2.new(0.5,-15,0,34),UDim2.fromOffset(10,132))
                local importButton = button(card,"Importar perfil",UDim2.new(0.5,-15,0,34),UDim2.new(0.5,5,0,132))
                activate(exportButton,function()
                    cancelBind()
                    local ok, payload = pcall(exportConfig)
                    if not ok then self._configNotify("Falha ao exportar.") return end
                    field.Text = payload
                    self._configNotify("Copie o JSON (Ctrl+A, Ctrl+C) e guarde em um arquivo de texto.")
                end)
                activate(importButton,function()
                    cancelBind()
                    local _, message = importConfig(field.Text)
                    self._configNotify(message)
                end)
            end
            tab._configNotify = function(message)
                OrionLib:MakeNotification({Content = message, Time = 5})
            end
            function tab:AddButton(s)
                if controlDescriptions[s.Name] then self:AddParagraph("Sobre esta acao", controlDescriptions[s.Name]) end
                local r = row(38)
                local b = button(r,s.Name,UDim2.fromScale(1,1))
                activate(b,function() cancelBind() invoke(s.Callback) end)
            end
            return tab
        end
        on(UIS.WindowFocusReleased, function()
            if ready and not closed and dirty then saveNow() end
        end)
        on(player.OnTeleport, function()
            if ready and not closed and dirty then saveNow() end
        end)
        self._initVisual = function()
            local visual = api:MakeTab({Name = "Aparencia"})
            visual:AddSection({Name = "PERSONALIZAR PAINEL"})
            visual:AddBind({Name = "Mostrar / ocultar janela", Default = "Insert", Callback = function() window.Visible = not window.Visible end})
            visual:AddToggle({Name = "Animacao do fundo", Default = true, Callback = function(v) animationEnabled = v end})
            visual:AddToggle({Name = "Poeira no fundo", Default = true, Callback = function(v) dustEnabled = v end})
            visual:AddSlider({Name = "Quantidade de particulas", Min = 0, Max = 32, Default = 24,
                Increment = 1, ValueName = "particulas", Callback = function(v) dustAmount = v end})
            visual:AddSlider({Name = "Velocidade da animacao", Min = 10, Max = 200, Default = 100,
                Increment = 5, ValueName = "%", Callback = function(v) animationSpeed = v / 100 end})
            visual:AddSlider({Name = "Escala do painel", Min = 70, Max = 120, Default = 100,
                Increment = 5, ValueName = "%", Callback = function(v)
                    local scale = window:FindFirstChildOfClass("UIScale")
                    if not scale then scale = make("UIScale", {}, window) end
                    scale.Scale = v / 100
                end})
            visual:AddButton({Name = "Centralizar janela", Callback = function()
                window.AnchorPoint = Vector2.new(0.5,0.5)
                window.Position = UDim2.fromScale(0.5,0.5)
            end})
            visual:AddButton({Name = "Salvar configuracoes agora", Callback = function()
                self:MakeNotification({Content = saveNow(true) and "Configuracoes salvas e verificadas." or "Nao foi possivel confirmar a gravacao local. Exporte o perfil.", Time = 5})
            end})
            visual:AddParagraph("Configuracoes", "Perfil global nesta pasta. Se o jogo usar outra pasta, exporte e importe o perfil. O Ataque TP tambem salva o estado ligado.")
            visual:AddConfigProfile()
        end
        return api
    end
    function OrionLib:Init()
        if self._initVisual then self._initVisual() end
        window.Visible = true
        root.Enabled = true
    end
end

-- Integracao PC: ESP RGB e Aimbot.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")
local me = Players.LocalPlayer

local state = {
    esp = false, aim = false, showFOV = true,
    radius = 150, smooth = 0.35, speed = 0.2, transparency = 0.45, teamCheck = false, maxDistance = 0,
    skeleton = false, tracer = false, names = false, health = false, distance = false,
    espTeam = false, espRGB = true, lineThickness = 2, identify = true, espOpacity = 1
}
local connections, tracked, highlights = {}, {}, {}
local circle, destroyed = nil, false
local controller = {}
writeShared("OrionPCController", controller)
local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end
-- ESP modular. Nenhum filtro de distancia: somente personagens replicados.
-- Camada nativa de interface, independente da API Drawing.
local espGui
local visuals = {}
local baseColor = Color3.fromRGB(255, 65, 90)
local white = Color3.fromRGB(255, 255, 255)
local function anyOverlay()
    return state.skeleton or state.tracer or state.names or state.health or state.distance
        or (state.esp and state.identify)
end
local function anyESP()
    return not destroyed and (state.esp or anyOverlay())
end
-- O mesmo criterio alimenta o texto e a opcao de ocultar aliados.
local allyTag = {text="ALIADO", color=Color3.fromRGB(86,235,149)}
local enemyTag = {text="INIMIGO", color=Color3.fromRGB(255,85,93)}
local unknownTag = {text="INDEFINIDO", color=Color3.fromRGB(208,214,226)}
local function relation(player)
    if me.Neutral or player.Neutral then return unknownTag end
    local mine, other = me.Team, player.Team
    if not mine or not other then return unknownTag end
    if mine == other then return allyTag end
    return enemyTag
end
local function highlightOpacity(h)
    h.OutlineTransparency = 1 - state.espOpacity
    h.FillTransparency = 1 - (1 - state.transparency) * state.espOpacity
end
local function textOpacity(item)
    item.TextTransparency = 1 - state.espOpacity
    item.TextStrokeTransparency = 1 - 0.85 * state.espOpacity
end
local function visualOpacity(v)
    local alpha = 1 - state.espOpacity
    v.tracer.BackgroundTransparency = alpha
    v.empty.BackgroundTransparency = alpha
    v.fill.BackgroundTransparency = alpha
    for _,line in pairs(v.lines) do line.BackgroundTransparency = alpha end
    textOpacity(v.tag)
    textOpacity(v.name)
    textOpacity(v.hp)
    textOpacity(v.distance)
end
local function setOpacity(percent)
    state.espOpacity = math.clamp(percent/100,0,1)
    for _,h in pairs(highlights) do highlightOpacity(h) end
    for _,v in pairs(visuals) do visualOpacity(v) end
    if espGui then espGui.Enabled = state.espOpacity > 0 end
end
local function ui(class, properties, parent)
    local obj = Instance.new(class)
    for k, v in pairs(properties) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local function getESPGui()
    if not espGui then
        espGui = ui("ScreenGui", {Name = "LKZ_ESP_Overlay", ResetOnSpawn = false, Enabled = state.espOpacity > 0,
            IgnoreGuiInset = true, DisplayOrder = 99, ZIndexBehavior = Enum.ZIndexBehavior.Sibling},
            me:WaitForChild("PlayerGui"))
    end
    return espGui
end
local function newLine(parent)
    return ui("Frame", {BackgroundColor3 = baseColor, BackgroundTransparency = 1-state.espOpacity, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5,0.5), Visible = false, Active = false}, parent)
end
local function newText(parent, width, height)
    return ui("TextLabel", {Size = UDim2.fromOffset(width,height), AnchorPoint = Vector2.new(0.5,0.5),
        BackgroundTransparency = 1, TextColor3 = white, TextStrokeTransparency = 0.15,
        Font = Enum.Font.GothamBold, TextSize = 12, Visible = false, Active = false}, parent)
end
local function newVisual(player, character)
    local root = ui("Frame", {Name = "Player_" .. player.UserId, Size = UDim2.fromScale(1,1),
        BackgroundTransparency = 1, Visible = false, Active = false}, getESPGui())
    local v = {character = character, root = root, lines = {}, lineCount = 0, parts = {}, tracer = newLine(root)}
    v.tag = newText(root, 130, 16)
    v.name = newText(root, 220, 16)
    v.distance = newText(root, 150, 15)
    v.hp = newText(root, 120, 15)
    v.bar = ui("Frame", {Size = UDim2.fromOffset(64,5), AnchorPoint = Vector2.new(0.5,0.5),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false},root)
    -- As duas metades da barra ficam lado a lado para nao somar opacidades.
    v.empty = ui("Frame", {AnchorPoint=Vector2.new(1,0), Position=UDim2.fromScale(1,0),
        Size=UDim2.fromScale(0,1), BackgroundColor3=Color3.fromRGB(24,24,28), BorderSizePixel=0},v.bar)
    v.fill = ui("Frame", {Size = UDim2.fromScale(1,1), BackgroundColor3 = Color3.fromRGB(50,230,90),
        BorderSizePixel = 0},v.bar)
    visualOpacity(v)
    visuals[player] = v
    return v
end
local function removeVisual(player)
    local v = visuals[player]
    if v then v.root:Destroy() visuals[player] = nil end
end
local function removeHighlight(player)
    if highlights[player] then highlights[player]:Destroy() end
    highlights[player] = nil
end
local function applyHighlight(player, character)
    removeHighlight(player)
    if not state.esp or destroyed or player == me or not character then return end
    local h = Instance.new("Highlight")
    h.Name = "OrionPC_RGB"
    h.Adornee = character
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlightOpacity(h)
    h.FillColor = Color3.fromHSV((os.clock() * state.speed) % 1, 1, 1)
    h.OutlineColor = h.FillColor
    h.Enabled = not state.espTeam or relation(player) ~= allyTag
    h.Parent = character
    highlights[player] = h
end
local function attach(player, character)
    removeVisual(player)
    applyHighlight(player, character)
end
local function untrack(player)
    if tracked[player] then
        for _, c in ipairs(tracked[player]) do c:Disconnect() end
    end
    tracked[player] = nil
    removeHighlight(player)
    removeVisual(player)
end
local function track(player)
    if player == me or tracked[player] or not anyESP() then return end
    tracked[player] = {
        player.CharacterAdded:Connect(function(character) attach(player, character) end),
        player.CharacterRemoving:Connect(function(character)
            local v = visuals[player]
            if v and v.character == character then removeVisual(player) end
            local h = highlights[player]
            if h and h.Adornee == character then removeHighlight(player) end
        end)
    }
    if player.Character then attach(player, player.Character) end
end
local function refreshESP()
    if anyESP() then
        for _, player in ipairs(Players:GetPlayers()) do
            track(player)
            local character = player.Character
            if state.esp and player ~= me and character and not highlights[player] then
                applyHighlight(player, character)
            elseif not state.esp then removeHighlight(player) end
            if not anyOverlay() then removeVisual(player) end
        end
    else
        local list = {}
        for player in pairs(tracked) do table.insert(list, player) end
        for _, player in ipairs(list) do untrack(player) end
    end
    if (destroyed or not anyOverlay()) and espGui then espGui:Destroy() espGui = nil end
end
local function setESP(value)
    state.esp = value and not destroyed
    refreshESP()
end
local function setESPOption(key, value)
    state[key] = value and not destroyed
    refreshESP()
end
local function part(character, name)
    local obj = character:FindFirstChild(name)
    return obj and obj:IsA("BasePart") and obj or nil
end
local function project(camera, point)
    if not point then return nil end
    local p, visible = camera:WorldToViewportPoint(point)
    if p.Z <= 0 or not visible then return nil end
    return Vector2.new(p.X,p.Y)
end
local function drawLine(obj, a, b, color)
    if not a or not b then obj.Visible = false return end
    local delta = b-a
    local length = delta.Magnitude
    if length < 0.5 then obj.Visible = false return end
    local center = (a+b)*0.5
    obj.Position = UDim2.fromOffset(center.X,center.Y)
    obj.Size = UDim2.fromOffset(length,state.lineThickness)
    obj.Rotation = math.deg(math.atan2(delta.Y,delta.X))
    if obj.BackgroundColor3 ~= color then obj.BackgroundColor3 = color end
    if not obj.Visible then obj.Visible = true end
end
local updateESP
do
local r15Links = {
    {"Head","UpperTorso"}, {"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"}, {"LeftUpperArm","LeftLowerArm"}, {"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"}, {"RightUpperArm","RightLowerArm"}, {"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"}, {"LeftUpperLeg","LeftLowerLeg"}, {"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"}, {"RightUpperLeg","RightLowerLeg"}, {"RightLowerLeg","RightFoot"}
}
local r6Limbs = {"Left Arm","Right Arm","Left Leg","Right Leg"}
local function cachedPart(v, name)
    local obj = v.parts[name]
    if obj and obj.Parent == v.character and obj.Name == name then return obj end
    obj = part(v.character, name)
    v.parts[name] = obj
    return obj
end
-- Cada articulacao R15 tem um unico indice, mesmo quando aparece em varias linhas.
local joints, indices, points = {}, {}, {}
for _, pair in ipairs(r15Links) do
    for i = 1,2 do
        local name = pair[i]
        if not indices[name] then
            joints[#joints+1] = name
            indices[name] = #joints
        end
        pair[i] = indices[name]
    end
end
local function segment(v, i, a, b, color)
    local line = v.lines[i]
    if not line then
        if not a or not b then return end
        line = newLine(v.root)
        v.lines[i] = line
    end
    drawLine(line,a,b,color)
end
local function updateSkeleton(v,camera,humanoid,color)
    local count = 0
    if state.skeleton then
        if humanoid.RigType == Enum.HumanoidRigType.R15 then
            for i,name in ipairs(joints) do
                local node = cachedPart(v,name)
                points[i] = node and project(camera,node.Position) or nil
            end
            count = #r15Links
            for i,pair in ipairs(r15Links) do
                segment(v,i,points[pair[1]],points[pair[2]],color)
            end
        else
            local torso = cachedPart(v,"Torso")
            if torso then
                local delta = Vector3.new(0,torso.Size.Y*0.35,0)
                local upper = project(camera,torso.CFrame:PointToWorldSpace(delta))
                local lower = project(camera,torso.CFrame:PointToWorldSpace(-delta))
                local head = cachedPart(v,"Head")
                segment(v,1,head and project(camera,head.Position),upper,color)
                segment(v,2,upper,lower,color)
                count = 2
                for i,name in ipairs(r6Limbs) do
                    local limb = cachedPart(v,name)
                    if limb then
                        local half = Vector3.new(0,limb.Size.Y*0.5,0)
                        local top = project(camera,limb.CFrame:PointToWorldSpace(half))
                        local bottom = project(camera,limb.CFrame:PointToWorldSpace(-half))
                        segment(v,count+1,i <= 2 and upper or lower,top,color)
                        segment(v,count+2,top,bottom,color)
                        count = count + 2
                    end
                end
            end
        end
    end
    for i = count+1,v.lineCount do
        local line = v.lines[i]
        if line and line.Visible then line.Visible = false end
    end
    v.lineCount = count
end
local function show(object, on)
    if object.Visible ~= on then object.Visible = on end
end
local function label(obj, point, offset, content, color)
    show(obj,true)
    obj.Position = UDim2.fromOffset(point.X,point.Y+offset)
    if obj.Text ~= content then obj.Text = content end
    if obj.TextColor3 ~= color then obj.TextColor3 = color end
end
local function updateLabels(v, player, point, rootPart, ownRoot, humanoid, color, tag)
    if not point then
        if v.labels then
            show(v.tag,false)
            show(v.name,false)
            show(v.bar,false)
            show(v.hp,false)
            show(v.distance,false)
            v.labels = false
        end
        return
    end
    v.labels = true
    local offset = -9
    if state.names then
        if v.display ~= player.DisplayName or v.username ~= player.Name then
            v.display, v.username = player.DisplayName, player.Name
            v.title = v.display == v.username and v.username or (v.display .. " (@" .. v.username .. ")")
        end
        label(v.name,point,offset,v.title,color)
        offset = offset - 16
    else
        show(v.name,false)
    end
    if state.identify then
        label(v.tag,point,offset,tag.text,tag.color)
        offset = offset - 16
    else
        show(v.tag,false)
    end
    show(v.bar,state.health)
    if state.health then
        v.bar.Position = UDim2.fromOffset(point.X,point.Y+offset)
        local hp, cap = humanoid.Health, humanoid.MaxHealth
        if hp ~= v.hpLast or cap ~= v.capLast then
            v.hpLast, v.capLast = hp, cap
            local ratio = math.clamp(hp/math.max(cap,1),0,1)
            v.fill.Size = UDim2.fromScale(ratio,1)
            v.empty.Size = UDim2.fromScale(1-ratio,1)
            v.fill.BackgroundColor3 = Color3.fromHSV(ratio/3,0.85,1)
            v.hpText = string.format("%d / %d HP",math.ceil(hp),math.ceil(cap))
        end
        offset = offset - 10
        label(v.hp,point,offset,v.hpText,white)
        offset = offset - 15
    else
        show(v.hp,false)
    end
    if state.distance and ownRoot then
        local distance = math.floor((rootPart.Position-ownRoot.Position).Magnitude + 0.5)
        if distance ~= v.lastDistance then
            v.lastDistance = distance
            v.distanceText = tostring(distance) .. " studs"
        end
        label(v.distance,point,offset,v.distanceText,white)
    else
        show(v.distance,false)
    end
end
local function nearViewport(camera,position,size,scale)
    if not scale then return true end
    local p = camera:WorldToViewportPoint(position)
    if p.Z < -12 then return false end
    if p.Z <= 12 then return true end
    local pad = scale/(p.Z-12)+16
    return p.X >= -pad and p.Y >= -pad and p.X <= size.X+pad and p.Y <= size.Y+pad
end
local rgbClock, lastRGB = 1, baseColor
updateESP = function(camera,dt)
    if not anyESP() then return end
    local overlay = anyOverlay()
    local labels = state.identify or state.names or state.health or state.distance
    local ownRoot = state.distance and me.Character and part(me.Character,"HumanoidRootPart")
    local size = overlay and camera and camera.ViewportSize
    local fov = size and camera.FieldOfView
    local scale = type(fov) == "number" and fov > 0 and 6*size.Y/math.tan(math.rad(fov)*0.5)
    local bottom = size and state.tracer and Vector2.new(size.X*0.5,size.Y-2)
    rgbClock = rgbClock + dt
    local refresh = rgbClock >= perf.rgb
    if refresh then
        rgbClock = rgbClock % perf.rgb
        lastRGB = Color3.fromHSV((os.clock()*state.speed)%1,1,1)
    end
    local color = state.espRGB and lastRGB or baseColor
    for player in pairs(tracked) do
        local character = player.Character
        local v = visuals[player]
        if v and v.character ~= character then removeVisual(player) v = nil end
        local h = highlights[player]
        local rootPart, humanoid
        local tag = (state.identify or state.espTeam) and relation(player) or unknownTag
        if character and not (state.espTeam and tag == allyTag) then
            rootPart = v and cachedPart(v,"HumanoidRootPart") or part(character,"HumanoidRootPart")
            humanoid = v and v.humanoid
            if not humanoid or humanoid.Parent ~= character then
                humanoid = character:FindFirstChildOfClass("Humanoid")
                if v then v.humanoid = humanoid end
            end
        end
        local active = rootPart ~= nil and humanoid ~= nil and humanoid.Health > 0
        if h and h.Parent then
            local enabled = active and state.esp
            if h.Enabled ~= enabled then h.Enabled = enabled end
            if enabled and refresh then h.FillColor = lastRGB h.OutlineColor = lastRGB end
        elseif h then highlights[player] = nil end
        if overlay and active and size and nearViewport(camera,rootPart.Position,size,scale) then
            if not v then v = newVisual(player,character) end
            show(v.root,true)
            if bottom then
                drawLine(v.tracer,bottom,project(camera,rootPart.Position),color)
            else
                show(v.tracer,false)
            end
            if state.skeleton or v.lineCount > 0 then updateSkeleton(v,camera,humanoid,color) end
            if labels or v.labels then
                local head = labels and cachedPart(v,"Head")
                local point = head and project(camera,head.Position+Vector3.new(0,head.Size.Y*0.5+0.35,0))
                updateLabels(v,player,point,rootPart,ownRoot,humanoid,color,tag)
            end
        elseif v then show(v.root,false) end
    end
end
end
local function notify(message)
    OrionLib:MakeNotification({Name = "Orion PC", Content = message,
        Image = "rbxassetid://4483345998", Time = 6})
end

-- Ataque experimental: ida, tentativa de clique e retorno. Nao confirma dano.
local rapid = {enabled = false, teamCheck = true, offset = 4, interval = 0.6, hold = 0.001}
local rapidToggle, trip, inputSender
local rapidClock, nextTrip = 0, 0
local lastAttacked = {}
local function inputButton(position, down)
    if not inputSender then
        local ok, virtual = pcall(function() return UIS:CreateVirtualInput() end)
        if ok and virtual then
            inputSender = function(p, pressed)
                virtual:SendMouseButton(p, Enum.UserInputType.MouseButton2, pressed, 0)
            end
        else
            local manager = game:GetService("VirtualInputManager")
            inputSender = function(p, pressed)
                manager:SendMouseButtonEvent(math.floor(p.X), math.floor(p.Y), 1, pressed, game, 0)
            end
        end
    end
    inputSender(position, down)
end
local function finishTrip()
    local pending = trip
    if not pending then return end
    trip = nil
    if pending.pressed then
        local released, releaseError = pcall(inputButton, pending.mouse, false)
        if not released then warn("[LKZ Painel] Falha ao soltar clique: " .. tostring(releaseError)) end
    end
    local health = pending.character:FindFirstChildOfClass("Humanoid")
    if me.Character == pending.character and pending.root.Parent and health and health.Health > 0 then
        pending.root.CFrame = pending.origin
        pending.root.AssemblyLinearVelocity = pending.velocity
        pending.root.AssemblyAngularVelocity = pending.angular
        if Workspace.CurrentCamera == pending.camera then pending.camera.CFrame = pending.view end
    end
end
local function stopRapid()
    rapid.enabled = false
    finishTrip()
end
local function findRapidTarget(origin)
    local best, distance = nil, math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        local ally = rapid.teamCheck and not me.Neutral and not player.Neutral
            and me.Team ~= nil and player.Team == me.Team
        if player ~= me and not ally then
            local model = player.Character
            local root = model and model:FindFirstChild("HumanoidRootPart")
            local head = model and model:FindFirstChild("Head")
            local health = model and model:FindFirstChildOfClass("Humanoid")
            if root and head and head:IsA("BasePart") and health and health.Health > 0
                and rapidClock - (lastAttacked[player] or -100) >= 0.8 then
                local d = (root.Position - origin).Magnitude
                if d < distance then best = {player = player, root = root, head = head} distance = d end
            end
        end
    end
    return best
end
local function rapidStep(dt)
    rapidClock = rapidClock + dt
    if trip then
        if rapidClock >= trip.releaseAt and trip.pressed then
            inputButton(trip.mouse, false)
            trip.pressed = false
            -- Retorna nesta mesma atualizacao, imediatamente depois da soltura.
            finishTrip()
        end
        return
    end
    if not rapid.enabled or rapidClock < nextTrip or UIS:GetFocusedTextBox() then return end
    local character = me.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local health = character and character:FindFirstChildOfClass("Humanoid")
    local equipped = character and character:FindFirstChildOfClass("Tool")
    local camera = Workspace.CurrentCamera
    if not root or not health or health.Health <= 0 or not equipped or not camera then return end
    local target = findRapidTarget(root.Position)
    if not target then return end
    local origin = root.CFrame
    trip = {character = character, root = root, origin = origin,
        velocity = root.AssemblyLinearVelocity, angular = root.AssemblyAngularVelocity,
        camera = camera, view = camera.CFrame, mouse = UIS:GetMouseLocation(),
        pressed = false, releaseAt = rapidClock + rapid.hold}
    local destination = target.root.Position - target.root.CFrame.LookVector * rapid.offset
    root.CFrame = CFrame.new(destination, Vector3.new(target.root.Position.X, destination.Y, target.root.Position.Z))
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    camera.CFrame = CFrame.new(destination + Vector3.new(0,2,0), target.head.Position)
    local screen = camera:WorldToViewportPoint(target.head.Position)
    local inset = GuiService:GetGuiInset()
    trip.mouse = Vector2.new(screen.X, screen.Y) + inset
    -- Marca antes de enviar para tentar soltar mesmo se a chamada falhar parcialmente.
    trip.pressed = true
    inputButton(trip.mouse, true)
    lastAttacked[target.player] = rapidClock
    nextTrip = rapidClock + math.max(rapid.interval, rapid.hold + 0.001)
    if rapid.hold == 0 then
        inputButton(trip.mouse, false)
        trip.pressed = false
        finishTrip()
    end
end

-- Circulo nativo, sem depender de leitura/escrita de propriedades externas.
local circleGui, circleSize
local circleRetry = 0
local function removeCircle()
    if circleGui then pcall(function() circleGui:Destroy() end) end
    circleGui, circle, circleSize = nil, nil, nil
end
local function ensureCircle()
    if circle and circle.Parent and circleGui and circleGui.Parent then return true end
    if os.clock() < circleRetry then return false end
    removeCircle()
    local ok, err = pcall(function()
        circleGui = ui("ScreenGui", {Name="LKZ_FOV", DisplayOrder=98, ResetOnSpawn=false,
            IgnoreGuiInset=true, ZIndexBehavior=Enum.ZIndexBehavior.Sibling},localGui)
        circle = ui("Frame",{Name="FOV",Visible=false,Active=false,BorderSizePixel=0,
            BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,0.5),
            Size=UDim2.fromOffset(state.radius*2,state.radius*2)},circleGui)
        ui("UICorner",{CornerRadius=UDim.new(0.5,0)},circle)
        ui("UIStroke",{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
            Color=Color3.fromRGB(0,255,255),Thickness=1.5},circle)
        circleSize = state.radius
    end)
    if not ok then circleRetry = os.clock() + 5 removeCircle() issue("FOV",err) end
    return ok
end
local function renderCircle(camera)
    if not (state.aim and state.showFOV and camera) then
        if circle and circle.Visible then circle.Visible = false end
        return
    end
    if not ensureCircle() then return end
    local mouse = UIS:GetMouseLocation()
    circle.Position = UDim2.fromOffset(mouse.X, mouse.Y)
    if circleSize ~= state.radius then
        circleSize = state.radius
        circle.Size = UDim2.fromOffset(circleSize*2,circleSize*2)
    end
    if not circle.Visible then circle.Visible = true end
end
-- Mira V3.4. O circulo e os pontos projetados usam a mesma origem de tela.
local aimStepName = "LKZ_PainelPC_Camera_34"
local aimBound, hasFocus = false, true
local lock = {cooldown = 0, lost = 0}
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
sight.IgnoreWater = true
local function resetAim()
    lock.player, lock.head, lock.offset = nil, nil, nil
    lock.lost, lock.cooldown = 0, 0
end
local function inspectTarget(player, camera, cursor, ownRoot, radius)
    if player == me or player.Parent ~= Players then return end
    if state.teamCheck and not me.Neutral and not player.Neutral and me.Team and me.Team == player.Team then return end
    local model = player.Character
    local head = model and model:FindFirstChild("Head")
    local torso = model and model:FindFirstChild("HumanoidRootPart")
    local hum = model and model:FindFirstChildOfClass("Humanoid")
    if not head or not head:IsA("BasePart") or not torso or not torso:IsA("BasePart")
        or not hum or hum.Health <= 0 then return end
    if state.maxDistance > 0 and (torso.Position - ownRoot.Position).Magnitude > state.maxDistance then return end
    local point, inFrame = camera:WorldToViewportPoint(head.Position)
    local x, y = point.X - cursor.X, point.Y - cursor.Y
    local score = x*x + y*y
    if not inFrame or point.Z <= 0 or score > radius*radius then return head, torso, nil end
    return head, torso, score
end
local function clearView(camera, head)
    local origin = camera.CFrame.Position
    local delta = head.Position - origin
    if delta.Magnitude < 0.01 then return false end
    local hit = Workspace:Raycast(origin, delta, sight)
    return not hit or hit.Instance:IsDescendantOf(head.Parent)
end
local function pickTarget(camera, cursor, ownRoot, dt)
    if lock.player then
        -- A pequena margem evita perder o alvo a cada oscilacao na borda do FOV.
        local margin = math.clamp(state.radius * 0.12, 4, 24)
        local head, torso, score = inspectTarget(lock.player, camera, cursor, ownRoot, state.radius + margin)
        if head and head == lock.head then
            if score and clearView(camera, head) then
                lock.lost = 0
                return head, torso
            end
            -- Pausa a correcao imediatamente se houver obstaculo. Nao pula para outro alvo por um quadro.
            lock.lost = lock.lost + dt
            if lock.lost < 0.12 then return end
        end
        resetAim()
    end
    lock.cooldown = lock.cooldown - dt
    if lock.cooldown > 0 then return end
    local bestScore, bestPlayer, bestHead, bestTorso
    for _, p in ipairs(Players:GetPlayers()) do
        local head, torso, score = inspectTarget(p, camera, cursor, ownRoot, state.radius)
        if score and (not bestScore or score < bestScore or (score == bestScore and p.UserId < bestPlayer.UserId))
            and clearView(camera, head) then
            bestScore, bestPlayer, bestHead, bestTorso = score, p, head, torso
        end
    end
    if not bestHead then
        lock.cooldown = 1/30
        return
    end
    lock.player, lock.head = bestPlayer, bestHead
    return bestHead, bestTorso
end
local function stablePoint(head, torso, dt)
    -- Filtra apenas a animacao relativa. O deslocamento principal acompanha o corpo.
    local base = torso.Position
    local relative = head.Position - base
    local change = lock.offset and (relative - lock.offset).Magnitude or math.huge
    if change > 1.25 then
        lock.offset = relative
    else
        local rate = 12 + 40 * math.clamp((change - 0.12) / 0.6, 0, 1)
        lock.offset = lock.offset:Lerp(relative, 1 - math.exp(-rate*dt))
    end
    return base + lock.offset
end
local function rotateCamera(camera, cursor, target, dt)
    local cf = camera.CFrame
    local offset = target - cf.Position
    if offset.Magnitude < 0.01 then return end
    local projected, visible = camera:WorldToViewportPoint(target)
    if not visible or projected.Z <= 0 then return end
    local dx, dy = projected.X - cursor.X, projected.Y - cursor.Y
    local errorPixels = math.sqrt(dx*dx + dy*dy)
    if errorPixels <= 0.75 then return end
    local pitch, yaw, roll = cf:ToOrientation()
    local direction = offset.Unit
    -- Calcula os angulos para o ponto sob o cursor, inclusive com mouse livre.
    -- Mantem a posicao e a inclinacao lateral da camera do jogo.
    local ray = camera:ViewportPointToRay(cursor.X, cursor.Y, 0).Direction
    local localRay = CFrame.fromOrientation(pitch, yaw, 0):VectorToObjectSpace(ray)
    local length = math.sqrt(localRay.Y*localRay.Y + localRay.Z*localRay.Z)
    if length < 1e-5 or math.abs(direction.Y) > length + 1e-5 then return end
    local pitchGoal = math.asin(math.clamp(direction.Y/length, -1, 1)) - math.atan2(localRay.Y, -localRay.Z)
    pitchGoal = math.clamp(pitchGoal, -math.rad(89), math.rad(89))
    local depth = -localRay.Z * math.cos(pitchGoal) - localRay.Y * math.sin(pitchGoal)
    local yawGoal = math.atan2(-direction.X, -direction.Z) + math.atan2(localRay.X, depth)
    local deltaYaw = math.atan2(math.sin(yawGoal - yaw), math.cos(yawGoal - yaw))
    local deltaPitch = pitchGoal - pitch
    local strength = math.clamp(state.smooth, 0.01, 0.90)
    local rate = -60 * math.log(1 - strength)
    local ease = math.clamp((errorPixels - 0.75) / 3, 0.12, 1)
    local alpha = 1 - math.exp(-rate * dt * ease)
    local angle = math.sqrt(deltaYaw*deltaYaw + deltaPitch*deltaPitch)
    if angle < 1e-7 then return end
    alpha = math.min(alpha, math.rad(120 + 540*strength) * dt / angle)
    camera.CFrame = CFrame.new(cf.Position) * CFrame.fromOrientation(
        pitch + deltaPitch*alpha, yaw + deltaYaw*alpha, roll)
end
local function aimFrame(dt, input)
    local camera = Workspace.CurrentCamera
    if destroyed or not state.aim or not hasFocus or not camera or trip or not input:IsDown() then
        if lock.player or lock.cooldown > 0 then resetAim() end
        return
    end
    local character = me.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then resetAim() return end
    if camera ~= lock.camera or character ~= lock.character then
        resetAim()
        lock.camera, lock.character = camera, character
        sight.FilterDescendantsInstances = {character, camera}
    end
    local cursor = UIS:GetMouseLocation()
    local head, torso = pickTarget(camera, cursor, root, dt)
    if not head then return end
    dt = math.clamp(dt, 0, 1/15)
    rotateCamera(camera, cursor, stablePoint(head, torso, dt), dt)
end
-- Iluminacao local. Apenas os valores alterados por este painel sao restaurados.
local lightControl = {extra=false, day=false, amount=40}
do
    local lighting, effect, connection
    local original, written, goals = {}, {}, {}
    local amountApplied
    local function release(prop)
        local last = written[prop]
        if last == nil then return end
        if lighting[prop] == last then lighting[prop] = original[prop] end
        original[prop], written[prop], goals[prop] = nil, nil, nil
    end
    local function update(prop, mode, amount)
        local current = lighting[prop]
        local previous = written[prop]
        -- Se o jogo mudou a luz desde o ultimo quadro, use o valor novo como base.
        if previous == nil or current ~= previous then original[prop] = current end
        local value = amount
        if mode == "add" then
            value = math.clamp(original[prop] + amount, -5, 5)
        elseif mode == "min" then
            value = math.max(original[prop], amount)
        end
        if current == previous and goals[prop] == value then return end
        if current ~= value then
            lighting[prop] = value
            current = lighting[prop]
        end
        written[prop], goals[prop] = current, value
    end
    local function removeEffect()
        if not effect then return end
        local old = effect
        effect, amountApplied = nil, nil
        old:Destroy()
    end
    local function adjust()
        if lightControl.day then
            update("ClockTime","set",12)
            update("Brightness","min",2)
        else
            release("ClockTime")
            release("Brightness")
        end
        if lightControl.extra and lightControl.amount > 0 then
            local factor = lightControl.amount / 100
            update("ExposureCompensation","add",factor*1.75)
            if not effect or effect.Parent ~= lighting then
                removeEffect()
                effect = Instance.new("ColorCorrectionEffect")
                effect.Name = "LKZ_BrilhoLocal"
                effect.Enabled = true
                effect.Brightness = factor * 0.08
                effect.Parent = lighting
                amountApplied = factor
            elseif amountApplied ~= factor then
                effect.Brightness = factor * 0.08
                amountApplied = factor
            end
        else
            release("ExposureCompensation")
            removeEffect()
        end
    end
    function lightControl.stop()
        if connection then connection:Disconnect() connection = nil end
        for _, prop in ipairs({"ClockTime","Brightness","ExposureCompensation"}) do
            local ok, err = pcall(release, prop)
            if not ok then issue("luz", err) end
        end
        pcall(removeEffect)
        table.clear(original)
        table.clear(written)
        table.clear(goals)
    end
    local function sync()
        if destroyed or closed then lightControl.stop() return end
        local ok, err = pcall(adjust)
        if not ok then
            lightControl.stop()
            issue("luz",err)
            notify("Iluminacao local indisponivel. Consulte o console.")
        end
        return ok
    end
    function lightControl.refresh()
        if destroyed or closed or not ready then return end
        if not lightControl.day and not (lightControl.extra and lightControl.amount > 0) then
            lightControl.stop()
            return
        end
        lighting = game:GetService("Lighting")
        if sync() and not connection then
            connection = RunService.RenderStepped:Connect(sync)
        end
    end
    function lightControl.install(window)
        local tab = window:MakeTab({Name="Iluminação"})
        tab:AddSection({Name="ILUMINAÇÃO LOCAL"})
        local extra = tab:AddToggle({Name="Brilho extra", Default=false, Callback=function(on)
            lightControl.extra = on
            lightControl.refresh()
        end})
        tab:AddSlider({Name="Intensidade do brilho", Min=0, Max=100, Default=40,
            Increment=1, ValueName="%", Callback=function(amount)
                lightControl.amount = amount
                lightControl.refresh()
            end})
        local day = tab:AddToggle({Name="Sempre de dia", Default=false, Callback=function(on)
            lightControl.day = on
            lightControl.refresh()
        end})
        tab:AddButton({Name="Restaurar luz do jogo", Callback=function()
            extra:Set(false)
            day:Set(false)
        end})
        tab:AddParagraph("Como usar","Brilho extra clareia a cena sem mudar a hora. Sempre de dia fixa o meio-dia na sua tela. Combine os dois ou use os atalhos de cada opção.")
    end
end

function controller.Destroy()
    if destroyed then return end
    destroyed = true
    lightControl.stop()
    if aimBound then
        pcall(function() RunService:UnbindFromRenderStep(aimStepName) end)
        aimBound = false
    end
    resetAim()
    pcall(finishConfig)
    closed = true
    pcall(stopRapid)
    state.aim = false
    pcall(refreshESP)
    for _, c in ipairs(connections) do c:Disconnect() end
    table.clear(connections)
    removeCircle()
    pcall(function() OrionLib:Destroy() end)
    if env.OrionPCController == controller then writeShared("OrionPCController", nil) end
end

local aimInput
local function startPanel()
local Window = OrionLib:MakeWindow({
    Name = "LKZ PAINEL | PC",
    HidePremium = true, SaveConfig = false, IntroEnabled = false,
    CloseCallback = function() controller.Destroy() end
})
local Home = Window:MakeTab({Name = "Inicio"})
Home:AddGameInfo()
Home:AddParagraph("Jogo atual", "Nome e icone identificados pelos IDs do Roblox. Isso identifica a experiencia, mas nao analisa suas mecanicas ou garante compatibilidade.")
Home:AddParagraph("Compatibilidade", "Universal indica uso de personagens e camera padrao do Roblox. Funcoes de um jogo especifico precisam de integracao propria.")
local ESP = Window:MakeTab({Name = "ESP", Icon = "rbxassetid://4483345998", PremiumOnly = false})
ESP:AddSection({Name = "ESP | VISUAIS INDEPENDENTES"})
ESP:AddParagraph("Alcance", "Sem limite de studs imposto pelo painel. Depende dos personagens replicados pelo Roblox. Linhas e textos aparecem dentro da tela.")
ESP:AddToggle({Name = "Ativar ESP RGB", Default = false, Callback = setESP})
ESP:AddSlider({Name = "Opacidade geral do ESP", Min = 0, Max = 100, Default = 100,
    Increment = 1, ValueName = "%", Callback = setOpacity})
ESP:AddToggle({Name = "Identificar aliado e inimigo", Default = true,
    Callback = function(v) setESPOption("identify",v) end})
ESP:AddSlider({Name = "Velocidade RGB", Min = 1, Max = 100, Default = 20,
    Increment = 1, ValueName = "%", Callback = function(v) state.speed = v / 100 end})
ESP:AddSlider({Name = "Transparencia do preenchimento", Min = 0, Max = 100,
    Default = 45, Increment = 1, ValueName = "%", Callback = function(v)
        state.transparency = v / 100
        for _, h in pairs(highlights) do highlightOpacity(h) end
    end})
ESP:AddToggle({Name = "ESP Skeleton", Default = false, Callback = function(v) setESPOption("skeleton",v) end})
ESP:AddToggle({Name = "ESP Line", Default = false, Callback = function(v) setESPOption("tracer",v) end})
ESP:AddToggle({Name = "ESP Name", Default = false, Callback = function(v) setESPOption("names",v) end})
ESP:AddToggle({Name = "ESP Vida", Default = false, Callback = function(v) setESPOption("health",v) end})
ESP:AddToggle({Name = "ESP Distancia", Default = false, Callback = function(v) setESPOption("distance",v) end})
ESP:AddSection({Name = "ESP | PERSONALIZACAO"})
ESP:AddToggle({Name = "Ignorar aliados no ESP", Default = false, Callback = function(v) state.espTeam = v end})
ESP:AddToggle({Name = "RGB nos elementos ESP", Default = true, Callback = function(v) state.espRGB = v end})
ESP:AddSlider({Name = "Espessura das linhas ESP", Min = 1, Max = 5, Default = 2,
    Increment = 1, ValueName = "px", Callback = function(v) state.lineThickness = v end})
local Aim = Window:MakeTab({Name = "Aimbot", Icon = "rbxassetid://4483345998", PremiumOnly = false})
Aim:AddParagraph("Como usar", "Segure a tecla configurada (padrao: botao direito). Solte e segure de novo para trocar de alvo. Comece com forca de 35%.")
Aim:AddToggle({Name = "Ativar Aimbot", Default = false, Callback = function(v)
    state.aim = v and not destroyed
    if not state.aim then resetAim() end
    if state.aim and state.showFOV and not ensureCircle() then
        notify("Nao foi possivel criar o circulo FOV. Consulte o console.")
    end
    if circle then circle.Visible = state.aim and state.showFOV end
end})
aimInput = Aim:AddBind({Name = "Segurar para mirar", Default = "MouseButton2"})
Aim:AddToggle({Name = "Team check", Default = false, Callback = function(v) state.teamCheck = v end})
Aim:AddSlider({Name = "Distancia maxima", Min = 0, Max = 5000, Default = 0,
    Increment = 50, ValueName = "studs (0 = sem limite)", Callback = function(v) state.maxDistance = v end})
Aim:AddToggle({Name = "Mostrar circulo FOV", Default = true, Callback = function(v)
    state.showFOV = v
    if v and state.aim and not ensureCircle() then notify("Nao foi possivel criar o circulo FOV. Consulte o console.") end
    if circle then circle.Visible = v and state.aim end
end})
Aim:AddSlider({Name = "Raio do FOV", Min = 25, Max = 600, Default = 150,
    Increment = 1, ValueName = "px", Callback = function(v) state.radius = v end})
Aim:AddSlider({Name = "Forca da mira", Min = 1, Max = 100, Default = 35,
    Increment = 1, ValueName = "%", Callback = function(v) state.smooth = v / 100 end})
local Rapid = Window:MakeTab({Name = "Ataque TP"})
Rapid:AddParagraph("Experimental | Duelo de Facas", "Requer faca equipada e lancamento no clique direito. Guarda sua posicao, teleporta, aponta para a cabeca, pressiona e solta o clique direito e retorna logo apos soltar. Nao confirma abates; validacao e cooldown dependem do jogo.")
rapidToggle = Rapid:AddToggle({Name = "Ativar ataque TP", Default = false, Callback = function(v)
    rapid.enabled = v
    nextTrip = rapidClock
    if not v then finishTrip() end
end})
Rapid:AddToggle({Name = "Ignorar aliados no TP", Default = true, Callback = function(v) rapid.teamCheck = v end})
Rapid:AddSlider({Name = "Distancia do alvo", Min = 3, Max = 12, Default = 4, Increment = 1,
    ValueName = "studs", Callback = function(v) rapid.offset = v end})
Rapid:AddSlider({Name = "Duracao do clique direito", Min = 0, Max = 200, Default = 1, Increment = 1,
    ValueName = "ms", Callback = function(v) rapid.hold = v / 1000 end})
Rapid:AddSlider({Name = "Intervalo entre tentativas", Min = 250, Max = 3000, Default = 600, Increment = 50,
    ValueName = "ms", Callback = function(v) rapid.interval = v / 1000 end})
Rapid:AddParagraph("Atalho e interrupcao", "Configure o atalho abaixo do botao Ativar. Se salvo ligado, o modo volta ligado ao abrir o painel. Desligar ou encerrar o painel tenta soltar o clique e retornar. A duracao padrao e 1 ms, processada na proxima atualizacao do jogo; 0 ms tenta pressionar e soltar na mesma atualizacao.")
connect(RunService.Heartbeat, function(dt)
    local ok, err = pcall(rapidStep, dt)
    if not ok then
        stopRapid()
        if rapidToggle then rapidToggle:Set(false) end
        notify("Ataque TP interrompido: " .. tostring(err))
    end
end)
connect(Players.PlayerRemoving, function(player) lastAttacked[player] = nil end)
-- Interromper o ciclo ao sair nao e uma alteracao de preferencia.
connect(me.CharacterRemoving, function()
    stopRapid()
end)
connect(me.CharacterAdded, function()
    if not destroyed and rapidToggle then
        rapidToggle:Set(preferences["Ataque TP:Ativar ataque TP"] == true)
    end
end)

local ManualTP = Window:MakeTab({Name = "TP Jogadores"})
local manualOffset = 5
ManualTP:AddSection({Name = "TELEPORTE MANUAL"})
ManualTP:AddParagraph("Selecao inteligente", "Lista por distancia atual, do mais proximo ao mais distante. Selecione pelo nome e confirme. Nao segue jogadores nem executa ataques.")
ManualTP:AddSlider({Name = "Distancia atras do jogador", Min = 3, Max = 15, Default = 5,
    Increment = 1, ValueName = "studs", Callback = function(v) manualOffset = v end})
ManualTP:AddPlayerPicker({Callback = function(target)
    if destroyed or not target or target == me or target.Parent ~= Players then return end
    if rapid.enabled or trip then
        notify("Desative o Ataque TP antes de usar o teleporte manual.")
        return
    end
    local character, targetCharacter = me.Character, target.Character
    local ownRoot = character and character:FindFirstChild("HumanoidRootPart")
    local ownHum = character and character:FindFirstChildOfClass("Humanoid")
    local targetRoot = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
    local targetHum = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")
    if not ownRoot or not ownHum or ownHum.Health <= 0 or ownHum.SeatPart then
        notify("Seu personagem precisa estar disponivel e fora de um assento.")
        return
    end
    if not targetRoot or not targetHum or targetHum.Health <= 0 then
        notify("O personagem selecionado ainda nao esta carregado ou esta renascendo.")
        return
    end
    -- A posicao e calculada no clique, usando a orientacao atual do personagem.
    local forward = targetRoot.CFrame.LookVector
    forward = Vector3.new(forward.X,0,forward.Z)
    if forward.Magnitude < 0.001 then
        notify("Orientacao do personagem indisponivel.")
        return
    end
    forward = forward.Unit
    local destination = targetRoot.Position - forward * manualOffset
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character,targetCharacter}
    params.RespectCanCollide = true
    if Workspace:Raycast(targetRoot.Position, destination-targetRoot.Position,params) then
        notify("Posicao atras do jogador bloqueada. Teleporte cancelado.")
        return
    end
    -- Apenas altera o proprio personagem; nao envia cliques ou ataques.
    -- A experiencia pode recusar a movimentacao do cliente.
    local ok, err = pcall(function()
        ownRoot.CFrame = CFrame.lookAt(destination,destination+forward)
        ownRoot.AssemblyLinearVelocity = Vector3.zero
        ownRoot.AssemblyAngularVelocity = Vector3.zero
    end)
    if not ok then
        notify("Falha no teleporte: "..tostring(err))
    else
        notify("Teleporte solicitado para @"..target.Name..".")
    end
end})

local Settings = Window:MakeTab({Name = "Configuracoes", Icon = "rbxassetid://4483345998", PremiumOnly = false})
Settings:AddParagraph("PC", "O atalho da janela pode ser alterado em Aparencia (padrao: Insert). Clique no atalho e pressione uma tecla ou botao do mouse. Esc limpa. Para o botao esquerdo, clique outra vez no mesmo atalho.")
Settings:AddButton({Name = "Encerrar painel", Callback = controller.Destroy})
connect(Players.PlayerAdded, track)
connect(Players.PlayerRemoving, untrack)
connect(RunService.RenderStepped, function(dt)
    if destroyed or not ready then return end
    local camera = Workspace.CurrentCamera
    sampleFrame(dt)
    if state.espOpacity > 0 and anyESP() then
        local ok, err = pcall(updateESP,camera,dt)
        if not ok then issue("ESP",err) end
    end
    if circle or (state.aim and state.showFOV) then
        local ok, err = pcall(renderCircle,camera)
        if not ok then issue("FOV",err) end
    end
end)
connect(UIS.InputEnded, function(input)
    if aimInput:Matches(input) then resetAim() end
end)
connect(UIS.WindowFocusReleased, function()
    hasFocus = false
    resetAim()
end)
connect(UIS.WindowFocused, function() hasFocus = true end)
connect(me.CharacterRemoving, function()
    resetAim()
    lock.character, lock.camera = nil, nil
    sight.FilterDescendantsInstances = {}
end)
OrionLib:Init()
lightControl.install(Window)
ready = true
lightControl.refresh()
end
local initialized, initError = pcall(startPanel)
if not initialized then
    controller.Destroy()
    error("[LKZ 3.7][inicializacao] " .. tostring(initError),0)
end

-- Uma falha de registro da camera nao pode interromper a criacao das abas ou dos atalhos.
local function cameraStep(dt)
    if destroyed or not ready then return end
    local ok, err = pcall(aimFrame,dt,aimInput)
    if not ok then resetAim() issue("camera",err) end
end
local bound, reason = pcall(function()
    RunService:BindToRenderStep(aimStepName, Enum.RenderPriority.Camera.Value + 1, cameraStep)
end)
aimBound = bound
if not bound then
    issue("camera", "Usando RenderStepped. " .. tostring(reason))
    connect(RunService.RenderStepped,cameraStep)
end
print("[LKZ 3.7] Painel pronto.")
if dirty then saveNow() end
task.delay(1, retryProfile)
-- Tenta novamente quando uma gravacao anterior falhou ou ficou pendente.
task.spawn(function()
    while not closed do
        task.wait(5)
        retryProfile()
    end
end)
