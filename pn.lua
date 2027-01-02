-- LKZ Painel PC + MOBILE V5.1 BRUTO - funcoes inteligentes e atualizadas.
-- Use somente em experiencias em que esses recursos sao autorizados.
-- Opcional para pastas isoladas: cole o JSON de Aparencia > Exportar perfil
-- entre os delimitadores abaixo. Usado somente onde ainda nao existe perfil da conta.
-- Versao desta compilacao: mantenha este numero igual ao version.txt em cada publicacao.
local LKZ_BUILD_VERSION = "1.0.28"
local portableProfile = [====[
{"count":60,"revision":46,"schema":2,"values":{"ESP:Transparencia do preenchimento":45,"ESP:bind:Atalho: ESP Skeleton":"None","ESP:RGB nos elementos ESP":true,"ESP:bind:Atalho: Ativar ESP RGB":"None","ESP:ESP Distancia":false,"Aimbot:Forca da mira":50,"Ataque TP:Duracao do clique direito":1,"ESP:bind:Atalho: ESP Distancia":"None","Aparencia:bind:Atalho: Animação de abertura":"None","Aparencia:Cursor LKZ habilitado V2":true,"ESP:bind:Atalho: ESP Name":"None","Ataque TP:Distancia do alvo":4,"Iluminação:Intensidade do brilho":40,"Iluminação:bind:Atalho: Brilho extra":"None","ESP:Velocidade RGB":12,"Aparencia:Animação de abertura":true,"Ataque TP:Ignorar aliados no TP":true,"Aparencia:bind:Atalho: Animacao do fundo":"None","Ataque TP:bind:Atalho: Ignorar aliados no TP":"None","ESP:ESP Skeleton":true,"ESP:bind:Atalho: ESP Vida":"None","Aparencia:Poeira no fundo":true,"ESP:ESP Line":false,"Aimbot:Mostrar circulo FOV":false,"Aparencia:Velocidade da animacao":100,"Aimbot:Ativar Aimbot":true,"Iluminação:bind:Atalho: Sempre de dia":"None","Aimbot:bind:Segurar para mirar":"MouseButton2","Aimbot:bind:Atalho: Identificar aliado e inimigo":"None","ESP:Opacidade geral do ESP":100,"TP Jogadores:Distancia atras do jogador":5,"Ataque TP:Ativar ataque TP":false,"ESP:Ativar ESP RGB":true,"ESP:bind:Atalho: Ignorar aliados no ESP":"None","Aparencia:Escala do painel":100,"Aparencia:Usar mouse personalizado LKZ":true,"Iluminação:Brilho extra":false,"ESP:Espessura das linhas ESP":1,"Aimbot:Team check":true,"Aparencia:bind:Mostrar / ocultar janela":"Insert","Aimbot:bind:Atalho: Ativar Aimbot":"None","Ataque TP:Intervalo entre tentativas":600,"Aimbot:Distancia maxima":0,"Aparencia:Animacao do fundo":true,"Aparencia:bind:Atalho: Poeira no fundo":"None","Aparencia:Quantidade de particulas":24,"Aimbot:bind:Atalho: Mostrar circulo FOV":"None","ESP:ESP Name":true,"ESP:Identificar aliado e inimigo":true,"Aimbot:Raio do FOV":150,"Ataque TP:bind:Atalho: Ativar ataque TP":"None","Iluminação:Sempre de dia":false,"ESP:bind:Atalho: RGB nos elementos ESP":"None","ESP:Ignorar aliados no ESP":false,"Aparencia:bind:Atalho: Usar mouse personalizado LKZ":"None","Aimbot:bind:Atalho: Team check":"None","Aparencia:Tamanho do cursor LKZ V2":30,"ESP:bind:Atalho: ESP Line":"None","Aparencia:Tamanho do mouse LKZ":30,"ESP:ESP Vida":false}}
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
-- Alguns presets alteram varios toggles de uma vez sem disparar uma notificacao por item.
local suppressToggleNotify = false

local controlDescriptions = {
    ["Team check"] = "Universal: exclui aliados da mira usando Teams, TeamColor e atributos de time (Team, TeamId, Ally). Jogadores sem relacao continuam elegiveis.",
    ["Distancia maxima"] = "Universal: limita a distancia fisica dos alvos em studs. Zero desativa o limite.",
    ["Poeira no fundo"] = "Mostra pequenas faíscas vermelhas sobre as ondas do fundo.",
    ["Quantidade de particulas"] = "Escolha quantas faíscas aparecem no fundo do painel.",
    ["Ativar ESP RGB"] = "Universal: destaca outros personagens com cores RGB, inclusive atraves de paredes. Depende de personagens compativeis com Highlight.",
    ["ESP Skeleton"] = "Mostra as articulacoes e membros de rigs R6/R15.",
    ["ESP Caixa"] = "Contorno 2D inteligente ao redor do personagem, calculado pela cabeca e pelos pes. Funciona com qualquer rig e respeita a cor RGB.",
    ["ESP Visibilidade inteligente"] = "Faz raycast da camera ate o alvo: quem esta atras de parede fica esmaecido automaticamente, inclusive o preenchimento RGB.",
    ["ESP Line"] = "Linha da base da tela ate o personagem visivel na tela.",
    ["Identificar aliado e inimigo"] = "Exibe ALIADO para mesmo Team, TeamColor ou atributo de time, INIMIGO quando o time e diferente e INDEFINIDO quando o jogo nao informa relacao.",
    ["Opacidade geral do ESP"] = "0% oculta todo o ESP. 100% preserva o visual original, incluindo a transparencia do preenchimento. O painel e o FOV nao mudam.",
    ["ESP Name"] = "Mostra o nome acima do personagem.",
    ["ESP Vida"] = "Barra de vida e valor atual/maximo.",
    ["ESP Distancia"] = "Mostra a distancia em studs sem impor limite.",
    ["Ignorar aliados no ESP"] = "Oculta aliados quando a experiencia usa Teams do Roblox.",
    ["RGB nos elementos ESP"] = "Aplica a animacao RGB ao esqueleto, linhas e texto.",
    ["Espessura das linhas ESP"] = "Ajusta a espessura do esqueleto e do tracer.",
    ["Velocidade RGB"] = "Universal: controla a velocidade da troca de cores do ESP.",
    ["Transparencia do preenchimento"] = "Universal: 0% deixa o preenchimento solido; 100% deixa apenas o contorno.",
    ["Ativar Aimbot"] = "Ao segurar, a mira acompanha o alvo visivel escolhido pela prioridade ativa dentro do FOV e mantem o alvo ate perder a visao. O circulo FOV muda de cor: ciano ocioso, ambar procurando, verde travado e vermelho com alvo bloqueado. No MOBILE nao existe botao de mira: ao atirar (Tool, toque ou remoto de disparo) a mira gruda sozinha no alvo e renova a cada tiro.",
    ["Alvo: Centro do FOV"] = "Prioridade padrao: escolhe o alvo mais perto do centro do cursor (PC) ou do centro da tela (MOBILE).",
    ["Alvo: Mais proximo"] = "Prioridade por distancia fisica: escolhe o alvo mais perto de voce dentro do FOV.",
    ["Alvo: Menor vida"] = "Prioridade por vida: escolhe o alvo com menos HP dentro do FOV e usa a distancia ao centro como desempate.",
    ["Mira no corpo (peito)"] = "Move o ponto de mira da cabeca para o tronco (HumanoidRootPart). Util contra chapeus, acessorios e cabecas grandes.",
    ["Compensar movimento do alvo"] = "Adiciona antecedencia baseada na velocidade do alvo e na distancia, ajudando a acompanhar alvos correndo ou pulando.",
    ["Antecipacao do movimento"] = "Define a janela de previsao em milissegundos. A antecipacao e ajustada pela distancia e limitada para evitar saltos bruscos da mira.",
    ["Mostrar circulo FOV"] = "Universal: mostra a area de selecao da mira. Desenhado na interface do jogo.",
    ["Raio do FOV"] = "Universal: tamanho em pixels da area ao redor do mouse (ou do centro da tela no MOBILE) usada para selecionar alvos.",
    ["Forca da mira"] = "Universal: valores maiores orientam a camera mais rapidamente para o alvo.",
    ["Animacao do fundo"] = "Pausa ou retoma as ondas, as faíscas e os reflexos do painel.",
    ["Velocidade da animacao"] = "Controla a velocidade das ondas e dos reflexos do letreiro LKZ.",
    ["Escala do painel"] = "Ajusta o tamanho geral da interface. A escala automatica detecta a area util do Roblox e o controle manual funciona como ajuste fino.",
    ["Centralizar janela"] = "Painel: reposiciona a janela no centro da tela.",
    ["Salvar configuracoes agora"] = "Painel: grava as opcoes atuais no arquivo local do executor.",
    ["Encerrar painel"] = "Painel: remove a interface, os destaques e as conexoes ativas.",
    ["Fly indetectavel"] = "Voo suave por CFrame, sem BodyMover e sem alterar o estado do Humanoid. W/A/S/D voa, Espaco/E sobe, Ctrl/Q desce e Shift acelera. No MOBILE, use o joystick virtual, os botoes SUBIR/DESCER e TURBO.",
    ["Velocidade do fly"] = "Universal: velocidade do voo em studs/s, de 10 a 400. Valores baixos sao mais discretos para anti-cheats de velocidade.",
    ["Suavidade do voo"] = "Controla a inercia da aceleracao e da parada do voo. Mais suave evita mudancas bruscas de posicao.",
    ["Impulso com Shift"] = "Segurar Shift multiplica a velocidade do fly pelo Multiplicador do impulso (padrao 1,8x). No MOBILE, o botao TURBO faz o mesmo papel.",
    ["Multiplicador do impulso"] = "Fator aplicado a velocidade base quando o Impulso/TURBO esta ativo. 180% = 1,8x; maximo 400% = 4x.",
    ["Turbo do ghost"] = "Fator do TURBO/Shift no Ghost. 250% = 2,5x a velocidade base; maximo 500% = 5x.",
    ["TP All: ignorar aliados"] = "Exclui aliados (Teams, TeamColor e atributos de time) da lista do TP All. Inimigos e NPCs continuam sendo seguidos.",
    ["Preset: rajada total"] = "Liga todos os metodos de teleporte e a rajada, com o intervalo e a duracao atuais.",
    ["Preset: rajada rapida"] = "Usa apenas CFrame direto, PivotTo, Posicao direta e CFrame ancorado: maximo de deslocamento com minimo de objetos.",
    ["Preset: rajada suave"] = "Usa Tween, Velocidade, BodyPosition e MoveTo: deslocamento mais suave para jogos que bloqueiam CFrame direto.",
    ["Preencher municao agora"] = "Forca a leitura dos contadores e preenche imediatamente pente e reserva com os alvos calculados (capacidade e reserva infinita)."
}

local HttpService = game:GetService("HttpService")
local env = _G

if type(getgenv) == "function" then
    local ok, result = pcall(getgenv)
    if ok and type(result) == "table" then env = result end
end

-- Alguns executores expõem as APIs de arquivo somente em getgenv().
local fileRead = type(readfile)=="function" and readfile
    or (type(env.readfile)=="function" and env.readfile or nil)
local fileWrite = type(writefile)=="function" and writefile
    or (type(env.writefile)=="function" and env.writefile or nil)
local fileExists = type(isfile)=="function" and isfile
    or (type(env.isfile)=="function" and env.isfile or nil)

-- LKZ AUTO UPDATER: cada instancia assume um token; a instancia anterior encerra seu verificador.
local LKZ_UPDATE_SESSION = {}
env.LKZ_AutoUpdaterSession = LKZ_UPDATE_SESSION
local LKZ_VERSION_URL = "https://raw.githubusercontent.com/cristianeschnaider23-lab/lkz/refs/heads/main/version.txt"
local LKZ_SCRIPT_URL = "https://raw.githubusercontent.com/cristianeschnaider23-lab/lkz/refs/heads/main/pn.lua"
-- Segunda rota de leitura; ajuda quando uma borda/CDN ainda entrega uma cópia antiga.
local LKZ_ALT_VERSION_URL = "https://raw.githubusercontent.com/cristianeschnaider23-lab/lkz/main/version.txt"
local LKZ_ALT_SCRIPT_URL = "https://raw.githubusercontent.com/cristianeschnaider23-lab/lkz/main/pn.lua"
local LKZ_UPDATE_UI = function() end
local LKZ_SHOW_UPDATE_NOTICE = function() return nil end

local function writeShared(key, value)
    return pcall(function() env[key] = value end)
end

local servicePlayers = game:GetService("Players")

while not servicePlayers.LocalPlayer do
    servicePlayers:GetPropertyChangedSignal("LocalPlayer"):Wait()
end

local localGui = servicePlayers.LocalPlayer:WaitForChild("PlayerGui")
local reported = {}

-- Deteccao automatica de plataforma: celular/tablet (toque) ou PC (mouse/teclado).
local LKZ_INPUT_SERVICE = game:GetService("UserInputService")
local LKZ_IS_MOBILE = false
pcall(function()
    LKZ_IS_MOBILE = LKZ_INPUT_SERVICE.TouchEnabled == true
        and (LKZ_INPUT_SERVICE.KeyboardEnabled ~= true or LKZ_INPUT_SERVICE.MouseEnabled ~= true)
end)
local LKZ_DEVICE_LABEL = LKZ_IS_MOBILE and "MOBILE" or "PC"
pcall(function() env.LKZ_Device = LKZ_DEVICE_LABEL end)

local function issue(area, message)
    local now = os.clock()
    if reported[area] and now - reported[area] < 10 then return end
    reported[area] = now
    warn("[LKZ 4.0][" .. area .. "] " .. tostring(message))
end

-- Verificação de atualização no início da execução, antes de montar todas as abas.
-- Assim, uma publicação nova é aplicada sem esperar a inicialização completa do painel.
do
    local function bootstrapHttpGet(url)
        local nonce=HttpService:GenerateGUID(false)
        local separator=url:find("?",1,true) and "&" or "?"
        local requestUrl=url..separator.."lkz_nocache="..nonce.."&lkz_time="..tostring(os.time())
        local requestFunction=nil

        if type(env.request)=="function" then
            requestFunction=env.request
        elseif type(env.http_request)=="function" then
            requestFunction=env.http_request
        elseif type(env.syn)=="table" and type(env.syn.request)=="function" then
            requestFunction=env.syn.request
        elseif type(env.fluxus)=="table" and type(env.fluxus.request)=="function" then
            requestFunction=env.fluxus.request
        end

        if requestFunction then
            local requestOK,response=pcall(requestFunction,{
                Url=requestUrl,
                Method="GET",
                Headers={
                    ["Cache-Control"]="no-cache, no-store, max-age=0, must-revalidate",
                    ["Pragma"]="no-cache",
                    ["Expires"]="0"
                }
            })

            if requestOK then
                if type(response)=="table" and type(response.Body)=="string"
                    and response.Body~="" then
                    local statusCode=tonumber(response.StatusCode)
                    if not statusCode or (statusCode>=200 and statusCode<300) then
                        return response.Body
                    end
                elseif type(response)=="string" and response~="" then
                    return response
                end
            end
        end

        local ok,result=pcall(function()
            return game:HttpGet(requestUrl)
        end)

        if ok and type(result)=="string" and result~="" then
            return result
        end
    end

    local function cleanVersion(value)
        return tostring(value or ""):gsub("^%s+",""):gsub("%s+$","")
    end

    local function validVersion(value)
        return type(value)=="string" and #value<=32
            and value:match("^%d+%.%d+%.%d+$")~=nil
    end

    local function newerVersion(candidate,current)
        local function parts(value)
            local a,b,c=value:match("^(%d+)%.(%d+)%.(%d+)$")
            return {tonumber(a),tonumber(b),tonumber(c)}
        end
        local a,b=parts(candidate),parts(current)
        if not a[1] or not b[1] then return false end
        for i=1,3 do
            if a[i]~=b[i] then return a[i]>b[i] end
        end
        return false
    end

    local endpoints={
        {version=LKZ_VERSION_URL,script=LKZ_SCRIPT_URL},
        {version=LKZ_ALT_VERSION_URL,script=LKZ_ALT_SCRIPT_URL}
    }
    local latestVersion,scriptUrl=nil,nil

    for _,endpoint in ipairs(endpoints) do
        local raw=bootstrapHttpGet(endpoint.version)
        local candidate=cleanVersion(raw)
        if validVersion(candidate)
            and (not latestVersion or newerVersion(candidate,latestVersion)) then
            latestVersion=candidate
            scriptUrl=endpoint.script
        end
    end

    if latestVersion and newerVersion(latestVersion,LKZ_BUILD_VERSION) then
        local source=bootstrapHttpGet(scriptUrl)
        local candidateVersion=type(source)=="string"
            and source:match('local%s+LKZ_BUILD_VERSION%s*=%s*"([^"]+)"')
            or nil

        if candidateVersion~=latestVersion then
            local fallbackUrl=scriptUrl==LKZ_SCRIPT_URL and LKZ_ALT_SCRIPT_URL or LKZ_SCRIPT_URL
            source=bootstrapHttpGet(fallbackUrl)
            candidateVersion=type(source)=="string"
                and source:match('local%s+LKZ_BUILD_VERSION%s*=%s*"([^"]+)"')
                or nil
        end

        if type(source)=="string" and #source<=600000
            and source:find("-- LKZ Painel PC",1,true)
            and candidateVersion==latestVersion
            and type(loadstring)=="function" then
            local compileOK,compiled=pcall(loadstring,source)
            if compileOK and type(compiled)=="function" then
                local runOK,runError=pcall(compiled)
                if runOK and env.LKZ_AutoUpdaterSession~=LKZ_UPDATE_SESSION then
                    return
                elseif not runOK then
                    warn("[LKZ Atualizador] Atualização inicial não iniciou: "..tostring(runError))
                end
            end
        end
    end
end

-- Encerra a instancia anterior antes de carregar os dados.
local previous = env.OrionPCController

if type(previous) == "table" and type(previous.Destroy) == "function" then
    local ok, err = pcall(previous.Destroy)
    if not ok then warn("[LKZ Config] Instancia anterior: " .. tostring(err)) end
end

-- Perfil persistente por conta Roblox. O UserId separa contas, mas o jogo
-- (GameId/PlaceId) e o servidor nunca entram no caminho do arquivo.
local accountId = tostring(servicePlayers.LocalPlayer.UserId)

local paths = {
    "LKZ_User_" .. accountId .. "_Global_v4.json",
    "LKZ_User_" .. accountId .. "_Global_v4.backup.json"
}

-- Arquivos globais antigos: apenas a primeira conta que os reivindicar recebe a migracao.
local oldPaths = {
    "LKZ_Global_v4.json",
    "LKZ_Global_v4.backup.json",
    "LKZ_PC_Config_v2.json",
    "LKZ_PC_Config_v2.backup.json",
    "LKZ/LKZ_PC_Config_v2.json",
    "LKZ/LKZ_PC_Config_v2.backup.json"
}

local migrationPath = "LKZ_Profile_v4_Migration.json"
local cacheKey = "LKZ_Global_Preferences_v4_" .. accountId
local preferences, revision, edits = {}, 0, {}
local ready, dirty, closed, scheduled = false, false, false, false
local saving, importing, queued = false, false, false
local configSetters = {}
local status, badge, tone = "Verificando perfil da conta...", "Lendo", "wait"
local statusChanged = function() end

local function setStatus(message, tag, kind)
    status, badge, tone = message, tag or "Pendente", kind or "wait"
    pcall(statusChanged, status, badge, tone)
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

    return true, count
end

local function validRecord(record)
    if type(record) ~= "table" or record.schema ~= 2 then return false end
    local n = record.revision

    if type(n) ~= "number" or n < 0 or n >= 1e12 or n%1 ~= 0 then return false end

    local ok, count = validValues(record.values)
    return ok and count > 0 and (record.count == nil or record.count == count)
end

local function sameValues(a,b)
    for k,v in pairs(a) do
        if b[k] ~= v then return false end
    end

    for k in pairs(b) do
        if a[k] == nil then return false end
    end

    return true
end

local function decode(raw)
    if type(raw) ~= "string" or #raw > 200000 then return nil end
    if raw:sub(1,3) == "\239\187\191" then raw = raw:sub(4) end

    raw = raw:gsub("^%s+",""):gsub("%s+$","")
    if raw == "" then return nil end

    local ok, result = pcall(function()
        return HttpService:JSONDecode(raw)
    end)

    if ok then return result end
end

local function readJSON(path)
    if type(fileRead) ~= "function" then return nil, "unavailable" end

    local ok, raw = pcall(fileRead, path)

    if ok and type(raw) == "string" and raw ~= "" then
        local record = decode(raw)
        if record then return record, "read" end
        return nil, "broken"
    end

    if type(fileExists) == "function" then
        local checked, exists = pcall(fileExists, path)
        if not checked or exists then return nil, "blocked" end
    elseif ok and raw == "" then
        return nil, "broken"
    end

    return nil, "missing"
end

local function newest(files)
    local best, source
    local broken, blocked, matching = false, false, 0

    for _,path in ipairs(files) do
        local record, result = readJSON(path)

        if validRecord(record) then
            if not best or record.revision > best.revision then
                best, source, matching = record, path, 1
            elseif record.revision == best.revision and sameValues(record.values,best.values) then
                matching = matching+1
            end
        elseif result == "blocked" then
            blocked = true
        elseif result == "read" or result == "broken" then
            broken = true
        end
    end

    return best, source, blocked or (broken and not best), matching < #files
end

local function migrationOwner()
    if type(fileRead) ~= "function" then return nil, false end

    local ok, raw = pcall(fileRead, migrationPath)

    if ok and type(raw) == "string" and raw ~= "" then
        local marker = decode(raw)

        if type(marker) == "table" and marker.schema == 1 and type(marker.owner) == "string" then
            return marker.owner, true
        end

        return nil, false
    end

    if type(fileExists) == "function" then
        local checked, exists = pcall(fileExists, migrationPath)
        if checked and not exists then return nil, true end
    end

    return nil, false
end

local function claimLegacyProfile()
    local owner, readable = migrationOwner()
    if not readable or (owner ~= nil and owner ~= accountId) then return nil end

    local best, source, uncertain = newest(oldPaths)
    if not best or uncertain then return nil end

    if owner == nil then
        if type(fileWrite) ~= "function" then return nil end

        local payload = HttpService:JSONEncode({schema = 1, owner = accountId})
        local wrote = pcall(fileWrite, migrationPath, payload)
        local confirmed = migrationOwner()

        if not wrote or confirmed ~= accountId then return nil end
    end

    return best, source
end

local function localProfile()
    local best, source, uncertain, repair = newest(paths)
    if best or uncertain then return best, source, uncertain, repair end

    -- Migra o perfil global antigo uma unica vez e o associa a um UserId.
    -- Contas seguintes comecam com seu proprio perfil, sem herdar ajustes alheios.
    best, source = claimLegacyProfile()
    if best then return best, "migrado: " .. tostring(source), false, true end

    local legacy = readJSON("LKZ_PC_Config_v1.json")
    local owner, readable = migrationOwner()

    if readable and (owner == nil or owner == accountId) and validValues(legacy) and next(legacy) then
        if owner == nil and type(fileWrite) == "function" then
            local payload = HttpService:JSONEncode({schema = 1, owner = accountId})
            local wrote = pcall(fileWrite, migrationPath, payload)
            local confirmed = migrationOwner()

            if wrote and confirmed == accountId then
                return {schema = 2, revision = 0, values = legacy}, "V1 migrado", false, true
            end
        elseif owner == accountId then
            return {schema = 2, revision = 0, values = legacy}, "V1 migrado", false, true
        end
    end

    local seed = decode(portableProfile)
    if validRecord(seed) then return seed, "perfil incorporado", false, true end

    return nil,nil,false,false
end

local selected, origin, uncertain, repair = localProfile()

if selected then
    preferences, revision = table.clone(selected.values), selected.revision
    dirty = repair
end

-- Se uma escrita falhou, preservar somente as opcoes que o usuario realmente modificou.
local cached = env[cacheKey]

if validRecord(cached) then
    if not selected then
        preferences, revision = table.clone(cached.values), cached.revision
        origin, dirty = "memoria", true
    end

    if cached.dirty and validValues(cached.edits) and next(cached.edits) then
        for k,v in pairs(cached.edits) do
            preferences[k], edits[k] = v, v
        end

        revision = math.max(revision+1,cached.revision)
        dirty = true
    end
end

-- Aplica o novo preset uma unica vez tambem em instalacoes que ja tinham perfil.
-- Depois da migracao, as alteracoes feitas pelo usuario continuam sendo salvas normalmente.
local presetMarker = "LKZ:PresetPadrao_2026_12_19_aplicado"

if preferences[presetMarker] ~= true then
    local preset = decode(portableProfile)

    if preset and validRecord(preset) then
        for key, value in pairs(preset.values) do
            preferences[key] = value
        end

        preferences[presetMarker] = true
        revision = revision + 1
        dirty = true
        edits = {}

        writeShared(cacheKey,{
            schema=2,
            revision=revision,
            values=table.clone(preferences),
            dirty=true,
            edits={}
        })
    end
end

local function report()
    if type(fileRead) ~= "function" or type(fileWrite) ~= "function" then
        setStatus("ARMAZENAMENTO LOCAL INDISPONÍVEL | Exporte seu perfil para guardar os ajustes.","Exportar","error")
    elseif uncertain then
        setStatus("LEITURA PENDENTE | Arquivo protegido. Vou tentar novamente.","Verificar","error")
    elseif dirty then
        setStatus("PENDENTE | Confirmando o perfil desta conta no armazenamento local.")
    elseif selected then
        setStatus("CONTA CARREGADA | Revisão "..revision.." | "..origin,"Conta #"..revision,"ok")
    else
        setStatus("Perfil novo nesta pasta. O primeiro ajuste será salvo automaticamente.","Novo","idle")
    end
end

report()

local function updateCache()
    writeShared(cacheKey,{
        schema=2,
        revision=revision,
        values=table.clone(preferences),
        dirty=dirty,
        edits=table.clone(edits)
    })
end

local function snapshot()
    local ok, count = validValues(preferences)
    assert(ok and count > 0, "Perfil invalido")

    return {
        schema=2,
        revision=revision,
        values=table.clone(preferences),
        count=count
    }
end

local function exportConfig()
    return HttpService:JSONEncode(snapshot())
end

local function applyValues(values,preserveEdits)
    importing=true
    local applied=0

    for key,value in pairs(values) do
        local setter=configSetters[key]

        if setter and type(value)==type(preferences[key]) and (not preserveEdits or edits[key]==nil) then
            local ok,accepted=pcall(setter,value)
            if ok and accepted~=false then applied=applied+1 end
        end
    end

    importing=false
    return applied
end

local function recover(record, source)
    if not record then return end
    if selected and record.revision <= selected.revision then return end

    local pending = next(edits) ~= nil
    applyValues(record.values,true)

    selected,origin = record,source
    revision = math.max(revision,record.revision+(pending and 1 or 0))
    dirty = pending or source ~= paths[1]

    updateCache()
end

local function writeVerified(path, payload, expected)
    local ok = pcall(fileWrite,path,payload)
    if not ok then return false end

    local result = readJSON(path)

    return validRecord(result)
        and result.revision==expected.revision
        and sameValues(result.values,expected.values)
end

local function commit()
    local disk,source,blocked = newest(paths)

    if not disk and not selected and not blocked then
        disk,source,blocked=localProfile()
    end

    uncertain=blocked

    if blocked then
        setStatus("LEITURA FALHOU | Arquivo protegido. Exporte o perfil se o aviso continuar.","Verificar","error")
        return false
    end

    recover(disk,source)

    local data=snapshot()
    local payload=HttpService:JSONEncode(data)

    assert(#payload<=200000 and validRecord(data),"Perfil invalido")

    -- A melhor copia permanece intacta ate validar a outra, inclusive os valores false e zero.
    local first=source==paths[2] and paths[1] or paths[2]
    local second=first==paths[1] and paths[2] or paths[1]

    local a=writeVerified(first,payload,data)
    local b=false

    if a or not disk or (source~=paths[1] and source~=paths[2]) then
        b=writeVerified(second,payload,data)
    end

    if not a and not b then
        setStatus("FALHA AO SALVAR | Não foi possível confirmar o arquivo local. Exporte seu perfil.","Exportar","error")
        return false
    end

    selected,origin,repair=data,b and second or first,not (a and b)
    dirty=revision~=data.revision

    if dirty then
        queued=true
        setStatus("PENDENTE | Salvando mudanças mais recentes.")
    else
        edits={}
        local detail=repair and "1 cópia confirmada. Backup pendente." or "2 cópias confirmadas."
        setStatus("CONTA SALVA | Revisão "..revision.." | "..detail,"Salvo #"..revision,"ok")
    end

    return true
end

local function saveNow(force)
    if closed or importing or not ready then return false end
    if saving then queued=true return false end
    if not dirty and not force then return true end

    if type(fileWrite)=="function" and type(fileRead)~="function" then
        local data=snapshot()
        local payload=HttpService:JSONEncode(data)
        local wrote=false

        for _,path in ipairs(paths) do
            local ok=pcall(fileWrite,path,payload)
            if ok then
                wrote=true
                break
            end
        end

        if wrote then
            selected,origin=data,paths[1]
            dirty=false
            edits={}
            setStatus("CONTA SALVA | Escrita concluída, verificação de leitura indisponível.","Salvo","ok")
            updateCache()
            return true
        end

        updateCache()
        report()
        return false
    elseif type(fileRead)~="function" or type(fileWrite)~="function" then
        updateCache()
        report()
        return false
    end

    saving=true
    local done, rounds=false,0

    repeat
        queued=false
        rounds=rounds+1

        local ok, success=pcall(commit)

        if not ok then
            issue("perfil",success)
            setStatus("FALHA AO SALVAR | Nova tentativa automática em andamento.","Pendente","error")
        end

        if not ok or not success then
            dirty=true
            break
        end

        done=not dirty
    until not queued or not dirty or rounds>=3

    saving=false
    updateCache()

    return done and not dirty
end

-- Historico local dos ajustes feitos no painel. Um arrasto ocupa uma unica posicao.
local history, undoing = {}, false

local function noteChange(key, before, value, gesture)
    if undoing or before==nil or before==value or not ready or importing or closed then return end

    local last=history[#history]

    if gesture and last and last.gesture==gesture and last.key==key then
        last.after=value
        if last.before==value then table.remove(history) end
        return
    end

    if #history>=30 then table.remove(history,1) end
    history[#history+1]={key=key,before=before,after=value,gesture=gesture}
end

local function undoChange()
    local message="Nenhum ajuste para desfazer."

    while #history>0 do
        local change=table.remove(history)
        local setter=configSetters[change.key]

        if setter and preferences[change.key]==change.after then
            undoing=true
            local ok,accepted=pcall(setter,change.before)
            undoing=false

            if ok and accepted~=false then
                message="Desfeito • "..change.key:gsub(":bind:"," / "):gsub(":"," / ")
            else
                message="Não foi possível desfazer esse ajuste."
            end

            break
        end
    end

    OrionLib:MakeNotification({Content=message,Time=2})
end

local function remember(key, value, deferWrite, gesture)
    if closed or preferences[key] == value then return end

    noteChange(key,preferences[key],value,gesture)
    preferences[key]=value

    if not ready or importing then return end

    edits[key]=value
    revision=revision+1
    dirty=true
    updateCache()

    if not deferWrite then
        -- O estado ja foi aplicado. Confirmar no disco ainda neste evento.
        saveNow()
    elseif not scheduled then
        -- Durante arrastos evita gravar por quadro. A soltura sempre descarrega a fila.
        scheduled=true
        setStatus("PENDENTE | Ajustando valor. Salvo ao soltar a barra.")

        task.delay(0.2,function()
            scheduled=false
            if not closed and dirty then saveNow() end
        end)
    end
end

local function flushProfile()
    if not ready then
        updateCache()
        return false
    end

    if closed then return not dirty end
    if dirty then
        local ok,result=pcall(saveNow,true)
        if not ok then
            issue("perfil",result)
            updateCache()
            return false
        end
        return result==true
    end

    return true
end

local function finishConfig()
    if closed then return not dirty end

    -- Última gravação síncrona antes de destruir a interface e as conexões.
    local ok,result=pcall(flushProfile)
    if not ok then
        issue("perfil ao fechar",result)
        updateCache()
    end

    -- Mantém a cópia em memória mesmo se o armazenamento do executor falhar.
    if dirty then updateCache() end
    closed=true
    return ok and result~=false
end

local function importConfig(raw)
    local record = decode(raw)

    if not validRecord(record) then
        return false, "Perfil LKZ invalido."
    end

    local applied = applyValues(record.values, false)
    if applied == 0 then return false, "Nenhum ajuste reconhecido." end

    table.clear(history)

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

    if dirty or repair then
        saveNow(repair)
        return
    end

    if not selected then
        local record,source,blocked,mirror=localProfile()
        uncertain=blocked

        if record then
            recover(record,source)
            repair=mirror

            if dirty or repair then saveNow(true) end
        end

        report()
    end
end

do
    local Players = game:GetService("Players")
    local UIS = game:GetService("UserInputService")
    local player = Players.LocalPlayer
    local root, window, content, navigation
    local r6PreviewFrame = nil
    local r6PreviewRefreshVisibility = function() end
    local r6PreviewUpdatePosition = function() end
    local selectedTabName = nil
    local listeners, tabs = {}, {}
    local activePage, activePageIndex = nil, nil
    local pageScaleLookup = {}
    local pageTweens = {}
    local tabScrollTween = nil
    local animationEnabled, animationSpeed = true, 1
    local dustEnabled, dustAmount = true, 24
    local bindingCapture = nil
    local notice

    -- Estado do painel e ponteiro: cursor personalizado removido permanentemente.
    local panelShown = false
    local panelTargetVisible = false
    local panelMouseSnapshot = nil
    local panelTween = nil
    local panelRenderStepName = "LKZ_PanelMouseUnlock_" .. accountId
    local panelRenderBound = false
    local cursorGui, cursorImage, cursorScale = nil, nil, nil
    local originalMouseIconEnabled = nil
    local panelMouseGuardUntil = 0

    -- Forca o ponteiro nativo visivel e livre. Usado com o painel aberto e tambem
    -- logo depois de fechar, para o jogo nao "engolir" o mouse de novo.
    local function enforcePanelPointer()
        pcall(function()
            if UIS.MouseBehavior ~= Enum.MouseBehavior.Default then
                UIS.MouseBehavior = Enum.MouseBehavior.Default
            end
        end)

        pcall(function()
            if not UIS.MouseIconEnabled then
                UIS.MouseIconEnabled = true
            end
        end)
    end

    local function refreshCustomCursor()
        -- Não há arte/overlay de cursor LKZ. O painel usa sempre o ponteiro nativo.
        if cursorGui and cursorGui.Enabled then
            pcall(function() cursorGui.Enabled = false end)
        end

        if panelShown then
            enforcePanelPointer()
        end
    end

    local function stopCustomCursor()
        if cursorGui then
            pcall(function() cursorGui:Destroy() end)
            cursorGui = nil
        end

        cursorImage, cursorScale = nil, nil
        originalMouseIconEnabled = nil

        if panelShown then
            pcall(function()
                UIS.MouseIconEnabled = true
            end)
        end
    end

    local function on(signal, fn)
        local c = signal:Connect(fn)
        table.insert(listeners, c)
        return c
    end

    local function make(class, properties, parent)
        local instance = Instance.new(class)

        for k, v in pairs(properties) do
            instance[k] = v
        end

        instance.Parent = parent
        return instance
    end

    local function round(object, radius)
        make("UICorner", {CornerRadius = UDim.new(0, radius or 6)}, object)
    end

    local function text(parent, value, size)
        return make("TextLabel", {
            BackgroundTransparency = 1,
            Text = value,
            TextColor3 = Color3.new(1,1,1),
            Font = Enum.Font.GothamMedium,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            Size = size or UDim2.new(1,-16,1,0),
            Position = UDim2.fromOffset(8,0)
        }, parent)
    end

    -- Elementos vetoriais do painel. Todas as medidas usam a mesma escala da janela.
    local rgb, px, center = Color3.fromRGB, UDim2.fromOffset, Vector2.new(.5,.5)
    local white, ruby = rgb(255,255,255), rgb(255,31,57)

    local function tint(parent,angle,colors,opacity)
        local args={Rotation=angle}

        if colors then
            local keys={}

            for i,k in ipairs(colors) do
                keys[i]=ColorSequenceKeypoint.new(k[1],rgb(k[2],k[3],k[4]))
            end

            args.Color=ColorSequence.new(keys)
        end

        if opacity then
            local keys={}

            for i,k in ipairs(opacity) do
                keys[i]=NumberSequenceKeypoint.new(k[1],k[2])
            end

            args.Transparency=NumberSequence.new(keys)
        end

        return make("UIGradient",args,parent)
    end

    local function edge(parent,color,alpha,width)
        return make("UIStroke",{
            ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
            Color=color,
            Thickness=width or 1,
            Transparency=alpha or 0
        },parent)
    end

    local function slab(parent,name,x,y,w,h,color,alpha,z,radius)
        local f=make("Frame",{
            Name=name,
            Size=px(w,h),
            Position=px(x,y),
            BorderSizePixel=0,
            BackgroundColor3=color,
            BackgroundTransparency=alpha,
            Active=false,
            ZIndex=z or 1
        },parent)

        if radius then round(f,radius) end
        return f
    end

    local function captionAt(parent,value,x,y,w,h,size,bold,color)
        local label=text(parent,value,px(w,h))
        label.Position=px(x,y)
        label.TextSize=size
        label.Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
        label.TextColor3=color or white
        label.ZIndex=4
        return label
    end

    local function stroke(parent,x1,y1,x2,y2,width,color)
        local dx,dy=x2-x1,y2-y1

        local line=slab(
            parent,
            "Line",
            (x1+x2)/2,
            (y1+y2)/2,
            math.sqrt(dx*dx+dy*dy)+.7,
            width,
            color,
            0,
            1
        )

        line.AnchorPoint=center
        line.Rotation=math.deg(math.atan2(dy,dx))
        return line
    end

    local function symbol(parent,kind,x,y,color)
        local icon=slab(parent,"Icon",x,y,18,18,white,1,4)

        local function line(a,b,c,d,w)
            stroke(icon,a,b,c,d,w or 1.6,color)
        end

        local function dot(a,b,d,ring)
            local o=slab(icon,"Disc",a,b,d,d,color,ring and 1 or 0,1,d)
            o.AnchorPoint=center

            if ring then edge(o,color,0,1.5) end
        end

        if kind=="Inicio" then
            line(1,8,9,1)
            line(9,1,17,8)
            line(3,7,3,16)
            line(15,7,15,16)
            line(3,16,7,16)
            line(11,16,15,16)
            line(7,16,7,11)
            line(11,16,11,11)
            line(7,11,11,11)

        elseif kind=="ESP" then
            for _,s in ipairs({-1,1}) do
                line(0,9,4,9+s*4)
                line(4,9+s*4,9,9+s*5)
                line(9,9+s*5,14,9+s*4)
                line(14,9+s*4,18,9)
            end

            dot(9,9,5)

        elseif kind=="Aimbot" then
            dot(9,9,13,true)
            dot(9,9,3)
            line(9,0,9,5)
            line(9,13,9,18)
            line(0,9,5,9)
            line(13,9,18,9)

        elseif kind=="TP Jogadores" then
            dot(7,5,6,true)
            line(1,16,2,13)
            line(2,13,5,11)
            line(5,11,9,11)
            line(9,11,12,13)
            line(12,13,13,16)
            line(13,3,15,5)
            line(15,5,13,8)
            line(14,11,17,14)
            line(17,14,17,16)

        elseif kind=="Configuracoes" then
            for i,a in ipairs({6,12,7}) do
                local b=i*6-3
                line(1,b,a-2,b)
                line(a+2,b,17,b)
                dot(a,b,4,true)
            end

        elseif kind=="Aparencia" then
            line(1,6,9,1)
            line(9,1,17,6)
            line(1,6,9,11)
            line(9,11,17,6)
            line(1,11,9,16)
            line(9,16,17,11)

        elseif kind=="Iluminação" then
            dot(9,9,8,true)

            for i=1,8 do
                local a=i*math.pi/4
                local u,v=math.cos(a),math.sin(a)
                line(9+u*7,9+v*7,9+u*9,9+v*9)
            end

        elseif kind=="Find" then
            dot(7,7,10,true)
            line(11,11,16,16)

        elseif kind=="Outros" then
            dot(5,5,3,true)
            dot(13,5,3,true)
            dot(5,13,3,true)
            dot(13,13,3,true)

        elseif kind=="Undo" then
            line(2,7,7,2)
            line(2,7,7,12)
            line(2,7,12,7)
            line(12,7,15,9)
            line(15,9,16,14)

        elseif kind=="Close" then
            line(4,4,14,14,2)
            line(4,14,14,4,2)

        elseif kind=="Info" then
            dot(9,9,15,true)
            dot(9,5,2)
            line(9,9,9,13,2)

        elseif kind=="Check" then
            line(2,3,9,1)
            line(9,1,16,3)
            line(2,3,3,12)
            line(16,3,15,12)
            line(3,12,9,17)
            line(15,12,9,17)
            line(6,9,8,11)
            line(8,11,12,7)
        end

        return icon
    end

    local soft={{0,1},{.22,.78},{.5,0},{.78,.78},{1,1}}

    local function wordmark(parent)
        local face

        pcall(function()
            local base=Font.fromEnum(Enum.Font.GothamBlack)
            face=Font.new(base.Family,base.Weight,Enum.FontStyle.Italic)
        end)

        local function letters(name,y,z,color)
            local g=captionAt(parent,"LKZ",8,y,92,48,37,true,color)
            g.TextXAlignment=Enum.TextXAlignment.Center
            g.Name=name
            g.ZIndex=z

            pcall(function()
                g.Font=Enum.Font.GothamBlack
            end)

            if face then
                pcall(function()
                    g.FontFace=face
                end)
            end

            return g
        end

        local halo=letters("Halo",9,1,ruby)
        halo.TextTransparency=.5

        local bloom=make("UIStroke",{
            Thickness=4.5,
            Color=ruby,
            Transparency=.88
        },halo)

        letters("Shadow",10,2,rgb(99,2,15))

        local metal=letters("Crimson",8,3,white)

        tint(metal,87,{
            {0,149,0,21},
            {.17,255,72,75},
            {.22,255,202,179},
            {.33,255,87,81},
            {.48,255,32,45},
            {.51,158,0,24},
            {.69,229,4,37},
            {.79,255,90,75},
            {1,127,0,21}
        })

        make("UIStroke",{
            Color=rgb(255,96,86),
            Thickness=.75,
            Transparency=.22
        },metal)

        local glint=letters("Specular",8,4,rgb(255,248,225))

        local scan=tint(glint,19,nil,{
            {0,1},
            {.32,1},
            {.45,.7},
            {.5,.02},
            {.535,.3},
            {.66,1},
            {1,1}
        })

        for i=0,1 do
            local l=stroke(parent,101+i*5,41,107+i*5,23,2,ruby)
            l.BackgroundTransparency=i*.5
        end

        local mobileTag = LKZ_IS_MOBILE == true
        captionAt(parent,"PAINEL",mobileTag and 112 or 121,19,68,26,mobileTag and 14 or 15,true,rgb(255,241,240))

        local tagWidth = mobileTag and 44 or 28
        local tag=slab(parent,"Platform",mobileTag and 176 or 188,22,tagWidth,20,rgb(118,12,29),.44,3,5)
        edge(tag,rgb(255,79,88),.52)

        local name=captionAt(tag,LKZ_DEVICE_LABEL,0,0,tagWidth,20,mobileTag and 9 or 11,true,rgb(255,148,147))
        name.TextXAlignment=Enum.TextXAlignment.Center

        return function(t)
            bloom.Transparency=.87+.045*math.cos(2.4*t)
            scan.Offset=Vector2.new(-1+2*math.min(1,((t+.12)%4.8)/1.18),0)
        end
    end

    -- Cada fita tem um corte transversal de luz fixo. Os trechos compartilham as pontas
    -- da curva, mantendo o reflexo e os filamentos juntos quando a onda muda de forma.
    local function flow(layer,base,rim,shine,runner)
        local sin,cos=math.sin,math.cos

        -- Usar escala evita arredondar os movimentos lentos ao pixel no UDim.Offset.
        local function point(x,y)
            return UDim2.fromScale(x/664,y/436)
        end

        local draws={}

        local plume={
            {0,1},
            {.15,.97},
            {.34,.83},
            {.45,.6},
            {.485,.35},
            {.497,.05},
            {.51,.2},
            {.54,.54},
            {.6,.75},
            {.72,.91},
            {1,1}
        }

        local thread={
            {0,1},
            {.28,1},
            {.31,.54},
            {.345,1},
            {.45,1},
            {.49,.4},
            {.52,.06},
            {.565,1},
            {.74,1},
            {.78,.69},
            {.81,1},
            {1,1}
        }

        local scarlet={
            {0,125,0,22},
            {.36,247,0,29},
            {.47,255,26,37},
            {.5,255,174,128},
            {.531,255,41,42},
            {.69,228,1,26},
            {1,95,0,19}
        }

        local function path(u,t,k)
            if k==0 then
                return 82+38*sin(u*5.5+t*.59)+14*cos(u*9-t*.8)
            end

            local a=374+27*sin(6.4*u-t*.86)+10*sin(10*u+t*.68)-64*u^5-25*(1-u)^6
            local b=373+28*cos(5.1*u+t*.75)+11*sin(9*u-t*.59)-45*u^4-33*(1-u)^6

            if k==1 then return a end
            if k==2 then return b end
            if k==3 then return a-10-11*sin(8*u-t*.91) end
            if k==4 then return b+8+9*cos(8*u+t*.73) end

            return a*.52+b*.48+22*cos(u*5-t*1.13)
        end

        local function ribbon(k,n,thick,alpha,z)
            local cells={}
            local dx=674/n

            for j=1,n do
                local part=slab(layer,"Arc"..k,0,0,dx,thick,white,alpha,z)
                part.AnchorPoint=center
                tint(part,90,scarlet,thick>=22 and plume or thread)
                cells[j]=part
            end

            draws[#draws+1]=function(t)
                local y=path(0,t,k)

                for j,part in ipairs(cells) do
                    local v=path(j/n,t,k)
                    local dy=v-y

                    part.Position=point(-5+(j-.5)*dx,(v+y)/2)
                    part.Size=point(math.sqrt(dx*dx+dy*dy)+.26,thick)
                    part.Rotation=math.deg(math.atan2(dy,dx))

                    y=v
                end
            end
        end

        ribbon(0,23,24,.72,1)
        ribbon(2,26,26,.22,2)
        ribbon(1,30,32,.04,3)
        ribbon(3,30,21,.21,4)
        ribbon(4,27,16,.34,4)
        ribbon(5,27,18,.45,4)

        -- Reflexos que percorrem a curva com velocidades diferentes.
        local auras={}

        for i=1,3 do
            local aura=slab(layer,"Aura",0,0,0,0,white,1,1)

            for j=1,7 do
                local w,h=291-j*23,107-j*14
                local band=slab(aura,"Falloff",-w/2,-h/2,w,h,rgb(255,1,26),.936,1,60)
                tint(band,0,nil,soft)
            end

            auras[i]=aura
        end

        local sparks={}

        for i=1,4 do
            local flare=slab(layer,"Flare",0,0,56,2,rgb(255,221,195),0,5)
            flare.AnchorPoint=center
            tint(flare,0,nil,soft)

            local head=slab(flare,"Spark",26,-1,4,4,rgb(255,249,213),0,2,4)
            local glow=edge(head,ruby,.6,3)

            sparks[i]={flare,head,glow}
        end

        local dust={}

        for i=1,32 do
            local size=i%4==1 and 2 or 1

            local dot=slab(
                layer,
                "Dust",
                0,
                0,
                size,
                size,
                i%3==0 and rgb(255,154,118) or rgb(255,54,62),
                1,
                6
            )

            dot.Rotation=45

            if size==2 then edge(dot,ruby,.83,1) end
            dust[i]=dot
        end

        local function draw(t,amount)
            base.Offset=Vector2.new(.08*sin(.55*t),.048*cos(.48*t))
            rim.Rotation=26+32*sin(.71*t)
            runner.Offset=Vector2.new(1.65*((t*.23)%1)-.82,0)
            shine(t)

            for _,fn in ipairs(draws) do
                fn(t)
            end

            for i,aura in ipairs(auras) do
                local u=.19+.31*(i-1)+.109*sin(.87*t+i*4)
                local k=i==3 and 1 or i

                aura.Position=point(-5+674*u,math.min(383,path(u,t,k)))
                aura.Rotation=math.deg(math.atan((path(u+.01,t,k)-path(u-.01,t,k))/13.48))
            end

            for i,group in ipairs(sparks) do
                local u=(t*(.105+.027*i)+.243*i)%1
                local k=i==4 and 0 or i
                local slope=(path(u+.001,t,k)-path(u-.001,t,k))/1.348
                local p=group[1]

                p.Position=point(-5+674*u,path(u,t,k))
                p.Rotation=math.deg(math.atan(slope))

                local a=math.min(1,u*10,(1-u)*10)*(.66+.28*sin(t*3+i))*(k==0 and .36 or 1)

                p.BackgroundTransparency=1-a
                group[2].BackgroundTransparency=1-a
                group[3].Transparency=1-a*.54
            end

            for i,dot in ipairs(dust) do
                local active=i<=amount

                if dot.Visible~=active then
                    dot.Visible=active
                end

                if active then
                    local u=(i*.618034)%1
                    local s=(i*.3721+t*(.046+.009*(i%7)))%1

                    dot.Position=point(
                        24+616*u+13*sin(4*i+t*.84),
                        409-((i%3==0) and 344 or 117)*s
                    )

                    dot.BackgroundTransparency=1-math.min(1,s*5,(1-s)*4)*(.64+.27*sin(t*2.7+i))
                end
            end
        end

        local elapsed,budget,last,previous=0,0,nil,nil

        local function step(dt)
            if not window.Visible or not root.Enabled or not layer.Visible then return end

            if animationEnabled then
                elapsed=elapsed+math.min(dt,.1)*animationSpeed
            end

            budget=budget+dt
            if budget<perf.menu then return end

            budget=budget%perf.menu

            local amount=dustEnabled and dustAmount or 0
            if elapsed==last and amount==previous then return end

            last,previous=elapsed,amount
            draw(elapsed,amount)
        end

        draw(0,0)
        on(game:GetService("RunService").Heartbeat,step)
    end

    local uiTweenService = game:GetService("TweenService")

    local function button(parent, value, size, position, skipThemeHover)
        local b = make("TextButton", {
            Text = value,
            Size = size,
            Position = position or UDim2.new(),
            BackgroundColor3 = Color3.new(1,1,1),
            BorderSizePixel = 0,
            TextColor3 = Color3.new(1,1,1),
            Font = Enum.Font.GothamMedium,
            TextSize = 14,
            AutoButtonColor = true
        }, parent)

        round(b,8)

        local wash=tint(b,25,{
            {0,46,27,37},
            {.45,32,21,29},
            {1,27,16,24}
        })

        -- O gradiente afeta o desenho do TextButton, mas nao o texto deste filho.
        b.TextTransparency = 1

        local caption = make("TextLabel", {
            Name = "ReadableCaption",
            BackgroundTransparency = 1,
            Size = UDim2.new(1,-12,1,0),
            Position = UDim2.fromOffset(6,0),
            Text = b.Text,
            TextColor3 = Color3.new(1,1,1),
            Font = Enum.Font.GothamMedium,
            TextSize = 14,
            TextWrapped = true,
            TextStrokeColor3 = Color3.new(0,0,0),
            TextStrokeTransparency = 1,
            Active = false,
            ZIndex = b.ZIndex + 1
        }, b)

        on(b:GetPropertyChangedSignal("Text"), function()
            caption.Text = b.Text
        end)

        on(b:GetPropertyChangedSignal("Font"), function()
            caption.Font = b.Font == Enum.Font.Gotham and Enum.Font.GothamMedium or b.Font
        end)

        on(b:GetPropertyChangedSignal("ZIndex"), function()
            caption.ZIndex = b.ZIndex + 1
        end)

        local border=edge(b,rgb(143,83,99),.6)

        -- LKZ HOVER GLOW: ao passar o mouse, o botao ganha brilho interno e um
        -- contorno extra na cor do tema ativo. Os objetos sao criados no primeiro
        -- hover para nao pesar a interface, e as cores vermelhas sao recolocadas
        -- automaticamente pela paleta atual (inclusive RGB Dinamico).
        if not skipThemeHover then
            local hoverFx, hoverRest = nil, nil
            local hoverTweens = {}

            local function cancelHoverTweens()
                for index = #hoverTweens, 1, -1 do
                    local tw = hoverTweens[index]
                    hoverTweens[index] = nil
                    if tw then pcall(function() tw:Cancel() end) end
                end
            end

            local function playHoverTween(object, info, goal)
                local ok, tw = pcall(function()
                    return uiTweenService:Create(object, info, goal)
                end)
                if ok and tw then
                    hoverTweens[#hoverTweens + 1] = tw
                    tw:Play()
                end
            end

            local function ensureHoverFx()
                if hoverFx and hoverFx.glow and hoverFx.glow.Parent then
                    return hoverFx
                end

                local glow = make("Frame", {
                    Name = "LKZ_HoverGlow",
                    Size = UDim2.fromScale(1,1),
                    BackgroundColor3 = rgb(255,74,92),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Active = false,
                    ZIndex = b.ZIndex
                }, b)

                round(glow,8)

                local glowWash = tint(glow,25,{
                    {0,255,118,130},
                    {.5,255,42,74},
                    {1,255,96,110}
                })

                local glowStroke = edge(glow,rgb(255,84,100),1,2)
                local glowScale = make("UIScale",{Scale=1},glow)

                hoverFx = {
                    glow = glow,
                    wash = glowWash,
                    stroke = glowStroke,
                    scale = glowScale
                }

                on(b:GetPropertyChangedSignal("ZIndex"), function()
                    if hoverFx and hoverFx.glow and hoverFx.glow.Parent then
                        hoverFx.glow.ZIndex = b.ZIndex
                    end
                end)

                return hoverFx
            end

            on(b.MouseEnter, function()
                if closed then return end

                cancelHoverTweens()

                local fx = ensureHoverFx()
                hoverRest = {
                    borderColor = border.Color,
                    borderTransparency = border.Transparency,
                    borderThickness = border.Thickness
                }

                local info = TweenInfo.new(0.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
                local visibleBody = b.BackgroundTransparency < 0.85
                local restAlpha = hoverRest.borderTransparency or 0.6

                playHoverTween(fx.scale, info, { Scale = 1.035 })
                playHoverTween(fx.stroke, info, { Transparency = 0.04, Thickness = 2.6 })
                playHoverTween(fx.glow, info, { BackgroundTransparency = visibleBody and 0.84 or 1 })
                playHoverTween(border, info, {
                    Color = rgb(255,86,102),
                    Transparency = math.min(restAlpha, 0.05),
                    Thickness = 1.7
                })
            end)

            on(b.MouseLeave, function()
                cancelHoverTweens()

                local fx = hoverFx
                if not fx or not fx.glow or not fx.glow.Parent then return end

                local rest = hoverRest or {}
                local info = TweenInfo.new(0.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)

                playHoverTween(fx.scale, info, { Scale = 1 })
                playHoverTween(fx.stroke, info, { Transparency = 1, Thickness = 2 })
                playHoverTween(fx.glow, info, { BackgroundTransparency = 1 })
                playHoverTween(border, info, {
                    Color = rest.borderColor or rgb(143,83,99),
                    Transparency = rest.borderTransparency or 0.6,
                    Thickness = rest.borderThickness or 1
                })
                hoverRest = nil
            end)
        end

        return b,caption,border,wash
    end

    local function invoke(fn, value)
        if not fn then return true end

        local ok, err = pcall(fn, value)
        if not ok then issue("acao", err) end

        return ok
    end

    -- Uma entrada e tratada uma unica vez, mesmo quando varios controles usam a mesma tecla.
    local binds, blocked = {}, {}
    local mouseButtons = {
        MouseButton1 = true,
        MouseButton2 = true,
        MouseButton3 = true
    }

    local keyCodes = {}

    for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do
        if item.Name ~= "Unknown" and item.Name ~= "Escape" then
            keyCodes[item.Name] = item
        end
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

        return p.X >= pos.X
            and p.Y >= pos.Y
            and p.X < pos.X + size.X
            and p.Y < pos.Y + size.Y
    end

    local guiService = game:GetService("GuiService")

    local function readMenu()
        return guiService.MenuIsOpen
    end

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

        if UIS:GetFocusedTextBox() then
            cancelBind()
            return
        end

        if bindingCapture then
            -- Um segundo clique sobre o proprio botao e tratado em Activated.
            if name == "MouseButton1" and insideWindow() then return end
            captureInput(name)
            return
        end

        if blocked[name] or menuOpen() then return end
        if name == "MouseButton1" and insideWindow() then return end

        if processed and input.UserInputType ~= Enum.UserInputType.Keyboard and not mouseButtons[name] then
            return
        end

        for _, slot in ipairs(binds) do
            if slot.value == name and slot.callback then
                invoke(slot.callback)
            end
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
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                source = nil
            end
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

        on(b.Activated,function(input)
            fire(1,input)
        end)

        if b.MouseButton1Click then
            on(b.MouseButton1Click,function()
                fire(2,{UserInputType=Enum.UserInputType.MouseButton1})
            end)
        end
    end

    -- Abertura temporaria desenhada com elementos nativos, sem imagens ou audio externos.
    local introEnabled, opening = true, nil
    local loadToastShown = false

    local function endOpening()
        local session = opening
        if not session then return end

        opening = nil

        if session.frame then session.frame:Disconnect() end
        if session.click then session.click:Disconnect() end
        if session.card then session.card:Destroy() end

        session.reveal(true)

        if session.initial and not loadToastShown then
            loadToastShown = true

            task.defer(function()
                if not closed then
                    OrionLib:MakeNotification({Content="Carregado com sucesso!",Time=4})
                end
            end)
        end
    end

    local function introScene(session)
        local rgb, center = Color3.fromRGB, Vector2.new(0.5,0.5)

        local function pos(x,y)
            return UDim2.new(0.5,x,0.5,y)
        end

        local function rect(parent,name,z,w,h,x,y,color)
            return make("Frame",{
                Name=name,
                AnchorPoint=center,
                Size=UDim2.fromOffset(w,h),
                Position=pos(x,y),
                BorderSizePixel=0,
                BackgroundColor3=color,
                BackgroundTransparency=1,
                Active=false,
                ZIndex=z
            },parent)
        end

        local function ramp(parent,angle,stops)
            local keys = {}

            for i,s in ipairs(stops) do
                keys[i] = ColorSequenceKeypoint.new(s[1],rgb(s[2],s[3],s[4]))
            end

            return make("UIGradient",{
                Rotation=angle,
                Color=ColorSequence.new(keys)
            },parent)
        end

        local function fade(parent,angle,stops)
            local keys = {}

            for i,s in ipairs(stops) do
                keys[i] = NumberSequenceKeypoint.new(s[1],s[2])
            end

            return make("UIGradient",{
                Rotation=angle,
                Transparency=NumberSequence.new(keys)
            },parent)
        end

        local white, red = rgb(255,255,255), rgb(255,12,43)
        local soft = {{0,1},{0.22,0.65},{0.5,0},{0.78,0.65},{1,1}}

        local card = rect(window,"LKZ_Opening",30,358,150,0,0,white)
        session.card = card
        round(card,12)

        ramp(card,29,{
            {0,46,5,15},
            {0.31,14,6,12},
            {0.65,8,6,11},
            {1,30,4,11}
        })

        local rim = make("UIStroke",{
            Thickness=1.2,
            Color=white,
            Transparency=1
        },card)

        ramp(rim,32,{
            {0,255,64,74},
            {0.28,98,16,32},
            {0.55,48,18,24},
            {1,215,29,52}
        })

        local halo, motes = {}, {}

        for i=1,6 do
            local layer = rect(card,"Aura",1,338-i*19,146-i*18,0,-3,red)
            round(layer,90)
            fade(layer,0,soft)
            halo[i] = layer
        end

        for i=1,10 do
            local d = (i%3==0) and 2 or 1
            local dot = rect(card,"Ember",2,d,d,0,0,rgb(255,93,86))
            dot.Rotation=45
            motes[i]=dot
        end

        local mask = rect(card,"Reveal",4,340,1,0,-6,white)
        mask.ClipsDescendants = true

        local letters = {}
        local font = Enum.Font.GothamBold

        pcall(function()
            font=Enum.Font.GothamBlack
        end)

        local face

        pcall(function()
            local base=Font.fromEnum(font)
            face=Font.new(base.Family,base.Weight,Enum.FontStyle.Italic)
        end)

        -- A mesma geometria recebe extrusao, metal e uma faixa de luz inclinada.
        local function glyph(parent,name,letter,z,y,color)
            local g = make("TextLabel",{
                Name=name,
                Text=letter,
                Font=font,
                TextSize=94,
                TextColor3=color,
                TextTransparency=1,
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Size=UDim2.fromOffset(116,108),
                Position=pos(0,y),
                AnchorPoint=center,
                Active=false,
                ZIndex=z
            },parent)

            if face then
                pcall(function()
                    g.FontFace=face
                end)
            end

            return g
        end

        local metal = {
            {0,76,0,15},
            {0.17,249,34,54},
            {0.205,255,156,147},
            {0.32,255,58,57},
            {0.485,231,5,27},
            {0.51,104,0,20},
            {0.65,182,0,25},
            {0.785,255,38,44},
            {0.834,255,135,115},
            {1,92,0,15}
        }

        for i=1,3 do
            local letter = string.sub("LKZ",i,i)
            local group = rect(mask,letter,2,116,108,0,0,white)
            local glow = glyph(group,"Glow",letter,1,1,red)

            local edge = make("UIStroke",{
                Thickness=6,
                Color=red,
                Transparency=1
            },glow)

            local depth = glyph(group,"Depth",letter,2,3,rgb(89,0,13))
            local plate = glyph(group,"Metal",letter,3,0,white)

            ramp(plate,89,metal)

            local lip = make("UIStroke",{
                Thickness=0.85,
                Color=rgb(255,82,73),
                Transparency=1
            },plate)

            local reflection = glyph(group,"Shine",letter,4,0,rgb(255,232,206))

            local shine = fade(reflection,18,{
                {0,1},
                {0.32,1},
                {0.45,0.69},
                {0.5,0},
                {0.525,0.16},
                {0.65,1},
                {1,1}
            })

            letters[i]={
                group=group,
                glow=glow,
                edge=edge,
                depth=depth,
                plate=plate,
                lip=lip,
                reflection=reflection,
                shine=shine,
                x=({-73,-4,73})[i]
            }
        end

        local hair = rect(card,"Lightline",6,1,1,0,0,rgb(255,109,102))
        fade(hair,0,soft)

        local diamond = rect(card,"Ruby",7,5,5,0,0,rgb(255,67,71))
        local star, lengths = {}, {74,35,19,19}

        for i,angle in ipairs({0,90,45,135}) do
            local ray = rect(card,"Glint",8,1,1,106,-38,rgb(255,232,218))
            ray.Rotation=angle

            fade(ray,0,{
                {0,1},
                {0.42,0.65},
                {0.5,0},
                {0.58,0.65},
                {1,1}
            })

            star[i]=ray
        end

        local skip = make("TextButton",{
            Name="SkipOpening",
            Text="",
            Active=true,
            AutoButtonColor=false,
            BorderSizePixel=0,
            BackgroundTransparency=1,
            Size=UDim2.fromScale(1,1),
            ZIndex=15
        },card)

        session.click=skip.Activated:Connect(function()
            if opening==session then
                endOpening()
            end
        end)

        local function ease(a,b,t)
            local u=math.clamp((t-a)/(b-a),0,1)
            return u*u*(3-2*u)
        end

        local function pulse(a,b,c,t)
            return ease(a,b,t)*(1-ease(b,c,t))
        end

        return function(t)
            local bg=ease(0,0.36,t)
            local spread=ease(0.28,0.94,t)
            local open=ease(1.55,2.02,t)
            local vanish=ease(2.02,2.30,t)
            local show=1-ease(1.58,1.99,t)
            local energy=pulse(0.33,1.15,1.88,t)

            if t>=2.02 and not session.shown then
                session.reveal(true)
                session.shown=true
            end

            card.Size=UDim2.fromOffset(
                358+104*spread+202*open,
                150+78*spread+208*open
            )

            card.BackgroundTransparency=1-bg*(1-vanish)
            rim.Transparency=1-bg*(0.57+0.2*energy)*(1-vanish)

            for i,layer in ipairs(halo) do
                layer.BackgroundTransparency=1-(0.022+0.026*energy)*spread*show
            end

            for i,dot in ipairs(motes) do
                local k=(i*73)%97/97
                local sign=i%2==0 and 1 or -1

                dot.Position=pos(
                    sign*(115+65*k+9*t),
                    54-99*((i*47)%101/101)-t*(5+7*k)
                )

                dot.BackgroundTransparency=1-pulse(
                    0.42+k*0.44,
                    1.08+k*0.32,
                    1.82,
                    t
                )*0.62
            end

            mask.Size=UDim2.fromOffset(340,1+124*ease(0.34,0.85,t))

            local sweep=-164+330*math.clamp((t-0.82)/0.73,0,1)

            for i,v in ipairs(letters) do
                local delay=(i-1)*0.058
                local a=ease(0.35+delay,0.82+delay,t)
                local alpha=a*show
                local x=v.x*(1+0.38*(1-a)+0.22*open)
                local y=15*(1-a)-4*open

                v.group.Position=pos(x,y)
                v.glow.TextTransparency=1-alpha*0.5
                v.edge.Transparency=1-alpha*(0.065+0.085*energy)
                v.depth.TextTransparency=1-alpha*0.94
                v.plate.TextTransparency=1-alpha
                v.lip.Transparency=1-alpha*0.72
                v.reflection.TextTransparency=1-alpha*0.94
                v.shine.Offset=Vector2.new((sweep-x)/116,0)
            end

            local line=ease(0.16,0.48,t)*show
            local lineY= -6+57*ease(0.34,0.88,t)

            hair.Position=pos(0,lineY)
            hair.Size=UDim2.fromOffset(1+line*(304-80*spread),1)
            hair.BackgroundTransparency=1-line*(0.89-0.37*spread)

            diamond.Position=pos(0,lineY)
            diamond.Rotation=45+90*(1-spread)+90*open
            diamond.BackgroundTransparency=1-line

            local flare=pulse(1.29,1.414,1.63,t)

            for i,ray in ipairs(star) do
                ray.Size=UDim2.fromOffset(1+flare*lengths[i],i==1 and 2 or 1)
                ray.BackgroundTransparency=1-flare*(i<=2 and 1 or 0.72)
            end
        end
    end

    local function playOpening()
        if closed or not window or not window.Visible or not OrionLib._reveal then return end

        cancelBind()
        endOpening()

        local session={
            reveal=OrionLib._reveal,
            initial=not loadToastShown
        }

        opening=session

        local ok, err=pcall(function()
            session.reveal(false)

            local draw=introScene(session)
            draw(0)

            local elapsed=0

            session.frame=game:GetService("RunService").RenderStepped:Connect(function(dt)
                if opening~=session then return end

                elapsed=elapsed+dt

                if closed or not window or not window.Visible or elapsed>=2.30 then
                    endOpening()
                    return
                end

                local success, reason=pcall(draw,elapsed)

                if not success then
                    endOpening()
                    issue("abertura",reason)
                end
            end)

            task.delay(3.2,function()
                if opening==session then
                    endOpening()
                end
            end)
        end)

        if not ok then
            endOpening()
            issue("abertura",err)
        end
    end

    function OrionLib:Destroy()
        endOpening()

        -- LKZ ADD-ON: cancela animacao e restaura o estado original do mouse.
        panelShown = false
        panelTargetVisible = false

        if panelTween then
            pcall(function()
                panelTween:Cancel()
            end)

            panelTween = nil
        end

        if self._panelRenderStepName then
            pcall(function()
                game:GetService("RunService"):UnbindFromRenderStep(self._panelRenderStepName)
            end)

            self._panelRenderStepName = nil
            panelRenderBound = false
        end

        if self._restorePanelMouse then
            pcall(self._restorePanelMouse)
        end

        for _, c in ipairs(listeners) do
            c:Disconnect()
        end

        table.clear(listeners)
        stopCustomCursor()

        if root then
            root:Destroy()
            root = nil
        end

        self.Root = nil
    end

    local activeNotices = {}

    local function layoutNotices()
        for i, item in ipairs(activeNotices) do
            if item and item.Parent then
                local target = UDim2.new(1,-16,0,16+(i-1)*66)

                pcall(function()
                    game:GetService("TweenService"):Create(
                        item,
                        TweenInfo.new(.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                        {Position=target}
                    ):Play()
                end)
            end
        end
    end

    function OrionLib:MakeNotification(options)
        local message = tostring(options.Content or "Notificacao")
        warn("[LKZ Painel] " .. message)

        if not root then return end

        local card = make("Frame",{
            Name="LKZ_RubyToast",
            AnchorPoint=Vector2.new(1,0),
            Position=UDim2.new(1,340,0,16),
            Size=UDim2.fromOffset(310,56),
            BackgroundColor3=Color3.fromRGB(25,9,17),
            BackgroundTransparency=.04,
            BorderSizePixel=0,
            ZIndex=500
        },root)

        round(card,9)

        local outline=make("UIStroke",{
            Color=Color3.fromRGB(222,35,65),
            Thickness=1.1,
            Transparency=.18
        },card)

        local accent=make("Frame",{
            Position=UDim2.fromOffset(0,7),
            Size=UDim2.fromOffset(3,42),
            BackgroundColor3=Color3.fromRGB(255,35,67),
            BorderSizePixel=0,
            ZIndex=501
        },card)

        round(accent,2)

        local heading=make("TextLabel",{
            BackgroundTransparency=1,
            Position=UDim2.fromOffset(13,5),
            Size=UDim2.new(1,-22,0,15),
            Font=Enum.Font.GothamBold,
            TextSize=10,
            TextXAlignment=Enum.TextXAlignment.Left,
            TextColor3=Color3.fromRGB(255,91,111),
            Text="LKZ  •  STATUS",
            ZIndex=502
        },card)

        local body=make("TextLabel",{
            BackgroundTransparency=1,
            Position=UDim2.fromOffset(13,21),
            Size=UDim2.new(1,-22,0,29),
            Font=Enum.Font.GothamMedium,
            TextSize=12,
            TextWrapped=true,
            TextXAlignment=Enum.TextXAlignment.Left,
            TextColor3=Color3.fromRGB(255,238,241),
            Text=message,
            ZIndex=502
        },card)

        table.insert(activeNotices,1,card)

        while #activeNotices>4 do
            local old=table.remove(activeNotices)

            if old and old.Parent then
                old:Destroy()
            end
        end

        layoutNotices()

        task.delay(options.Time or 3.5,function()
            for i,item in ipairs(activeNotices) do
                if item==card then
                    table.remove(activeNotices,i)
                    break
                end
            end

            if card and card.Parent then
                card:Destroy()
            end

            layoutNotices()
        end)
    end

    function OrionLib:MakeWindow(options)
        root = make("ScreenGui",{
            Name = LKZ_IS_MOBILE and "LKZPainelMobile" or "LKZPainelPC",
            Enabled = false,
            ResetOnSpawn = false,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            DisplayOrder = 100
        }, localGui)

        -- LKZ ADD-ON: prioridade maxima pratica entre as ScreenGui do jogador.
        pcall(function()
            root.DisplayOrder = 2147483646
        end)

        self.Root = root

        -- Cursor LKZ removido: nenhum overlay personalizado e criado.

        -- LKZ ADD-ON: forca o desbloqueio do mouse enquanto o painel esta aberto.
        -- Executa depois dos estagios normais de camera e entrada do jogo.
        local panelRunService = game:GetService("RunService")

        -- Mantem o painel sempre vivo e interativo: se o jogo tentar travar o mouse,
        -- desligar a ScreenGui, tirar o painel da PlayerGui ou esconder a janela,
        -- o estado e restaurado no mesmo quadro.
        local function panelTick()
            if closed or not root then return end

            if root.Parent ~= localGui then
                pcall(function() root.Parent = localGui end)
            end

            if not root.Enabled then
                pcall(function() root.Enabled = true end)
            end

            pcall(function()
                if root.DisplayOrder ~= 2147483646 then
                    root.DisplayOrder = 2147483646
                end
            end)

            if panelShown then
                if window and not window.Visible then
                    pcall(function() window.Visible = true end)
                end

                enforcePanelPointer()
                refreshCustomCursor()

                -- Atualizacao final da imagem do cursor no mesmo quadro.
                if cursorEnabled and cursorGui and cursorGui.Enabled and cursorImage then
                    local mouse = UIS:GetMouseLocation()

                    updateCursorTheme(false)
                    cursorImage.Position=UDim2.fromOffset(mouse.X,mouse.Y)
                end
            elseif os.clock() < panelMouseGuardUntil then
                -- Depois de fechar o painel o ponteiro continua visivel e livre.
                enforcePanelPointer()
            end
        end

        local panelBindOK = pcall(function()
            panelRunService:BindToRenderStep(
                panelRenderStepName,
                Enum.RenderPriority.Last.Value,
                panelTick
            )
        end)

        panelRenderBound = panelBindOK
        self._panelRenderStepName = panelBindOK and panelRenderStepName or nil

        -- Reforco extra: Heartbeat roda antes do RenderStepped e segura o mouse
        -- mesmo quando o script de camera do jogo tenta prender o cursor.
        on(panelRunService.Heartbeat, panelTick)

        if not panelBindOK then
            issue("cursor","BindToRenderStep indisponivel; usando RenderStepped.")

            on(panelRunService.RenderStepped, panelTick)
        end

        window=make("Frame",{
            Name="Shell",
            Size=px(664,436),
            AnchorPoint=center,
            Position=UDim2.fromScale(.5,.5),
            BackgroundColor3=white,
            BorderSizePixel=0
        },root)

        round(window,15)

        -- A janela fica diretamente no ScreenGui, sem CanvasGroup intermediario.
        -- Textos, linhas e gradientes seguem renderizacao nativa do Roblox.

        -- Escala adaptativa: usa o viewport real do Roblox, sem transformar a interface em imagem.
        -- Isso mantem textos e elementos vetoriais nitidos e dimensiona a janela para cada tela.
        local panelResponsiveScale = make("UIScale",{Scale=1},window)
        local panelUserScale = tonumber(preferences["Aparencia:Escala do painel"]) or 100
        if panelUserScale ~= panelUserScale or math.abs(panelUserScale) == math.huge then
            panelUserScale = 100
        end
        panelUserScale = math.clamp(panelUserScale,70,120)

        local function applyPanelResponsiveScale()
            if not panelResponsiveScale or not panelResponsiveScale.Parent then return end

            local camera = workspace.CurrentCamera
            local viewport = camera and camera.ViewportSize

            if not viewport or viewport.X <= 0 or viewport.Y <= 0 then
                panelResponsiveScale.Scale = panelUserScale / 100
                return
            end

            local insetY = 0
            pcall(function()
                local inset = game:GetService("GuiService"):GetGuiInset()
                insetY = math.max(0,inset.Y)
            end)

            -- No MOBILE a janela aproveita melhor a area util e os alvos de toque.
            local availableWidth = math.max(1,viewport.X-(LKZ_IS_MOBILE and 10 or 40))
            local availableHeight = math.max(1,viewport.Y-(
                LKZ_IS_MOBILE and math.max(44,insetY+10) or math.max(48,insetY+32)
            ))

            -- Referencia de 1280x720: 1920x1080 sobe para 150% automaticamente.
            -- No MOBILE/tablet a referencia acompanha telas pequenas e grandes.
            local resolutionScale
            if LKZ_IS_MOBILE then
                resolutionScale = math.clamp(
                    math.min(viewport.X/900,viewport.Y/520),
                    0.55,
                    1.30
                )
            else
                resolutionScale = math.clamp(
                    math.min(viewport.X/1280,viewport.Y/720),
                    0.78,
                    1.50
                )
            end

            -- Nunca deixa o painel ultrapassar a area util da tela.
            local fitScale = math.min(availableWidth/664,availableHeight/436)
            local finalScale = math.min(
                resolutionScale*(panelUserScale/100),
                fitScale
            )

            panelResponsiveScale.Scale = math.max(0.25,finalScale)
        end

        local panelViewportConnection = nil
        local function bindPanelViewport()
            if panelViewportConnection then
                panelViewportConnection:Disconnect()
                panelViewportConnection = nil
            end

            local camera = workspace.CurrentCamera
            if camera then
                panelViewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(
                    applyPanelResponsiveScale
                )
                table.insert(listeners,panelViewportConnection)
            end

            applyPanelResponsiveScale()
        end

        on(workspace:GetPropertyChangedSignal("CurrentCamera"),bindPanelViewport)
        bindPanelViewport()

        local panelTweenService = game:GetService("TweenService")

        local function capturePanelMouse()
            if panelMouseSnapshot then return end

            panelMouseSnapshot = {
                behavior = UIS.MouseBehavior,
                icon = UIS.MouseIconEnabled
            }
        end

        local function forcePanelMouse()
            enforcePanelPointer()
            refreshCustomCursor()
        end

        local function restorePanelMouse()
            -- Nunca restaura um estado antigo que deixava o mouse invisivel ou
            -- travado no centro (primeira pessoa, shift lock, spectator etc.).
            panelMouseSnapshot = nil
            originalMouseIconEnabled = nil
            panelMouseGuardUntil = os.clock() + 2
            enforcePanelPointer()
            refreshCustomCursor()
        end

        local function setPanelVisible(visible, immediate)
            visible = visible == true

            if closed then return false end
            if visible == panelTargetVisible and panelShown == visible then
                return false
            end

            if visible then
                capturePanelMouse()
                panelShown = true
                panelTargetVisible = true
                root.Enabled = true
                window.Visible = true
                forcePanelMouse()
            else
                panelTargetVisible = false

                if not panelShown then
                    return false
                end

                panelShown = false
                window.Visible = false
                restorePanelMouse()
            end

            pcall(r6PreviewRefreshVisibility)

            if type(self._onPanelVisibility) == "function" then
                pcall(self._onPanelVisibility, visible)
            end

            -- Sem fade rasterizado de grupo: abrir/fechar nao reduz a nitidez do texto.
            return true
        end

        self._setPanelVisible = setPanelVisible
        self._restorePanelMouse = restorePanelMouse

        local frameEdge=edge(window,white,0,1.4)

        local rim=tint(frameEdge,26,{
            {0,255,96,95},
            {.17,184,18,40},
            {.38,76,34,44},
            {.62,65,23,35},
            {.83,214,23,44},
            {1,255,105,93}
        })

        local base=tint(window,35,{
            {0,85,5,21},
            {.19,30,6,14},
            {.43,10,8,14},
            {.64,19,6,14},
            {.88,84,3,19},
            {1,131,5,22}
        })

        local backdrop=slab(window,"AnimatedBackdrop",0,0,664,436,white,1,1)
        backdrop.ClipsDescendants=true

        local top=slab(backdrop,"Glass",0,0,664,65,white,.18,8,15)

        tint(top,10,{
            {0,40,6,16},
            {.28,19,10,16},
            {.64,12,10,15},
            {1,32,9,16}
        })

        local divider=slab(window,"Divider",12,64,640,1,white,.12,4)

        tint(divider,0,{
            {0,116,13,29},
            {.11,255,49,60},
            {.27,122,18,35},
            {.6,62,33,44},
            {1,109,16,32}
        })

        local runner=tint(
            slab(divider,"RunningLight",0,0,640,1,rgb(255,177,149),0,2),
            0,
            nil,
            {{0,1},{.37,1},{.49,.42},{.5,0},{.51,.42},{.63,1},{1,1}}
        )

        local title=text(window,options.Name,px(319,63))
        title.TextTransparency=1
        title.Position=px(0,0)
        title.ZIndex=5

        local shine=wordmark(title)

        -- Decoracao isolada. Uma incompatibilidade visual nao bloqueia os controles.
        local okFlow,errFlow=pcall(flow,backdrop,base,rim,shine,runner)
        if not okFlow then issue("fundo",errFlow) end

        local saveBadge=make("TextLabel",{
            Name="AccountProfileStatus",
            Position=px(226,19),
            Size=px(93,26),
            Font=Enum.Font.GothamBold,
            TextSize=11,
            Text="",
            TextColor3=white,
            BackgroundTransparency=1,
            BorderSizePixel=0,
            Active=false,
            ZIndex=6
        },window)

        local badgeColors={
            ok=rgb(150,238,199),
            wait=rgb(255,207,121),
            error=rgb(255,145,145),
            idle=rgb(216,192,201)
        }

        -- LKZ RELEASE UI: indicador e versão no espaço inferior da navegação.
        local updateStatusDot=make("Frame",{
            Name="LKZ_UpdateStatusDot",
            Position=px(18,386),
            Size=px(7,7),
            BackgroundColor3=rgb(255,190,105),
            BackgroundTransparency=.04,
            BorderSizePixel=0,
            ZIndex=9
        },window)
        round(updateStatusDot,5)
        local updateStatusGlow=edge(updateStatusDot,rgb(105,255,170),.22,1.5)

        local updateStatusText=captionAt(
            window,
            "VERIFICANDO",
            30,
            382,
            124,
            13,
            8,
            true,
            rgb(255,206,132)
        )
        updateStatusText.Name="LKZ_UpdateStatusText"
        updateStatusText.TextTruncate=Enum.TextTruncate.AtEnd

        local updateVersionLabel=make("TextLabel",{
            Name="LKZ_ReleaseVersion",
            Position=px(18,400),
            Size=px(LKZ_IS_MOBILE and 152 or 138,14),
            BackgroundTransparency=1,
            BorderSizePixel=0,
            Font=Enum.Font.GothamBold,
            TextSize=10,
            Text="LKZ "..LKZ_DEVICE_LABEL.."  •  v"..LKZ_BUILD_VERSION,
            TextColor3=white,
            TextStrokeColor3=rgb(25,5,13),
            TextStrokeTransparency=.45,
            TextXAlignment=Enum.TextXAlignment.Left,
            TextYAlignment=Enum.TextYAlignment.Center,
            Active=false,
            ZIndex=9
        },window)
        tint(updateVersionLabel,0,{
            {0,255,91,112},
            {.45,255,214,211},
            {1,187,12,48}
        })

        local updatePulseTween, updateGlowTween
        local function setUpdateVisual(statusName, version)
            local styles={
                ["VERIFICANDO"]={label="VERIFICANDO",color=rgb(255,194,112)},
                ["ATUALIZADO"]={label="ATUALIZADO",color=rgb(70,255,145)},
                ["ATUALIZANDO"]={label="ATUALIZANDO",color=rgb(255,81,107)},
                ["SEM CONEXÃO"]={label="SEM CONEXÃO",color=rgb(255,190,112)},
                ["PUBLICAÇÃO PENDENTE"]={label="PUBLICAÇÃO PENDENTE",color=rgb(255,190,112)},
                ["FALHA NA ATUALIZAÇÃO"]={label="FALHA NA ATUALIZAÇÃO",color=rgb(255,105,120)}
            }
            local style=styles[statusName] or styles["VERIFICANDO"]

            if updatePulseTween then
                pcall(function() updatePulseTween:Cancel() end)
                updatePulseTween=nil
            end
            if updateGlowTween then
                pcall(function() updateGlowTween:Cancel() end)
                updateGlowTween=nil
            end

            updateStatusText.Text=style.label
            updateStatusText.TextColor3=style.color
            updateStatusDot.BackgroundColor3=style.color
            updateStatusDot.BackgroundTransparency=.04
            updateStatusGlow.Color=style.color
            updateStatusGlow.Transparency=.2

            if version and tostring(version)~="" then
                updateVersionLabel.Text="LKZ "..LKZ_DEVICE_LABEL.."  •  v"..tostring(version)
            end

            if statusName=="ATUALIZADO" then
                local pulseInfo=TweenInfo.new(.9,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true)
                updatePulseTween=game:GetService("TweenService"):Create(
                    updateStatusDot,
                    pulseInfo,
                    {BackgroundTransparency=.58}
                )
                updateGlowTween=game:GetService("TweenService"):Create(
                    updateStatusGlow,
                    pulseInfo,
                    {Transparency=.72}
                )
                updatePulseTween:Play()
                updateGlowTween:Play()
            end
        end

        LKZ_UPDATE_UI=setUpdateVisual
        setUpdateVisual("VERIFICANDO",LKZ_BUILD_VERSION)

        -- Janela de atualização: aparece somente depois de validar a versão e compilar o arquivo novo.
        LKZ_SHOW_UPDATE_NOTICE=function(version)
            if not root or not window then return nil end

            if not window.Visible then
                if self._setPanelVisible then
                    self._setPanelVisible(true)
                else
                    window.Visible=true
                    root.Enabled=true
                end
            end

            local card=make("Frame",{
                Name="LKZ_UpdateNotice",
                AnchorPoint=Vector2.new(.5,.5),
                Position=UDim2.fromScale(.5,.5),
                Size=UDim2.fromOffset(330,108),
                BackgroundColor3=rgb(24,7,15),
                BackgroundTransparency=.04,
                BorderSizePixel=0,
                ZIndex=700
            },window)
            round(card,12)
            tint(card,24,{
                {0,65,8,25},
                {.5,22,8,17},
                {1,73,5,22}
            })
            local rim=edge(card,rgb(255,65,91),.12,1.3)

            local heading=make("TextLabel",{
                Name="Heading",
                Position=UDim2.fromOffset(17,12),
                Size=UDim2.new(1,-34,0,22),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Font=Enum.Font.GothamBlack,
                Text="NOVA ATUALIZAÇÃO LKZ",
                TextColor3=rgb(255,105,126),
                TextSize=14,
                TextXAlignment=Enum.TextXAlignment.Left,
                ZIndex=701
            },card)

            local body=make("TextLabel",{
                Name="Message",
                Position=UDim2.fromOffset(17,38),
                Size=UDim2.new(1,-34,0,24),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Font=Enum.Font.GothamMedium,
                Text="Instalando a versão "..tostring(version).."...",
                TextColor3=rgb(238,218,225),
                TextSize=11,
                TextXAlignment=Enum.TextXAlignment.Left,
                ZIndex=701
            },card)

            local track=make("Frame",{
                Name="ProgressTrack",
                Position=UDim2.fromOffset(17,77),
                Size=UDim2.new(1,-34,0,5),
                BackgroundColor3=rgb(62,32,43),
                BorderSizePixel=0,
                ZIndex=701
            },card)
            round(track,4)

            local fill=make("Frame",{
                Name="ProgressFill",
                Size=UDim2.new(0,0,1,0),
                BackgroundColor3=rgb(255,55,83),
                BorderSizePixel=0,
                ZIndex=702
            },track)
            round(fill,4)
            tint(fill,0,{
                {0,255,42,75},
                {.55,255,105,112},
                {1,255,193,173}
            })

            pcall(function()
                game:GetService("TweenService"):Create(
                    card,
                    TweenInfo.new(.22,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),
                    {Size=UDim2.fromOffset(350,116)}
                ):Play()

                game:GetService("TweenService"):Create(
                    fill,
                    TweenInfo.new(.8,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                    {Size=UDim2.fromScale(1,1)}
                ):Play()
            end)

            local notice={}
            function notice:SetMessage(message)
                if body and body.Parent then body.Text=tostring(message) end
            end
            function notice:Destroy()
                if card and card.Parent then card:Destroy() end
            end
            return notice
        end

        local close,mark,outline,wash=button(window,"X",px(34,34),px(615,15))
        mark.Visible=false
        wash.Color=ColorSequence.new(rgb(79,14,28),rgb(45,11,20))
        outline.Color=rgb(205,39,58)
        symbol(close,"Close",8,8,rgb(255,121,128))
        close.ZIndex=6

        activate(close,function()
            if options.CloseCallback then
                invoke(options.CloseCallback)
            else
                self:Destroy()
            end
        end)

        -- LKZ TAB SCROLL: a barra de abas agora e uma lista rolavel que termina
        -- antes do indicador de versao/atualizacao, deixando aquele espaco livre.
        -- O scroll funciona com a roda do mouse e a barra fina usa a cor do tema.
        navigation = make("ScrollingFrame", {
            Name = "Navigation",
            Position = px(14,78),
            Size = px(154,296),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = rgb(229,40,64),
            ScrollBarImageTransparency = 0.2,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ElasticBehavior = Enum.ElasticBehavior.Never,
            ClipsDescendants = true,
            Active = true,
            ZIndex = 5
        }, window)

        make("UIListLayout",{
            Padding=UDim.new(0,5),
            SortOrder=Enum.SortOrder.LayoutOrder
        },navigation)

        content=slab(window,"Pages",182,78,474,344,white,1,5)
        content.ClipsDescendants = true

        local dragging, dragTouch, startMouse, startPosition

        title.Active = true

        on(title.InputBegan,function(input)
            if dragging then return end

            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                dragTouch = nil
                startMouse = UIS:GetMouseLocation()
                startPosition = window.Position
            elseif input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragTouch = input
                startMouse = Vector2.new(input.Position.X,input.Position.Y)
                startPosition = window.Position
            end
        end)

        on(UIS.InputEnded,function(input)
            if not dragging then return end

            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
                dragTouch = nil
            elseif input.UserInputType == Enum.UserInputType.Touch and input == dragTouch then
                dragging = false
                dragTouch = nil
            end
        end)

        on(UIS.InputChanged,function(input)
            if not dragging then return end

            local delta
            if input.UserInputType == Enum.UserInputType.MouseMovement and not dragTouch then
                delta = UIS:GetMouseLocation() - startMouse
            elseif input.UserInputType == Enum.UserInputType.Touch and input == dragTouch then
                delta = Vector2.new(input.Position.X,input.Position.Y) - startMouse
            else
                return
            end

            window.Position = startPosition + UDim2.fromOffset(delta.X,delta.Y)
            pcall(r6PreviewUpdatePosition)
        end)

        -- Busca local. Os resultados navegam ate o controle sem acionar a funcao.
        local searchWrap = make("Frame",{
            Name="QuickFind",
            Position=px(429,15),
            Size=px(176,34),
            BackgroundColor3=rgb(21,15,22),
            BorderSizePixel=0,
            BackgroundTransparency=0.14,
            ZIndex=7
        },window)

        round(searchWrap,8)
        symbol(searchWrap,"Find",9,8,rgb(206,174,184))

        make("UIStroke",{
            Color=Color3.fromRGB(128,41,56),
            Thickness=1,
            Transparency=0.36
        },searchWrap)

        local query = make("TextBox",{
            Name="PanelSearch",
            Position=px(34,0),
            Size=UDim2.new(1,-61,1,0),
            Text="",
            PlaceholderText="Buscar opção...",
            TextXAlignment=Enum.TextXAlignment.Left,
            ClearTextOnFocus=false,
            TextColor3=Color3.fromRGB(255,244,242),
            PlaceholderColor3=Color3.fromRGB(195,163,170),
            TextSize=13,
            Font=Enum.Font.GothamMedium,
            BackgroundTransparency=1,
            BorderSizePixel=0
        },searchWrap)

        local clear = button(searchWrap,"×",UDim2.fromOffset(24,24),UDim2.new(1,-27,0,5))
        clear.Visible = false

        local undoButton,undoLabel=button(window,"Desfazer",px(96,34),px(323,15))
        symbol(undoButton,"Undo",8,8,rgb(255,179,184))
        undoLabel.Position=px(26,0)
        undoLabel.Size=px(66,34)
        undoLabel.TextSize=13
        undoButton.ZIndex=6

        local results = make("ScrollingFrame",{
            Name="SearchResults",
            Position=px(244,55),
            Size=UDim2.fromOffset(361,40),
            ScrollBarThickness=3,
            Visible=false,
            Active=true,
            ScrollingEnabled=true,
            ScrollingDirection=Enum.ScrollingDirection.Y,
            ClipsDescendants=true,
            BorderSizePixel=0,
            BackgroundColor3=Color3.fromRGB(13,7,12),
            ZIndex=20
        },window)

        round(results,8)

        make("UIStroke",{
            Color=Color3.fromRGB(134,35,52),
            Transparency=0.15,
            Thickness=1
        },results)

        local catalog, matches, choices = {}, {}, {}

        local function normalize(s)
            local out = string.lower(s)

            local plain = {
                ["á"]="a",
                ["à"]="a",
                ["ã"]="a",
                ["â"]="a",
                ["é"]="e",
                ["ê"]="e",
                ["í"]="i",
                ["ó"]="o",
                ["ô"]="o",
                ["õ"]="o",
                ["ú"]="u",
                ["ç"]="c",
                ["Á"]="a",
                ["Ã"]="a",
                ["É"]="e",
                ["Í"]="i",
                ["Ó"]="o",
                ["Õ"]="o",
                ["Ú"]="u",
                ["Ç"]="c",
                ["Ê"]="e",
                ["Â"]="a",
                ["Ô"]="o"
            }

            return (out:gsub("\195[\128-\191]",plain))
        end

        local function cancelPageTweens(page)
            local list = pageTweens[page]
            if not list then return end

            for _, tw in ipairs(list) do
                pcall(function() tw:Cancel() end)
            end

            pageTweens[page] = nil
        end

        -- Mantem a aba selecionada visivel dentro do scroll lateral.
        local function ensureTabVisible(item)
            if not item or not item.order or not navigation then return end

            local viewHeight = navigation.AbsoluteSize.Y
            if viewHeight <= 0 then return end

            local rowHeight = 43
            local top = (item.order - 1) * rowHeight
            local bottom = top + 38
            local currentY = navigation.CanvasPosition.Y
            local targetY = currentY

            if top < currentY then
                targetY = top
            elseif bottom > currentY + viewHeight then
                targetY = bottom - viewHeight
            end

            local totalHeight = math.max(0, #tabs * rowHeight - 5)
            targetY = math.clamp(targetY, 0, math.max(0, totalHeight - viewHeight))

            if math.abs(targetY - currentY) < 0.5 then return end

            if tabScrollTween then
                pcall(function() tabScrollTween:Cancel() end)
                tabScrollTween = nil
            end

            local ok, tw = pcall(function()
                return uiTweenService:Create(
                    navigation,
                    TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                    { CanvasPosition = Vector2.new(0, targetY) }
                )
            end)

            if ok and tw then
                tabScrollTween = tw
                tw:Play()
            end
        end

        local function selectPage(page, instant)
            cancelBind()

            local newIndex = nil

            for index,item in ipairs(tabs) do
                if item.page == page then
                    newIndex = index
                    break
                end
            end

            local previousPage, previousIndex = activePage, activePageIndex or 1
            local direction = (newIndex and newIndex < previousIndex) and -1 or 1
            local animate = not instant and previousPage ~= nil and previousPage ~= page and newIndex ~= nil

            for _,item in ipairs(tabs) do
                local chosen = item.page == page

                if chosen then
                    item.page.Visible = true
                    selectedTabName = item.name
                    item.paint(true, animate)
                else
                    item.page.Visible = false
                    item.paint(false, false)
                end
            end

            if page then
                cancelPageTweens(page)

                local scaleObject = pageScaleLookup[page]

                if animate then
                    -- Entrada suave: a pagina desliza na direcao da aba escolhida
                    -- e cresce levemente ate o tamanho final.
                    page.Position = px(direction * 18, 0)
                    if scaleObject then scaleObject.Scale = 0.985 end

                    local tweens = {}
                    local okPos, twPos = pcall(function()
                        return uiTweenService:Create(
                            page,
                            TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                            { Position = px(0, 0) }
                        )
                    end)

                    if okPos and twPos then
                        tweens[#tweens + 1] = twPos
                        twPos:Play()
                    else
                        page.Position = px(0, 0)
                    end

                    if scaleObject then
                        local okScale, twScale = pcall(function()
                            return uiTweenService:Create(
                                scaleObject,
                                TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                                { Scale = 1 }
                            )
                        end)

                        if okScale and twScale then
                            tweens[#tweens + 1] = twScale
                            twScale:Play()
                        else
                            scaleObject.Scale = 1
                        end
                    end

                    pageTweens[page] = tweens

                    task.delay(0.34, function()
                        if pageTweens[page] == tweens then
                            pageTweens[page] = nil
                        end
                    end)
                else
                    page.Position = px(0, 0)
                    if scaleObject then scaleObject.Scale = 1 end
                end
            end

            activePage, activePageIndex = page, newIndex

            if newIndex then
                for _,item in ipairs(tabs) do
                    if item.page == page then
                        ensureTabVisible(item)
                        break
                    end
                end
            end

            pcall(r6PreviewRefreshVisibility)
        end

        local function dismiss()
            results.Visible=false
            clear.Visible=false

            if UIS:GetFocusedTextBox()==query then
                query:ReleaseFocus()
            end

            if query.Text~="" then
                query.Text=""
            end
        end

        local function goTo(entry)
            if not entry then return end

            dismiss()
            selectPage(entry.page)
            entry.page.CanvasPosition=Vector2.new(0,math.max(0,entry.offset-6))

            local accent=entry.accent
            accent.BackgroundColor3=Color3.fromRGB(255,42,65)

            task.delay(1.1,function()
                if not closed and accent.Parent then
                    accent.BackgroundColor3=rgb(101,38,57)
                end
            end)
        end

        -- Alterna o painel pelo botao flutuante do MOBILE (e por outros atalhos externos).
        self.TogglePanel=function(force)
            if closed then return false end
            local target = force==nil and (not panelTargetVisible) or (force==true)
            endOpening()
            dismiss()
            cancelBind()
            return self._setPanelVisible(target)
        end

        local function searchPanel()
            local words = {}

            for word in string.gmatch(normalize(string.sub(query.Text,1,90)),"%S+") do
                words[#words+1]=word
            end

            clear.Visible=query.Text~=""
            results.Visible=#words>0
            table.clear(matches)

            if not results.Visible then return end

            for _,entry in ipairs(catalog) do
                local hit=true

                for _,word in ipairs(words) do
                    if not string.find(entry.index,word,1,true) then
                        hit=false
                        break
                    end
                end

                if hit then
                    matches[#matches+1]=entry
                end
            end

            local total=math.max(1,#matches)

            for i=1,total do
                local b=choices[i]

                if not b then
                    local index=i

                    b=button(results,"",UDim2.new(1,-14,0,32),UDim2.fromOffset(6,(i-1)*35+5))
                    activate(b,function()
                        goTo(matches[index])
                    end)

                    choices[i]=b
                end

                b.Text=matches[i] and matches[i].title or "Nenhuma opção encontrada"
                b.Visible=true
            end

            for i=total+1,#choices do
                choices[i].Visible=false
            end

            results.Size=UDim2.fromOffset(361,math.min(6,total)*35+8)
            results.CanvasSize=UDim2.fromOffset(0,total*35+8)
            results.CanvasPosition=Vector2.new(0,0)
        end

        on(query:GetPropertyChangedSignal("Text"),searchPanel)

        on(query.FocusLost,function(enter,input)
            if enter then
                goTo(matches[1])
            elseif input and input.KeyCode==Enum.KeyCode.Escape then
                dismiss()
            end
        end)

        activate(clear,dismiss)
        activate(undoButton,function()
            dismiss()
            cancelBind()
            undoChange()
        end)


        -- LKZ R6 LAYOUT STUDIO: janela demonstrativa independente do painel principal.
        -- A prévia reflete os toggles ativos e os mesmos presets usados pelo ESP existente.
        function OrionLib:CreateR6LayoutPreview(sharedState, sharedLayout, applyPosition, sharedCustomLayout, applyCustomPosition)
            if not root or not window then return function() end end

            if r6PreviewFrame and r6PreviewFrame.Parent then
                r6PreviewFrame:Destroy()
            end

            local frameWidth, frameHeight = 306, 420
            local canvasWidth, canvasHeight = 290, 250
            local previewWorkspace=game:GetService("Workspace")
            sharedCustomLayout=sharedCustomLayout or {}
            local resetPositions={health="Left",name="Top",identify="Top",distance="Top",tracer="Bottom"}
            local currentElementIndex = 1

            local elements = {
                {key="health", name="BARRA DE VIDA"},
                {key="name", name="NOME"},
                {key="identify", name="IDENTIFICAÇÃO"},
                {key="distance", name="DISTÂNCIA"},
                {key="tracer", name="TRACER"}
            }

            local positionNames = {
                Top="ACIMA",
                Bottom="ABAIXO",
                Left="ESQUERDA",
                Right="DIREITA"
            }

            local currentElement = function()
                return elements[currentElementIndex]
            end

            local studioTweenService=game:GetService("TweenService")
            local studioMotionTweens={}
            local function addStudioMotion(tween)
                table.insert(studioMotionTweens,tween)
                return tween
            end

            local function setStudioMotion(active)
                for _,tween in ipairs(studioMotionTweens) do
                    if active then
                        if tween.PlaybackState~=Enum.PlaybackState.Playing then
                            pcall(function() tween:Play() end)
                        end
                    else
                        pcall(function() tween:Pause() end)
                    end
                end
            end

            local frame = make("CanvasGroup",{
                Name="LKZ_R6_LayoutStudio",
                AnchorPoint=Vector2.new(0,0),
                Position=UDim2.fromOffset(0,0),
                Size=UDim2.fromOffset(frameWidth,frameHeight),
                BackgroundColor3=rgb(0,0,0),
                BackgroundTransparency=0,
                BorderSizePixel=0,
                GroupTransparency=1,
                Visible=false,
                Active=false,
                ZIndex=40
            },root)

            r6PreviewFrame = frame
            round(frame,14)

            -- No MOBILE a janela R6 reduz o necessario para caber inteira na tela.
            local function previewBaseScale()
                if not LKZ_IS_MOBILE then return 0.965 end
                local camera=previewWorkspace.CurrentCamera
                local viewport=camera and camera.ViewportSize
                if not viewport or viewport.X<=0 or viewport.Y<=0 then return 0.965 end
                return math.clamp(
                    math.min((viewport.X-16)/frameWidth,(viewport.Y-16)/frameHeight),
                    0.35,
                    0.965
                )
            end

            -- A janela independente usa a mesma base cromática e o mesmo fluxo animado do painel.
            local studioScale=make("UIScale",{Scale=previewBaseScale()},frame)
            local studioFrameEdge=edge(frame,rgb(255,96,95),0,1.4)
            local studioFramePulse=addStudioMotion(studioTweenService:Create(
                studioFrameEdge,
                TweenInfo.new(2.1,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                {Transparency=.34,Thickness=1.85}
            ))
            local studioRim=tint(studioFrameEdge,26,{
                {0,255,96,95},
                {.17,184,18,40},
                {.38,76,34,44},
                {.62,65,23,35},
                {.83,214,23,44},
                {1,255,105,93}
            })
            local studioBackdrop=make("Frame",{
                Name="AnimatedBackdrop",
                Position=UDim2.fromScale(0,0),
                Size=UDim2.fromScale(1,1),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                ClipsDescendants=true,
                Visible=false,
                Active=false,
                ZIndex=1
            },frame)

            local studioDivider=slab(frame,"Divider",8,36,290,1,white,.12,42)
            tint(studioDivider,0,{
                {0,116,13,29},
                {.11,255,49,60},
                {.27,122,18,35},
                {.6,62,33,44},
                {1,109,16,32}
            })
            local studioRunner=tint(
                slab(studioDivider,"RunningLight",0,0,290,1,rgb(255,177,149),0,2),
                0,
                nil,
                {{0,1},{.37,1},{.49,.42},{.5,0},{.51,.42},{.63,1},{1,1}}
            )

            local header = make("Frame",{
                Name="Header",
                Position=UDim2.fromOffset(1,1),
                Size=UDim2.new(1,-2,0,35),
                BackgroundColor3=rgb(35,9,18),
                BackgroundTransparency=.08,
                BorderSizePixel=0,
                ZIndex=41
            },frame)
            round(header,12)
            tint(header,0,{
                {0,80,8,26},
                {.5,32,8,18},
                {1,17,9,16}
            })

            local titleLabel = make("TextLabel",{
                Name="Title",
                Position=UDim2.fromOffset(12,5),
                Size=UDim2.new(1,-24,0,15),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Font=Enum.Font.GothamBlack,
                Text="LKZ  /  R6 LAYOUT STUDIO",
                TextSize=11,
                TextColor3=rgb(255,225,231),
                TextXAlignment=Enum.TextXAlignment.Left,
                ZIndex=43
            },header)

            local subtitle = make("TextLabel",{
                Name="Subtitle",
                Position=UDim2.fromOffset(12,20),
                Size=UDim2.new(1,-24,0,11),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Font=Enum.Font.GothamMedium,
                Text="PRÉVIA VISUAL • POSIÇÕES COMPARTILHADAS",
                TextSize=8,
                TextColor3=rgb(225,130,148),
                TextXAlignment=Enum.TextXAlignment.Left,
                ZIndex=43
            },header)

            local headerAccent=slab(header,"HeaderAccent",12,33,270,1,rgb(255,62,82),.08,44)
            local headerAccentGradient=tint(headerAccent,0,nil,{
                {0,1},{.42,.72},{.5,.08},{.58,.72},{1,1}
            })
            addStudioMotion(studioTweenService:Create(
                headerAccentGradient,
                TweenInfo.new(2.7,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                {Offset=Vector2.new(1,0)}
            ))

            local dragHint=make("TextLabel",{
                Name="DragHint",
                Position=UDim2.new(1,-57,0,5),
                Size=UDim2.fromOffset(45,11),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Font=Enum.Font.GothamBold,
                Text="MOVER",
                TextSize=7,
                TextColor3=rgb(255,126,145),
                TextTransparency=.15,
                TextXAlignment=Enum.TextXAlignment.Right,
                Active=false,
                ZIndex=44
            },header)

            header.Active=true

            local studioTitleShine=tint(titleLabel,87,{
                {0,149,0,21},
                {.17,255,72,75},
                {.22,255,202,179},
                {.33,255,87,81},
                {.48,255,32,45},
                {.51,158,0,24},
                {.69,229,4,37},
                {.79,255,90,75},
                {1,127,0,21}
            })
            local dragHintGradient=tint(dragHint,0,{
                {0,255,104,126},
                {.5,255,225,214},
                {1,255,67,91}
            })
            addStudioMotion(studioTweenService:Create(
                dragHintGradient,
                TweenInfo.new(2.4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                {Offset=Vector2.new(.85,0)}
            ))

            local function studioShine(t)
                studioTitleShine.Offset=Vector2.new(
                    -1+2*math.min(1,((t+.12)%4.8)/1.18),
                    0
                )
            end

            -- A prévia R6 usa fundo sólido; não renderiza fitas, ondas ou reflexos diagonais.

            local canvas = make("Frame",{
                Name="R6PreviewCanvas",
                Position=UDim2.fromOffset(8,42),
                Size=UDim2.fromOffset(canvasWidth,canvasHeight),
                BackgroundColor3=rgb(0,0,0),
                BackgroundTransparency=0,
                BorderSizePixel=0,
                ClipsDescendants=true,
                ZIndex=45
            },frame)
            round(canvas,10)
            local canvasEdge=edge(canvas,rgb(140,41,59),.34,1)
            tint(canvasEdge,0,{
                {0,255,55,83},
                {.5,255,205,187},
                {1,154,10,37}
            })
            addStudioMotion(studioTweenService:Create(
                canvasEdge,
                TweenInfo.new(1.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                {Transparency=.72,Thickness=1.7}
            ))

            local liveBadge=make("Frame",{
                Name="LivePreviewBadge",
                Position=UDim2.new(1,-78,0,7),
                Size=UDim2.fromOffset(69,17),
                BackgroundColor3=rgb(33,8,17),
                BackgroundTransparency=.08,
                BorderSizePixel=0,
                ZIndex=53
            },canvas)
            round(liveBadge,6)
            local liveBadgeEdge=edge(liveBadge,rgb(255,66,91),.35,.8)
            tint(liveBadge,0,{
                {0,66,8,23},
                {.5,28,8,18},
                {1,66,8,23}
            })
            local liveDot=make("Frame",{
                Name="LiveIndicator",
                Position=UDim2.fromOffset(7,6),
                Size=UDim2.fromOffset(5,5),
                BackgroundColor3=rgb(255,67,92),
                BorderSizePixel=0,
                ZIndex=54
            },liveBadge)
            round(liveDot,4)
            addStudioMotion(studioTweenService:Create(
                liveDot,
                TweenInfo.new(.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                {BackgroundTransparency=.72}
            ))
            addStudioMotion(studioTweenService:Create(
                liveBadgeEdge,
                TweenInfo.new(1.5,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                {Transparency=.78}
            ))
            local liveText=make("TextLabel",{
                Name="LiveText",
                Position=UDim2.fromOffset(17,1),
                Size=UDim2.fromOffset(48,15),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Font=Enum.Font.GothamBold,
                Text="PREVIEW",
                TextSize=7,
                TextColor3=rgb(255,201,211),
                TextXAlignment=Enum.TextXAlignment.Left,
                ZIndex=54
            },liveBadge)
            tint(liveText,0,{
                {0,255,230,222},
                {1,255,93,117}
            })

            local model = make("Frame",{
                Name="R6Container",
                Size=UDim2.fromOffset(200,250),
                Position=UDim2.fromOffset(canvasWidth*.5,160),
                AnchorPoint=Vector2.new(.5,.5),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                ZIndex=60
            },canvas)

            local modelScale=make("UIScale",{Scale=.68},model)
            addStudioMotion(studioTweenService:Create(
                model,
                TweenInfo.new(2.5,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                {Position=UDim2.fromOffset(canvasWidth*.5,157)}
            ))

            local bodyStrokes={}
            local function createBodyPart(name,size,position,isHead)
                local partFrame = make("Frame",{
                    Name=name,
                    Size=size,
                    Position=position,
                    BackgroundColor3=Color3.fromRGB(255,255,255),
                    BackgroundTransparency=.04,
                    BorderSizePixel=0,
                    ZIndex=61
                },model)

                local stroke = make("UIStroke",{
                    Color=Color3.fromRGB(0,0,0),
                    Thickness=2.5,
                    ApplyStrokeMode=Enum.ApplyStrokeMode.Border
                },partFrame)
                bodyStrokes[#bodyStrokes+1]=stroke

                if isHead then
                    make("UICorner",{
                        CornerRadius=UDim.new(.28,0)
                    },partFrame)
                end

                return partFrame
            end

            local head = createBodyPart("Head",UDim2.fromOffset(58,52),UDim2.fromOffset(71,0),true)
            local torso = createBodyPart("Torso",UDim2.fromOffset(100,98),UDim2.fromOffset(50,54),false)
            local leftArm = createBodyPart("LeftArm",UDim2.fromOffset(48,98),UDim2.fromOffset(0,54),false)
            local rightArm = createBodyPart("RightArm",UDim2.fromOffset(48,98),UDim2.fromOffset(152,54),false)
            local leftLeg = createBodyPart("LeftLeg",UDim2.fromOffset(49,96),UDim2.fromOffset(50,154),false)
            local rightLeg = createBodyPart("RightLeg",UDim2.fromOffset(49,96),UDim2.fromOffset(101,154),false)

            local chestTag = make("TextLabel",{
                Name="RedBlackChromeTag",
                Size=UDim2.fromScale(.85,.4),
                Position=UDim2.fromScale(.5,.5),
                AnchorPoint=Vector2.new(.5,.5),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Text="lkz",
                Font=Enum.Font.GothamBold,
                TextSize=22,
                TextColor3=Color3.fromRGB(255,255,255),
                TextTransparency=.04,
                ZIndex=64
            },torso)

            local chestStroke = make("UIStroke",{
                Color=Color3.fromRGB(255,30,50),
                Thickness=1.2,
                Transparency=.55
            },chestTag)

            local chromeGradient = make("UIGradient",{
                Rotation=25,
                Color=ColorSequence.new({
                    ColorSequenceKeypoint.new(0,Color3.fromRGB(15,15,18)),
                    ColorSequenceKeypoint.new(.32,Color3.fromRGB(140,10,20)),
                    ColorSequenceKeypoint.new(.5,Color3.fromRGB(255,55,75)),
                    ColorSequenceKeypoint.new(.68,Color3.fromRGB(140,10,20)),
                    ColorSequenceKeypoint.new(1,Color3.fromRGB(15,15,18))
                }),
                Offset=Vector2.new(-1,0)
            },chestTag)

            local TweenService = game:GetService("TweenService")
            local sweepTween = TweenService:Create(
                chromeGradient,
                TweenInfo.new(3.2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,false,1.2),
                {Offset=Vector2.new(1,0)}
            )

            local glowTween = TweenService:Create(
                chestStroke,
                TweenInfo.new(2.2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                {Transparency=.82}
            )

            local function demoText(name,textValue,width,height,color,size)
                return make("TextLabel",{
                    Name=name,
                    Size=UDim2.fromOffset(width,height),
                    AnchorPoint=Vector2.new(.5,.5),
                    BackgroundTransparency=1,
                    BorderSizePixel=0,
                    Text=textValue,
                    TextColor3=color or rgb(255,245,247),
                    TextStrokeColor3=rgb(0,0,0),
                    TextStrokeTransparency=.35,
                    Font=Enum.Font.GothamBold,
                    TextSize=size or 10,
                    TextXAlignment=Enum.TextXAlignment.Center,
                    TextYAlignment=Enum.TextYAlignment.Center,
                    Visible=false,
                    Active=true,
                    ZIndex=66
                },canvas)
            end

            local namePreview = demoText("PreviewName","Jogador Exemplo",126,15,rgb(255,245,247),10)
            local identifyPreview = demoText("PreviewIdentify","INIMIGO",100,14,rgb(255,85,93),9)
            local distancePreview = demoText("PreviewDistance","125 studs",110,14,rgb(235,226,232),9)
            local healthValuePreview = demoText("PreviewHealthValue","74 / 100 HP",86,14,rgb(255,255,255),9)

            local healthBarPreview = make("Frame",{
                Name="PreviewHealthBar",
                Size=UDim2.fromOffset(58,5),
                AnchorPoint=Vector2.new(.5,.5),
                BackgroundColor3=rgb(25,25,30),
                BorderSizePixel=0,
                Visible=false,
                Active=true,
                ZIndex=66
            },canvas)
            round(healthBarPreview,3)
            local healthOutline=edge(healthBarPreview,rgb(0,0,0),.12,1)

            local healthFillPreview = make("Frame",{
                Name="PreviewHealthFill",
                Size=UDim2.fromScale(.74,1),
                BackgroundColor3=rgb(104,226,91),
                BorderSizePixel=0,
                ZIndex=67
            },healthBarPreview)
            round(healthFillPreview,3)

            local tracerPreview = make("Frame",{
                Name="PreviewTracer",
                Size=UDim2.fromOffset(1,1),
                AnchorPoint=Vector2.new(.5,.5),
                BackgroundColor3=rgb(255,65,90),
                BackgroundTransparency=.12,
                BorderSizePixel=0,
                Visible=false,
                ZIndex=65
            },canvas)

            local tracerHandle=make("Frame",{
                Name="TracerDragHandle",
                Size=UDim2.fromOffset(11,11),
                AnchorPoint=Vector2.new(.5,.5),
                Position=UDim2.fromOffset(canvasWidth*.5,canvasHeight-3),
                BackgroundColor3=rgb(255,75,105),
                BorderSizePixel=0,
                Active=true,
                Visible=false,
                ZIndex=68
            },canvas)
            round(tracerHandle,6)
            local tracerHandleOutline=edge(tracerHandle,rgb(255,232,235),.08,1.1)
            addStudioMotion(studioTweenService:Create(
                tracerHandle,
                TweenInfo.new(.85,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                {BackgroundTransparency=.35}
            ))

            local skeletonLines = {}
            local function createSkeletonLine(a,b)
                local delta=b-a
                local line=make("Frame",{
                    Name="R6SkeletonLine",
                    AnchorPoint=Vector2.new(.5,.5),
                    Position=UDim2.fromOffset((a.X+b.X)*.5,(a.Y+b.Y)*.5),
                    Size=UDim2.fromOffset(delta.Magnitude,2),
                    Rotation=math.deg(math.atan2(delta.Y,delta.X)),
                    BackgroundColor3=rgb(255,55,78),
                    BackgroundTransparency=.06,
                    BorderSizePixel=0,
                    Visible=false,
                    ZIndex=63
                },model)
                round(line,2)
                skeletonLines[#skeletonLines+1]=line
            end

            createSkeletonLine(Vector2.new(100,49),Vector2.new(100,103))
            createSkeletonLine(Vector2.new(100,103),Vector2.new(24,103))
            createSkeletonLine(Vector2.new(100,103),Vector2.new(176,103))
            createSkeletonLine(Vector2.new(100,103),Vector2.new(75,154))
            createSkeletonLine(Vector2.new(100,103),Vector2.new(125,154))
            createSkeletonLine(Vector2.new(75,154),Vector2.new(75,226))
            createSkeletonLine(Vector2.new(125,154),Vector2.new(125,226))

            local elementButton,elementCaption,elementBorder,elementWash = button(
                frame,
                "ELEMENTO  ‹  BARRA DE VIDA  ›",
                UDim2.fromOffset(286,29),
                UDim2.fromOffset(10,300)
            )
            elementButton.ZIndex=50
            elementCaption.ZIndex=51
            elementCaption.TextSize=10
            elementCaption.Font=Enum.Font.GothamBold

            local positionButton,positionCaption,positionBorder,positionWash = button(
                frame,
                "POSIÇÃO  ‹  ACIMA  ›",
                UDim2.fromOffset(286,29),
                UDim2.fromOffset(10,334)
            )
            positionButton.ZIndex=50
            positionCaption.ZIndex=51
            positionCaption.TextSize=10
            positionCaption.Font=Enum.Font.GothamBold

            elementButton.Visible=false
            elementButton.Active=false
            positionButton.Visible=false
            positionButton.Active=false

            local resetButton,resetCaption,resetBorder,resetWash = button(
                frame,
                "RESTAURAR POSIÇÕES PADRÃO",
                UDim2.fromOffset(286,28),
                UDim2.fromOffset(10,306)
            )
            resetButton.ZIndex=50
            resetCaption.ZIndex=51
            resetCaption.TextSize=9
            resetCaption.Font=Enum.Font.GothamBold

            local function polishStudioButton(control,caption,border,wash,accent)
                control.AutoButtonColor=false
                local scale=make("UIScale",{Scale=1},control)
                local textGradient=tint(caption,0,{
                    {0,255,238,231},
                    {.48,255,96,119},
                    {1,255,174,176}
                })
                addStudioMotion(studioTweenService:Create(
                    textGradient,
                    TweenInfo.new(3.1,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                    {Offset=Vector2.new(.72,0)}
                ))

                local scaleTween,borderTween,washTween
                local hovered=false

                local function transition(active)
                    hovered=active
                    if scaleTween then pcall(function() scaleTween:Cancel() end) end
                    if borderTween then pcall(function() borderTween:Cancel() end) end
                    if washTween then pcall(function() washTween:Cancel() end) end

                    local duration=active and .16 or .2
                    local easing=active and Enum.EasingStyle.Quart or Enum.EasingStyle.Sine
                    scaleTween=studioTweenService:Create(
                        scale,
                        TweenInfo.new(duration,easing,Enum.EasingDirection.Out),
                        {Scale=active and 1.025 or 1}
                    )
                    borderTween=studioTweenService:Create(
                        border,
                        TweenInfo.new(duration,easing,Enum.EasingDirection.Out),
                        {Transparency=active and .12 or .58,Thickness=active and 1.35 or 1}
                    )
                    washTween=studioTweenService:Create(
                        wash,
                        TweenInfo.new(duration,easing,Enum.EasingDirection.Out),
                        {Offset=active and Vector2.new(.24,0) or Vector2.new(0,0)}
                    )
                    scaleTween:Play()
                    borderTween:Play()
                    washTween:Play()
                end

                on(control.MouseEnter,function() transition(true) end)
                on(control.MouseLeave,function() transition(false) end)
                on(control.MouseButton1Down,function()
                    if scaleTween then pcall(function() scaleTween:Cancel() end) end
                    scaleTween=studioTweenService:Create(
                        scale,
                        TweenInfo.new(.07,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                        {Scale=.975}
                    )
                    scaleTween:Play()
                end)
                on(control.MouseButton1Up,function()
                    transition(hovered)
                end)
            end

            polishStudioButton(resetButton,resetCaption,resetBorder,resetWash,255)

            local dragInstruction=make("TextLabel",{
                Name="DragInstruction",
                Position=UDim2.fromOffset(10,344),
                Size=UDim2.new(1,-20,0,30),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Text=LKZ_IS_MOBILE
                    and "TOQUE E ARRASTE OS ELEMENTOS NA PRÉVIA\nSOLTE PARA APLICAR AO ESP"
                    or "CLIQUE E ARRASTE OS ELEMENTOS NA PRÉVIA\nSOLTE PARA APLICAR AO ESP",
                Font=Enum.Font.GothamBold,
                TextSize=8,
                TextColor3=rgb(255,168,182),
                TextXAlignment=Enum.TextXAlignment.Center,
                TextYAlignment=Enum.TextYAlignment.Center,
                ZIndex=56
            },frame)

            local footer = make("TextLabel",{
                Name="PreviewFooter",
                Position=UDim2.fromOffset(10,397),
                Size=UDim2.new(1,-20,0,13),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Text="ARRASTE • POSIÇÃO LIVRE • PERFIL SALVO",
                Font=Enum.Font.GothamMedium,
                TextSize=8,
                TextColor3=rgb(190,151,164),
                TextXAlignment=Enum.TextXAlignment.Center,
                ZIndex=50
            },frame)

            local footerLine=slab(frame,"FooterAccent",18,394,270,1,rgb(255,74,91),.22,49)
            local footerGradient=tint(footerLine,0,nil,{
                {0,1},{.44,.22},{.5,0},{.56,.22},{1,1}
            })
            addStudioMotion(studioTweenService:Create(
                footerGradient,
                TweenInfo.new(2.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
                {Offset=Vector2.new(1,0)}
            ))

            local function placeDemoText(object,key,slot,width)
                local baseX,baseY=canvasWidth*.5,75
                local custom=sharedCustomLayout[key]
                local x,y=baseX,baseY
                if custom then
                    x,y=baseX+custom.x,baseY+custom.y
                else
                    local side=sharedLayout[key] or "Top"
                    local offsets={[0]=9,[1]=25,[2]=66}
                    local offset=offsets[slot] or (22+slot*16)
                    if side=="Top" then y=baseY-offset
                    elseif side=="Bottom" then y=baseY+offset
                    elseif side=="Left" then x=baseX-(width*.5+12); y=baseY+(slot-1)*17
                    elseif side=="Right" then x=baseX+(width*.5+12); y=baseY+(slot-1)*17 end
                end
                object.Position=UDim2.fromOffset(x,y)
            end

            local function placeHealthDemo(side)
                local baseX,baseY=canvasWidth*.5,75
                local custom=sharedCustomLayout.health
                side=custom and custom.side or side or "Left"
                local vertical=side=="Left" or side=="Right"
                local x,y=baseX,baseY

                if custom then
                    x,y=baseX+custom.x,baseY+custom.y
                elseif side=="Left" then
                    x,y=baseX-76,baseY+80
                elseif side=="Right" then
                    x,y=baseX+76,baseY+80
                elseif side=="Top" then
                    y=baseY-41
                else
                    y=baseY+41
                end

                if vertical then
                    healthBarPreview.Size=UDim2.fromOffset(8,170)
                    healthFillPreview.AnchorPoint=Vector2.new(0,1)
                    healthFillPreview.Position=UDim2.new(0,0,1,0)
                    healthFillPreview.Size=UDim2.new(1,0,.74,0)
                    healthValuePreview.Position=UDim2.fromOffset(x,y-96)
                else
                    healthBarPreview.Size=UDim2.fromOffset(64,6)
                    healthFillPreview.AnchorPoint=Vector2.new(0,0)
                    healthFillPreview.Position=UDim2.new(0,0,0,0)
                    healthFillPreview.Size=UDim2.new(.74,0,1,0)
                    healthValuePreview.Position=UDim2.fromOffset(x,y+(side=="Top" and -11 or 11))
                end

                healthBarPreview.Position=UDim2.fromOffset(x,y)
            end

            local function setPreviewLine(object,a,b)
                local delta=b-a
                object.Position=UDim2.fromOffset((a.X+b.X)*.5,(a.Y+b.Y)*.5)
                object.Size=UDim2.fromOffset(math.max(1,delta.Magnitude),math.max(1,sharedState.lineThickness or 2))
                object.Rotation=math.deg(math.atan2(delta.Y,delta.X))
            end

            local function getTracerAnchor()
                local custom=sharedCustomLayout.tracer
                if custom then
                    return Vector2.new(math.clamp(custom.x,0,1)*canvasWidth,math.clamp(custom.y,0,1)*canvasHeight)
                end
                local side=sharedLayout.tracer or "Bottom"
                if side=="Top" then return Vector2.new(canvasWidth*.5,3)
                elseif side=="Left" then return Vector2.new(3,canvasHeight*.5)
                elseif side=="Right" then return Vector2.new(canvasWidth-3,canvasHeight*.5) end
                return Vector2.new(canvasWidth*.5,canvasHeight-3)
            end

            local function refreshTracerPreview(originOverride)
                local origin=originOverride or getTracerAnchor()
                local target=Vector2.new(canvasWidth*.5,75)
                setPreviewLine(tracerPreview,origin,target)
                tracerHandle.Position=UDim2.fromOffset(origin.X,origin.Y)
            end

            local function refreshPreviewRGB()
                local previewHue=Color3.fromHSV((os.clock()*(sharedState.speed or .2))%1,1,1)
                local outlineColor=sharedState.esp and previewHue or rgb(0,0,0)
                local skeletonColor=sharedState.espRGB and previewHue or rgb(255,55,78)

                for _,stroke in ipairs(bodyStrokes) do
                    stroke.Color=outlineColor
                end
                for _,line in ipairs(skeletonLines) do
                    line.BackgroundColor3=skeletonColor
                end
                tracerPreview.BackgroundColor3=sharedState.espRGB and previewHue or rgb(255,65,90)
                tracerHandle.BackgroundColor3=sharedState.espRGB and previewHue or rgb(255,75,105)
            end

            local rgbBudget=0
            on(game:GetService("RunService").Heartbeat,function(dt)
                if not frame.Visible then return end
                rgbBudget=rgbBudget+dt
                if rgbBudget<1/30 then return end
                rgbBudget=rgbBudget%(1/30)
                refreshPreviewRGB()
            end)

            local function refresh()
                if not frame or not frame.Parent then return end

                local nameEnabled=sharedState.names==true
                local identifyEnabled=sharedState.identify==true
                local distanceEnabled=sharedState.distance==true
                local healthEnabled=sharedState.health==true
                local tracerEnabled=sharedState.tracer==true

                namePreview.Visible=nameEnabled
                identifyPreview.Visible=identifyEnabled
                distancePreview.Visible=distanceEnabled
                healthBarPreview.Visible=healthEnabled
                healthValuePreview.Visible=healthEnabled
                tracerPreview.Visible=tracerEnabled
                tracerHandle.Visible=tracerEnabled

                for _,line in ipairs(skeletonLines) do
                    line.Visible=sharedState.skeleton==true
                    line.Size=UDim2.fromOffset(line.Size.X.Offset,math.max(1,sharedState.lineThickness or 2))
                end
                refreshPreviewRGB()
                tracerPreview.Size=UDim2.fromOffset(1,math.max(1,sharedState.lineThickness or 2))

                placeDemoText(namePreview,"name",0,126)
                placeDemoText(identifyPreview,"identify",1,100)
                placeDemoText(distancePreview,"distance",2,110)
                placeHealthDemo(sharedLayout.health or "Left")
                if tracerEnabled then
                    refreshTracerPreview()
                end

                local selected=currentElement()
                local selectedPosition=sharedLayout[selected.key] or "Top"
                elementCaption.Text="ELEMENTO  ‹  "..selected.name.."  ›"
                positionCaption.Text="POSIÇÃO  ‹  "..(positionNames[selectedPosition] or "ACIMA").."  ›"

                local opacity=1-math.clamp(sharedState.espOpacity or 1,0,1)
                namePreview.TextTransparency=opacity
                identifyPreview.TextTransparency=opacity
                distancePreview.TextTransparency=opacity
                healthValuePreview.TextTransparency=opacity
                healthBarPreview.BackgroundTransparency=opacity
                healthFillPreview.BackgroundTransparency=opacity
                tracerPreview.BackgroundTransparency=opacity
                for _,line in ipairs(skeletonLines) do
                    line.BackgroundTransparency=opacity
                end
            end

            local studioUserOffset=nil
            local studioDragging=false
            local studioDragStart=nil
            local studioDragOrigin=nil
            local studioDragInput=nil
            local studioVisibilityTarget=false
            local studioTransition=nil
            local studioScaleTransition=nil
            local studioTransitionConnection=nil
            local function clampStudioPosition(x,y)
                local camera=previewWorkspace.CurrentCamera
                local viewport=camera and camera.ViewportSize
                if not viewport then return x,y end

                local frameVisualWidth,frameVisualHeight=frameWidth,frameHeight
                if LKZ_IS_MOBILE then
                    local scale=previewBaseScale()
                    frameVisualWidth,frameVisualHeight=frameWidth*scale,frameHeight*scale
                end

                x=math.clamp(x,8,math.max(8,viewport.X-frameVisualWidth-8))
                y=math.clamp(y,8,math.max(8,viewport.Y-frameVisualHeight-8))
                return x,y
            end

            local function updatePosition()
                if not frame or not frame.Parent or not window then return end
                local camera=previewWorkspace.CurrentCamera
                local viewport=camera and camera.ViewportSize
                if not viewport then return end

                local panelPosition=window.AbsolutePosition
                local frameVisualWidth,frameVisualHeight=frameWidth,frameHeight
                if LKZ_IS_MOBILE then
                    local scale=previewBaseScale()
                    frameVisualWidth,frameVisualHeight=frameWidth*scale,frameHeight*scale
                end

                if LKZ_IS_MOBILE and studioVisibilityTarget and not studioTransition then
                    studioScale.Scale=previewBaseScale()
                end

                local x,y

                if studioUserOffset then
                    x=panelPosition.X+studioUserOffset.X
                    y=panelPosition.Y+studioUserOffset.Y
                else
                    x=panelPosition.X+window.AbsoluteSize.X+12

                    if x+frameVisualWidth>viewport.X-8 then
                        local left=panelPosition.X-frameVisualWidth-12
                        if left>=8 then
                            x=left
                        else
                            x=math.max(8,viewport.X-frameVisualWidth-8)
                        end
                    end

                    y=panelPosition.Y+(window.AbsoluteSize.Y-frameVisualHeight)*.5
                end

                x,y=clampStudioPosition(x,y)
                if not studioDragging then
                    frame.Position=UDim2.fromOffset(x,y)
                end

                return Vector2.new(x,y)
            end

            local function cancelStudioTransition()
                if studioTransitionConnection then
                    studioTransitionConnection:Disconnect()
                    studioTransitionConnection=nil
                end
                if studioTransition then
                    pcall(function() studioTransition:Cancel() end)
                    studioTransition=nil
                end
                if studioScaleTransition then
                    pcall(function() studioScaleTransition:Cancel() end)
                    studioScaleTransition=nil
                end
            end

            local function studioPanelCorner(targetPosition)
                local panelPosition=window.AbsolutePosition
                local panelSize=window.AbsoluteSize
                local opensToRight=targetPosition.X>=panelPosition.X+panelSize.X*.5
                local x=opensToRight and (panelPosition.X+panelSize.X-18)
                    or (panelPosition.X-frameWidth+18)
                local y=panelPosition.Y+panelSize.Y-58
                local clampedX,clampedY=clampStudioPosition(x,y)
                return Vector2.new(clampedX,clampedY),opensToRight
            end

            local function animateStudioVisibility(visible)
                if visible==studioVisibilityTarget then
                    if visible then updatePosition() end
                    return
                end

                studioVisibilityTarget=visible
                cancelStudioTransition()

                if visible then
                    local target=updatePosition()
                    if not target then return end

                    local baseScale=previewBaseScale()
                    setStudioMotion(true)
                    studioBackdrop.Visible=true
                    if not frame.Visible then
                        frame.Visible=true
                        frame.GroupTransparency=1
                        local origin,opensToRight=studioPanelCorner(target)
                        frame.Position=UDim2.fromOffset(origin.X,origin.Y)
                        frame.Rotation=0
                        studioScale.Scale=.78*baseScale
                    end

                    local info=TweenInfo.new(.62,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
                    studioTransition=studioTweenService:Create(frame,info,{
                        GroupTransparency=0,
                        Position=UDim2.fromOffset(target.X,target.Y),
                        Rotation=0
                    })
                    studioScaleTransition=studioTweenService:Create(studioScale,info,{Scale=baseScale})
                else
                    if not frame.Visible then
                        studioBackdrop.Visible=false
                        setStudioMotion(false)
                        return
                    end

                    local current=frame.AbsolutePosition
                    local origin,opensToRight=studioPanelCorner(Vector2.new(current.X,current.Y))
                    local baseScale=previewBaseScale()
                    local info=TweenInfo.new(.42,Enum.EasingStyle.Quint,Enum.EasingDirection.In)
                    studioTransition=studioTweenService:Create(frame,info,{
                        GroupTransparency=1,
                        Position=UDim2.fromOffset(origin.X,origin.Y),
                        Rotation=0
                    })
                    studioScaleTransition=studioTweenService:Create(studioScale,info,{Scale=.78*baseScale})
                end

                local activeTween=studioTransition
                studioTransitionConnection=activeTween.Completed:Connect(function(playbackState)
                    if studioTransitionConnection then
                        studioTransitionConnection:Disconnect()
                        studioTransitionConnection=nil
                    end

                    if studioTransition~=activeTween then return end
                    studioTransition=nil
                    studioScaleTransition=nil

                    if playbackState==Enum.PlaybackState.Completed then
                        if studioVisibilityTarget then
                            frame.GroupTransparency=0
                        else
                            frame.Visible=false
                            studioBackdrop.Visible=false
                            setStudioMotion(false)
                        end
                    end
                end)

                studioTransition:Play()
                studioScaleTransition:Play()
            end

            local layoutDragging=nil

            local function clampPreviewPoint(object,x,y)
                local abs=object.AbsoluteSize
                local halfX=math.max(4,(abs.X>0 and abs.X or object.Size.X.Offset)*.5)
                local halfY=math.max(4,(abs.Y>0 and abs.Y or object.Size.Y.Offset)*.5)
                return math.clamp(x,halfX+3,canvasWidth-halfX-3),
                    math.clamp(y,halfY+3,canvasHeight-halfY-3)
            end

            local function attachLayoutDrag(object,key)
                object.Active=true
                local outline=edge(object,rgb(255,88,115),.78,.9)
                local scale=make("UIScale",{Scale=1},object)

                on(object.MouseEnter,function()
                    if not layoutDragging then outline.Transparency=.22 end
                end)
                on(object.MouseLeave,function()
                    if not layoutDragging then outline.Transparency=.78 end
                end)
                on(object.InputBegan,function(input)
                    if input.UserInputType~=Enum.UserInputType.MouseButton1
                        and input.UserInputType~=Enum.UserInputType.Touch then return end
                    if not object.Visible or studioDragging or layoutDragging then return end

                    layoutDragging={
                        key=key,object=object,outline=outline,scale=scale,input=input,
                        pointer=Vector2.new(input.Position.X,input.Position.Y),
                        origin=Vector2.new(object.Position.X.Offset,object.Position.Y.Offset)
                    }
                    outline.Transparency=.04
                    studioTweenService:Create(
                        scale,
                        TweenInfo.new(.12,Enum.EasingStyle.Back,Enum.EasingDirection.Out),
                        {Scale=1.08}
                    ):Play()
                    dragInstruction.Text="ARRASTE "..string.upper(key).." • SOLTE PARA SALVAR"
                end)
            end

            attachLayoutDrag(healthBarPreview,"health")
            attachLayoutDrag(namePreview,"name")
            attachLayoutDrag(identifyPreview,"identify")
            attachLayoutDrag(distancePreview,"distance")
            attachLayoutDrag(tracerHandle,"tracer")

            local function updateLayoutDrag(input)
                local drag=layoutDragging
                if not drag then return end
                if input.UserInputType~=Enum.UserInputType.MouseMovement
                    and input.UserInputType~=Enum.UserInputType.Touch then return end
                if input.UserInputType==Enum.UserInputType.Touch and drag.input~=input then return end

                local delta=Vector2.new(input.Position.X,input.Position.Y)-drag.pointer
                if LKZ_IS_MOBILE then
                    local previewScale=math.max(studioScale.Scale,0.1)
                    delta=delta/previewScale
                end
                local x,y=clampPreviewPoint(drag.object,drag.origin.X+delta.X,drag.origin.Y+delta.Y)
                drag.object.Position=UDim2.fromOffset(x,y)

                if drag.key=="health" then
                    local custom=sharedCustomLayout.health
                    local side=custom and custom.side or sharedLayout.health or "Left"
                    local vertical=side=="Left" or side=="Right"
                    healthValuePreview.Position=UDim2.fromOffset(x,y-(vertical and 96 or 11))
                elseif drag.key=="tracer" then
                    refreshTracerPreview(Vector2.new(x,y))
                end
            end

            local function finishLayoutDrag()
                local drag=layoutDragging
                if not drag then return end
                layoutDragging=nil
                local position=drag.object.Position

                if type(applyCustomPosition)=="function" then
                    if drag.key=="tracer" then
                        applyCustomPosition("tracer",
                            math.clamp(position.X.Offset/canvasWidth,0,1),
                            math.clamp(position.Y.Offset/canvasHeight,0,1))
                    else
                        applyCustomPosition(drag.key,
                            position.X.Offset-canvasWidth*.5,
                            position.Y.Offset-75)
                    end
                end

                drag.outline.Transparency=.48
                studioTweenService:Create(
                    drag.scale,
                    TweenInfo.new(.2,Enum.EasingStyle.Back,Enum.EasingDirection.Out),
                    {Scale=1}
                ):Play()
                dragInstruction.Text="POSIÇÃO SALVA NO ESP"
            end

            -- Arraste pelo cabeçalho. A posição fica memorizada em relação ao painel
            -- para continuar acompanhando o painel principal quando ele for movido.
            on(header.InputBegan,function(input)
                if input.UserInputType~=Enum.UserInputType.MouseButton1
                    and input.UserInputType~=Enum.UserInputType.Touch then return end

                cancelStudioTransition()
                studioVisibilityTarget=true
                frame.GroupTransparency=0
                studioScale.Scale=LKZ_IS_MOBILE and previewBaseScale() or 1
                studioDragging=true
                studioDragInput=input
                studioDragStart=Vector2.new(input.Position.X,input.Position.Y)
                studioDragOrigin=Vector2.new(frame.AbsolutePosition.X,frame.AbsolutePosition.Y)
            end)

            on(UIS.InputChanged,function(input)
                if layoutDragging then
                    updateLayoutDrag(input)
                    return
                end
                if not studioDragging or not studioDragStart or not studioDragOrigin then return end
                if input.UserInputType~=Enum.UserInputType.MouseMovement
                    and input.UserInputType~=Enum.UserInputType.Touch then return end
                if input.UserInputType==Enum.UserInputType.Touch and studioDragInput~=input then return end

                local pointer=Vector2.new(input.Position.X,input.Position.Y)
                local delta=pointer-studioDragStart
                local x,y=clampStudioPosition(
                    studioDragOrigin.X+delta.X,
                    studioDragOrigin.Y+delta.Y
                )
                frame.Position=UDim2.fromOffset(x,y)
            end)

            on(UIS.InputEnded,function(input)
                if input.UserInputType~=Enum.UserInputType.MouseButton1
                    and input.UserInputType~=Enum.UserInputType.Touch then return end

                local isTouch=input.UserInputType==Enum.UserInputType.Touch

                if layoutDragging and (not isTouch or layoutDragging.input==input) then
                    finishLayoutDrag()
                end
                if not studioDragging then return end
                if isTouch and studioDragInput~=input then return end

                studioDragging=false
                studioDragInput=nil
                local current=frame.AbsolutePosition
                local x,y=clampStudioPosition(current.X,current.Y)
                frame.Position=UDim2.fromOffset(x,y)

                local panelPosition=window.AbsolutePosition
                studioUserOffset=Vector2.new(x-panelPosition.X,y-panelPosition.Y)

                studioDragStart=nil
                studioDragOrigin=nil
            end)

            local function updateVisibility()
                if not frame or not frame.Parent then return end
                local visible=not closed
                    and panelShown
                    and panelTargetVisible
                    and selectedTabName=="ESP"
                    and root~=nil
                    and root.Enabled

                if visible then
                    updatePosition()
                    if sweepTween.PlaybackState~=Enum.PlaybackState.Playing then sweepTween:Play() end
                    if glowTween.PlaybackState~=Enum.PlaybackState.Playing then glowTween:Play() end
                else
                    pcall(function() sweepTween:Pause() end)
                    pcall(function() glowTween:Pause() end)
                end

                animateStudioVisibility(visible)
            end

            activate(elementButton,function()
                currentElementIndex=currentElementIndex%#elements+1
                refresh()
            end)

            local positionOrder={"Top","Bottom","Left","Right"}
            activate(positionButton,function()
                local selected=currentElement()
                local current=sharedLayout[selected.key] or "Top"
                local index=table.find(positionOrder,current) or 1
                local nextPosition=positionOrder[index%#positionOrder+1]
                applyPosition(selected.key,nextPosition)
                refresh()
            end)

            activate(resetButton,function()
                for key,defaultPosition in pairs(resetPositions) do
                    applyPosition(key,defaultPosition)
                end
                dragInstruction.Text="POSIÇÕES PADRÃO RESTAURADAS"
                refresh()
            end)

            on(window:GetPropertyChangedSignal("AbsolutePosition"),updatePosition)
            on(window:GetPropertyChangedSignal("AbsoluteSize"),updatePosition)
            if previewWorkspace.CurrentCamera then
                on(previewWorkspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"),updatePosition)
            end

            r6PreviewUpdatePosition=updatePosition
            r6PreviewRefreshVisibility=updateVisibility
            refresh()
            updatePosition()
            updateVisibility()

            return refresh
        end

        self._reveal=function(show)
            window.BackgroundTransparency=show and 0 or 1
            frameEdge.Transparency=show and 0 or 1
            backdrop.Visible=show
            divider.Visible=show
            title.Visible=show
            saveBadge.Visible=show
            close.Visible=show
            navigation.Visible=show
            content.Visible=show
            searchWrap.Visible=show
            undoButton.Visible=show

            -- O status e a versão entram junto com a interface, depois da intro.
            updateStatusDot.Visible=show
            updateStatusText.Visible=show
            updateVersionLabel.Visible=show

            if not show then dismiss() end
        end

        self.StartOpening=function()
            if introEnabled then
                playOpening()
            elseif not loadToastShown then
                loadToastShown=true

                task.defer(function()
                    if not closed then
                        OrionLib:MakeNotification({Content="Carregado com sucesso!",Time=4})
                    end
                end)
            end
        end

        local api = {}

        function api:MakeTab(settings)
            local page = make("ScrollingFrame",{
                Size = UDim2.fromScale(1,1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 3,
                ScrollBarImageColor3 = rgb(229,40,64),
                CanvasSize = UDim2.new(),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                Active = true,
                ScrollingEnabled = true,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                Visible = #tabs == 0
            },content)

            local pageScale = make("UIScale",{Scale=1},page)
            pageScaleLookup[page] = pageScale

            make("UIListLayout",{
                Padding = UDim.new(0,6),
                SortOrder = Enum.SortOrder.LayoutOrder
            },page)

            local selector,label,border,_wash=button(navigation,settings.Name,px(151,38),nil,true)
            local tabOrder = #tabs + 1
            selector.LayoutOrder = tabOrder
            selector.AutoButtonColor=false

            label.Position=px(37,0)
            label.Size=px(110,38)
            label.TextXAlignment=Enum.TextXAlignment.Left
            label.TextSize=13
            label.Text=({Inicio="Início",Configuracoes="Configurações",Aparencia="Aparência"})[settings.Name] or settings.Name

            symbol(selector,settings.Name,11,10,rgb(255,205,204))

            local rail=slab(selector,"Rail",1,9,3,20,rgb(255,224,208),0,4,2)
            local railScale=make("UIScale",{Scale=0},rail)

            -- LKZ TAB FX: contorno/brilho na cor do tema e camada quente animada.
            local halo=make("Frame",{
                Name="TabHoverGlow",
                Size=UDim2.fromScale(1,1),
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Active=false,
                ZIndex=selector.ZIndex
            },selector)

            round(halo,8)

            local haloStroke=edge(halo,rgb(255,84,100),1,2)
            local haloScale=make("UIScale",{Scale=1},halo)

            local hotLayer=make("Frame",{
                Name="TabHot",
                Size=UDim2.fromScale(1,1),
                BackgroundColor3=white,
                BackgroundTransparency=1,
                BorderSizePixel=0,
                Active=false,
                ZIndex=selector.ZIndex
            },selector)

            round(hotLayer,8)
            tint(hotLayer,8,{
                {0,231,16,43},
                {.56,158,6,27},
                {1,81,8,22}
            })

            local tabTweens={}

            local function tabTween(key,object,info,goal)
                local current=tabTweens[key]

                if current then
                    pcall(function() current:Cancel() end)
                    tabTweens[key]=nil
                end

                if not object then return end

                local ok,tw=pcall(function()
                    return uiTweenService:Create(object,info,goal)
                end)

                if ok and tw then
                    tabTweens[key]=tw
                    tw:Play()
                end
            end

            local selected,hover=false,false
            local lastChosen,lastHover=nil,nil

            local function paint(chosen,animate)
                selected=chosen

                local hovered=hover

                if lastChosen==chosen and lastHover==hovered then return end

                local instant=(lastChosen==nil) or animate==false
                lastChosen,lastHover=chosen,hovered

                local hotTarget=chosen and (hovered and 0.02 or 0.08) or (hovered and 0.42 or 1)
                local backgroundTarget=chosen and 0.04 or (hovered and 0.09 or 0.22)
                local borderColor=hovered and rgb(255,96,110) or (chosen and rgb(255,68,80) or rgb(122,72,90))
                local borderTarget=chosen and 0.12 or (hovered and 0.05 or 0.72)
                local borderThickness=hovered and 1.8 or (chosen and 1.5 or 1)
                local labelColor=(chosen or hovered) and white or rgb(226,212,220)
                local haloTransparency=hovered and 0.05 or (chosen and 0.35 or 1)
                local haloThickness=hovered and 2.6 or 2.1
                local haloScaleTarget=hovered and 1.035 or (chosen and 1.012 or 1)
                local railTarget=chosen and 1 or 0

                label.TextColor3=labelColor
                label.Font=chosen and Enum.Font.GothamBold or Enum.Font.GothamMedium
                rail.Visible=chosen or hovered

                if instant then
                    for _,key in ipairs({"hot","bg","border","halo","scale","rail"}) do
                        local current=tabTweens[key]

                        if current then
                            pcall(function() current:Cancel() end)
                            tabTweens[key]=nil
                        end
                    end

                    hotLayer.BackgroundTransparency=hotTarget
                    selector.BackgroundTransparency=backgroundTarget
                    border.Color=borderColor
                    border.Transparency=borderTarget
                    border.Thickness=borderThickness
                    haloStroke.Transparency=haloTransparency
                    haloStroke.Thickness=haloThickness
                    haloScale.Scale=haloScaleTarget
                    railScale.Scale=railTarget
                    return
                end

                local fast=TweenInfo.new(0.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
                local smooth=TweenInfo.new(0.26,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)

                tabTween("hot",hotLayer,smooth,{BackgroundTransparency=hotTarget})
                tabTween("bg",selector,fast,{BackgroundTransparency=backgroundTarget})
                tabTween("border",border,fast,{
                    Color=borderColor,
                    Transparency=borderTarget,
                    Thickness=borderThickness
                })
                tabTween("halo",haloStroke,fast,{Transparency=haloTransparency,Thickness=haloThickness})
                tabTween("scale",haloScale,smooth,{Scale=haloScaleTarget})
                tabTween("rail",railScale,smooth,{Scale=railTarget})
            end

            if selector.MouseEnter and selector.MouseLeave then
                on(selector.MouseEnter,function()
                    hover=true
                    paint(selected,true)
                end)

                on(selector.MouseLeave,function()
                    hover=false
                    paint(selected,true)
                end)
            end

            paint(#tabs==0,false)

            table.insert(tabs,{
                name=settings.Name,
                page=page,
                button=selector,
                paint=paint,
                order=tabOrder
            })

            if tabOrder==1 then
                activePage,activePageIndex=page,1
            end

            if not selectedTabName then
                selectedTabName=settings.Name
            end

            activate(selector,function()
                dismiss()
                selectPage(page)
            end)

            local tab, order, cursorY = {}, 0, 0

            local function row(height, option, aliases)
                order = order + 1

                local r = make("Frame",{
                    Size = UDim2.new(1,-7,0,height),
                    BackgroundColor3=white,
                    BorderSizePixel=0,
                    LayoutOrder=order,
                    BackgroundTransparency=.115
                },page)

                round(r,10)

                if settings.Name=="Inicio" and option then
                    tint(r,17,{
                        {0,46,13,26},
                        {.36,26,13,22},
                        {.7,29,10,20},
                        {1,99,9,30}
                    })
                else
                    tint(r,27,{
                        {0,29,19,28},
                        {.5,19,14,21},
                        {1,23,12,21}
                    })
                end

                local outline=edge(r,white,.42)

                tint(outline,20,{
                    {0,136,62,79},
                    {.4,70,47,63},
                    {.8,61,35,49},
                    {1,115,31,51}
                })

                local accent=slab(r,"Accent",0,8,2,height-16,rgb(101,38,57),0,2,2)

                if option then
                    local titleText=settings.Name.."   /   "..option

                    catalog[#catalog+1]={
                        page=page,
                        offset=cursorY,
                        accent=accent,
                        title=titleText,
                        index=normalize(titleText.." "..(aliases or ""))
                    }
                end

                cursorY=cursorY+height+6
                return r
            end

            function tab:AddPlayerProfile()
                local profile = row(116,"Perfil da conta","perfil jogador avatar UserId nome de usuario nome de exibicao")

                local avatarFrame=slab(profile,"ProfileAvatar",14,14,88,88,rgb(255,255,255),.02,3,12)

                tint(avatarFrame,58,{
                    {0,151,14,37},
                    {.55,63,7,24},
                    {1,25,9,19}
                })

                edge(avatarFrame,rgb(255,127,129),.34,1.2)

                local avatar=make("ImageLabel",{
                    Name="CurrentAvatar",
                    Size=UDim2.fromScale(1,1),
                    BackgroundTransparency=1,
                    BorderSizePixel=0,
                    ScaleType=Enum.ScaleType.Crop,
                    Image="",
                    ZIndex=5
                },avatarFrame)

                round(avatar,11)

                captionAt(profile,"NOME DE EXIBIÇÃO",116,12,300,15,10,true,rgb(255,91,100))

                local display=captionAt(profile,tostring(player.DisplayName),116,29,326,25,19,true,white)
                display.TextTruncate=Enum.TextTruncate.AtEnd

                captionAt(profile,"NOME DE USUÁRIO",116,56,100,14,9,true,rgb(255,105,113))

                local username=captionAt(profile,"@"..tostring(player.Name),220,54,222,17,12,false,rgb(221,199,207))
                username.TextTruncate=Enum.TextTruncate.AtEnd

                captionAt(profile,"ID DA CONTA",116,77,73,14,9,true,rgb(255,105,113))
                captionAt(profile,accountId,193,75,150,17,12,true,rgb(255,239,242))

                local presence=captionAt(
                    profile,
                    player.Character and "PERSONAGEM CARREGADO" or "AGUARDANDO PERSONAGEM",
                    116,
                    94,
                    300,
                    13,
                    9,
                    true,
                    player.Character and rgb(150,238,199) or rgb(255,207,121)
                )

                local function updatePresence(character)
                    if not presence.Parent then return end

                    local loaded=character~=nil
                    presence.Text=loaded and "PERSONAGEM CARREGADO" or "AGUARDANDO PERSONAGEM"
                    presence.TextColor3=loaded and rgb(150,238,199) or rgb(255,207,121)
                end

                on(player.CharacterAdded,function(character)
                    updatePresence(character)
                end)

                on(player.CharacterRemoving,function()
                    updatePresence(nil)
                end)

                task.spawn(function()
                    local ok, imageUrl = pcall(function()
                        local content, readyThumbnail = servicePlayers:GetUserThumbnailAsync(
                            player.UserId,
                            Enum.ThumbnailType.AvatarBust,
                            Enum.ThumbnailSize.Size420x420
                        )

                        if not readyThumbnail then
                            task.wait(.35)

                            content = servicePlayers:GetUserThumbnailAsync(
                                player.UserId,
                                Enum.ThumbnailType.AvatarBust,
                                Enum.ThumbnailSize.Size420x420
                            )
                        end

                        return content
                    end)

                    if ok and avatar.Parent then
                        avatar.Image=imageUrl
                    end
                end)
            end

            function tab:AddGameInfo()
                local card=row(110,"Jogo atual","mapa place")

                local holder=slab(card,"Artwork",14,14,82,82,white,0,2,10)

                tint(holder,55,{
                    {0,153,10,33},
                    {.54,64,4,20},
                    {1,23,10,19}
                })

                edge(holder,rgb(255,128,124),.62)
                symbol(holder,"Aimbot",32,32,white)

                local image=make("ImageLabel",{
                    Size=UDim2.fromScale(1,1),
                    ZIndex=5,
                    BackgroundTransparency=1,
                    Image=game.GameId>0 and ("rbxthumb://type=GameIcon&id="..tostring(game.GameId).."&w=150&h=150") or ""
                },holder)

                round(image,10)

                captionAt(card,"JOGO ATUAL",112,13,280,17,11,true,rgb(255,91,100))

                local name=captionAt(card,"Carregando nome do jogo...",112,30,338,47,18,true,white)
                name.TextWrapped=true
                name.TextTruncate=Enum.TextTruncate.AtEnd

                captionAt(card,"Place ID  "..tostring(game.PlaceId),112,78,330,18,12,false,rgb(200,183,195))

                for i=1,3 do
                    local s=stroke(card,403+i*10,29,409+i*10,15,5,ruby)
                    s.BackgroundTransparency=.18*i
                end

                task.spawn(function()
                    local market = game:GetService("MarketplaceService")

                    local ok, info = pcall(function()
                        return market:GetProductInfoAsync(game.PlaceId, Enum.InfoType.Asset)
                    end)

                    if not ok then
                        ok, info = pcall(function()
                            return market:GetProductInfo(game.PlaceId)
                        end)
                    end

                    if name.Parent then
                        name.Text = ok and type(info) == "table" and tostring(info.Name or "Nome indisponivel") or "Nome indisponivel"
                    end
                end)
            end

            function tab:AddSection(s)
                captionAt(row(30),s.Name,13,0,439,30,12,true,rgb(255,108,118))
                return self
            end

            function tab:AddParagraph(heading, body)
                local home=settings.Name=="Inicio"
                local h=home and 72 or (46+16*math.max(2,math.ceil(#body/53)))
                local card=row(h)
                local x=home and 46 or 14

                if home then
                    symbol(card,heading=="Compatibilidade" and "Check" or "Info",14,12,rgb(255,80,94))
                end

                captionAt(card,heading,x,9,450-x,21,14,true,rgb(255,239,242))

                local label=captionAt(card,body,x,31,450-x,h-35,13,false,rgb(204,188,199))
                label.TextYAlignment=Enum.TextYAlignment.Top
                label.TextWrapped=true
            end

            function tab:AddBind(s)
                local r = row(40,s.Name,"tecla bind mouse atalho")
                text(r,s.Name,UDim2.new(1,-160,1,0))

                local selectKey = button(r,"",UDim2.fromOffset(140,28),UDim2.new(1,-148,0,6))
                local key = settings.Name .. ":bind:" .. s.Name

                local slot = {
                    callback = s.Callback,
                    title=settings.Name.." / "..s.Name
                }

                slot.value = validBind(preferences[key]) and preferences[key] or (s.Default or "None")

                local mobileBindLabel = "Toque na tela"
                if s.Name == "Mostrar / ocultar janela" then
                    mobileBindLabel = "Botao LKZ"
                elseif s.Name == "Segurar para mirar" then
                    mobileBindLabel = "Auto ao atirar"
                elseif s.Name == "Tecla de recarga" then
                    mobileBindLabel = "Botao na aba"
                elseif type(s.Name) == "string" and string.sub(s.Name,1,9) == "Atalho: " then
                    mobileBindLabel = "Toque no botao"
                end

                function slot.display()
                    if LKZ_IS_MOBILE then
                        selectKey.Text = mobileBindLabel
                    else
                        selectKey.Text = slot.value == "None" and "Sem tecla" or slot.value
                    end
                end

                function slot.set(name)
                    if not validBind(name) then return false end

                    local previousBind = slot.value

                    if ready and not importing and not undoing and name~="None" and name~=slot.value then
                        for _,other in ipairs(binds) do
                            if other~=slot and other.value==name then
                                OrionLib:MakeNotification({
                                    Content=name.." também está em "..other.title..". Desfazer reverte a troca.",
                                    Time=4
                                })

                                break
                            end
                        end
                    end

                    slot.value = name
                    slot.display()
                    remember(key,name)

                    if ready and not importing and previousBind ~= name then
                        OrionLib:MakeNotification({
                            Content=s.Name .. ": " .. (name=="None" and "sem tecla" or name),
                            Time=3
                        })
                    end

                    return true
                end

                if LKZ_IS_MOBILE then
                    -- No MOBILE as acoes usam botoes de toque na tela; o valor do
                    -- atalho continua salvo no perfil para uso com teclado fisico.
                    selectKey.Active = false
                    selectKey.AutoButtonColor = false
                else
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
                            if not closed and bindingCapture == slot and slot.timer == timer then
                                cancelBind()
                            end
                        end)
                    end)
                end

                table.insert(binds, slot)
                slot.set(slot.value)

                configSetters[key] = slot.set

                return {
                    Set = function(_,v)
                        return slot.set(v)
                    end,

                    Matches = function(_,input)
                        return inputName(input) == slot.value
                    end,

                    IsDown = function()
                        local name = slot.value

                        if closed or bindingCapture or blocked[name] or name == "None"
                            or UIS:GetFocusedTextBox() or menuOpen() then
                            return false
                        end

                        if mouseButtons[name] then
                            return UIS:IsMouseButtonPressed(Enum.UserInputType[name])
                                and (name ~= "MouseButton1" or not insideWindow())
                        end

                        return keyCodes[name] ~= nil and UIS:IsKeyDown(keyCodes[name])
                    end
                }
            end

            function tab:AddToggle(s)
                if controlDescriptions[s.Name] then
                    self:AddParagraph("Sobre esta função", controlDescriptions[s.Name])
                end

                local r = row(40,s.Name)
                text(r,s.Name,UDim2.new(1,-55,1,0))

                local hit,_,outline=button(r,"",UDim2.fromScale(1,1))
                hit.BackgroundTransparency=1
                outline.Transparency=1

                local box=slab(hit,"Switch",411,10,40,20,rgb(63,37,48),0,2,10)
                local knob=slab(box,"Thumb",3,3,14,14,white,0,3,7)

                local key = settings.Name .. ":" .. s.Name

                if s.Name == "Usar mouse personalizado LKZ" then
                    key = "Aparencia:Cursor LKZ habilitado V2"
                end

                local saved = preferences[key]
                local value = s.Default == true

                if type(saved) == "boolean" then
                    value = saved
                end

                local function set(v)
                    local before = value
                    value = v == true

                    box.BackgroundColor3=value and rgb(221,17,52) or rgb(65,47,60)
                    knob.Position=px(value and 23 or 3,3)
                    knob.BackgroundColor3=value and white or rgb(178,156,171)

                    invoke(s.Callback,value)
                    remember(key,value)

                    if ready and not importing and before ~= value and not suppressToggleNotify then
                        OrionLib:MakeNotification({
                            Content=s.Name .. (value and " ativado" or " desativado"),
                            Time=3
                        })
                    end
                end

                activate(hit,function()
                    cancelBind()
                    set(not value)
                end)

                set(value)

                configSetters[key] = set

                self:AddBind({
                    Name = "Atalho: " .. s.Name,
                    Default = s.BindDefault or "None",
                    Callback = function()
                        set(not value)
                    end
                })

                return {
                    Set = function(_,v)
                        set(v)
                    end
                }
            end

            function tab:AddSlider(s)
                if controlDescriptions[s.Name] then
                    self:AddParagraph("Sobre este ajuste", controlDescriptions[s.Name])
                end

                local r = row(64,s.Name)

                local label = text(r,"",LKZ_IS_MOBILE and UDim2.new(1,-92,0,29) or UDim2.new(1,-82,0,29))
                label.TextSize=13

                local less,more
                if LKZ_IS_MOBILE then
                    -- Alvos de toque maiores, mantendo o mesmo desenho do controle.
                    less=button(r,"−",UDim2.fromOffset(32,28),UDim2.new(1,-78,0,3))
                    more=button(r,"+",UDim2.fromOffset(32,28),UDim2.new(1,-42,0,3))
                else
                    less=button(r,"−",UDim2.fromOffset(26,23),UDim2.new(1,-66,0,4))
                    more=button(r,"+",UDim2.fromOffset(26,23),UDim2.new(1,-36,0,4))
                end

                local gesture, gestureStartValue, gestureInput

                local bar = button(r,"",UDim2.new(1,-20,0,18),UDim2.fromOffset(10,35))

                -- No MOBILE uma area invisivel maior captura o toque sem alterar o visual.
                local touchArea = bar
                if LKZ_IS_MOBILE then
                    touchArea = make("TextButton",{
                        Name="SliderTouchArea",
                        Text="",
                        Size=UDim2.new(1,-20,0,32),
                        Position=UDim2.fromOffset(10,30),
                        BackgroundTransparency=1,
                        BorderSizePixel=0,
                        AutoButtonColor=false,
                        Active=true,
                        ZIndex=bar.ZIndex+1
                    },r)
                end

                local fill = make("Frame",{
                    BackgroundColor3 = white,
                    BorderSizePixel = 0,
                    Size = UDim2.new()
                },bar)

                round(fill)

                tint(fill,0,{
                    {0,130,5,29},
                    {.72,223,10,43},
                    {1,255,79,84}
                })

                local key = settings.Name .. ":" .. s.Name

                if s.Name == "Tamanho do mouse LKZ" then
                    key = "Aparencia:Tamanho do cursor LKZ V2"
                end

                local saved = preferences[key]

                local value, sliding =
                    type(saved) == "number" and saved == saved and math.abs(saved) < math.huge and saved or s.Default,
                    false

                local function set(v)
                    local step = s.Increment or 1

                    value = math.clamp(
                        s.Min + math.floor((v-s.Min)/step+0.5)*step,
                        s.Min,
                        s.Max
                    )

                    fill.Size = UDim2.fromScale((value-s.Min)/(s.Max-s.Min),1)
                    label.Text = s.Name .. ": " .. tostring(value) .. " " .. (s.ValueName or "")

                    invoke(s.Callback,value)
                    remember(key,value,sliding,gesture)
                end

                local function move(input)
                    local inset = game:GetService("GuiService"):GetGuiInset()
                    local x
                    if input and input.UserInputType == Enum.UserInputType.Touch then
                        x = input.Position.X - inset.X
                    else
                        x = UIS:GetMouseLocation().X - inset.X
                    end

                    set(
                        s.Min + math.clamp(
                            (x-bar.AbsolutePosition.X)/math.max(bar.AbsoluteSize.X,1),
                            0,
                            1
                        )*(s.Max-s.Min)
                    )
                end

                activate(less,function()
                    cancelBind()

                    local before=value
                    set(value-(s.Increment or 1))

                    if ready and before~=value then
                        OrionLib:MakeNotification({
                            Content=s.Name .. ": " .. tostring(value),
                            Time=2.5
                        })
                    end
                end)

                activate(more,function()
                    cancelBind()

                    local before=value
                    set(value+(s.Increment or 1))

                    if ready and before~=value then
                        OrionLib:MakeNotification({
                            Content=s.Name .. ": " .. tostring(value),
                            Time=2.5
                        })
                    end
                end)

                on(touchArea.InputBegan,function(input)
                    local kind = input.UserInputType
                    if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
                        cancelBind()
                        gesture={}
                        gestureStartValue=value
                        gestureInput = kind == Enum.UserInputType.Touch and input or nil
                        sliding=true
                        move(input)
                    end
                end)

                on(UIS.InputChanged,function(input)
                    if not sliding then return end

                    if input.UserInputType == Enum.UserInputType.MouseMovement and not gestureInput then
                        move()
                    elseif input.UserInputType == Enum.UserInputType.Touch and input == gestureInput then
                        move(input)
                    end
                end)

                local function finishDrag()
                    if not sliding then return end

                    sliding,gesture,gestureInput=false,nil,nil

                    if ready and not closed then
                        if gestureStartValue ~= nil and gestureStartValue ~= value then
                            OrionLib:MakeNotification({
                                Content=s.Name .. ": " .. tostring(value),
                                Time=2.5
                            })
                        end

                        saveNow()
                    end

                    gestureStartValue=nil
                end

                on(UIS.InputEnded,function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        finishDrag()
                    elseif input.UserInputType == Enum.UserInputType.Touch and input == gestureInput then
                        finishDrag()
                    end
                end)

                on(UIS.WindowFocusReleased,finishDrag)

                set(value)
                configSetters[key] = set

                return {
                    Set = function(_,v)
                        set(v)
                    end
                }
            end

            -- Lista de jogadores: selecao manual por UserId, sem seguir ou clicar automaticamente.
            function tab:AddPlayerPicker(s)
                local card = row(298,"Selecionar jogador","teleportar nome buscar")

                local heading = text(card,"JOGADORES DO SERVIDOR",UDim2.new(1,-16,0,23))
                heading.Font = Enum.Font.GothamBold

                local search = make("TextBox", {
                    Position = UDim2.fromOffset(10,27),
                    Size = UDim2.new(1,-20,0,31),
                    BackgroundColor3 = Color3.fromRGB(25,12,18),
                    TextColor3 = Color3.new(1,1,1),
                    PlaceholderColor3 = Color3.fromRGB(170,150,155),
                    PlaceholderText = "Buscar nome ou @usuario",
                    Text = "",
                    ClearTextOnFocus = false,
                    TextSize = 14,
                    Font = Enum.Font.GothamMedium,
                    BorderSizePixel = 0
                },card)

                round(search,6)

                local list = make("ScrollingFrame", {
                    Position = UDim2.fromOffset(10,64),
                    Size = UDim2.new(1,-20,0,158),
                    CanvasSize = UDim2.new(),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    Active = true,
                    ScrollingEnabled = true,
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    ElasticBehavior = Enum.ElasticBehavior.Never,
                    ScrollBarThickness = 4,
                    ScrollBarImageColor3 = Color3.fromRGB(205,24,50),
                    BackgroundColor3 = Color3.fromRGB(13,8,12),
                    BorderSizePixel = 0
                },card)

                round(list,6)

                make("UIListLayout",{
                    Padding = UDim.new(0,3),
                    SortOrder = Enum.SortOrder.LayoutOrder
                },list)

                local selection = text(card,"Selecione um jogador",UDim2.new(1,-20,0,30))
                selection.Position = UDim2.fromOffset(10,224)
                selection.TextTruncate = Enum.TextTruncate.AtEnd

                local go = button(
                    card,
                    "TELEPORTAR PARA SELECIONADO",
                    UDim2.new(1,-20,0,32),
                    UDim2.fromOffset(10,259)
                )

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

                            local matches = query == ""
                                or string.find(string.lower(other.Name),query,1,true)
                                or string.find(string.lower(other.DisplayName),query,1,true)
                                or string.find("@"..string.lower(other.Name),query,1,true)

                            if matches then
                                table.insert(items,{
                                    player=other,
                                    id=id,
                                    distance=distance
                                })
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

                    if selectedId and not alive[selectedId] then
                        selectedId = nil
                    end

                    table.sort(items,function(a,b)
                        if a.distance == b.distance then
                            return a.id < b.id
                        end

                        return a.distance < b.distance
                    end)

                    for index, info in ipairs(items) do
                        local id = info.id
                        local item = entries[id]

                        if not item then
                            local b = make("TextButton",{
                                Size = UDim2.new(1,-6,0,31),
                                BackgroundColor3 = Color3.fromRGB(33,13,20),
                                BorderSizePixel = 0,
                                Text = "",
                                TextColor3 = Color3.new(1,1,1),
                                Font = Enum.Font.GothamMedium,
                                TextSize = 13,
                                TextTruncate = Enum.TextTruncate.AtEnd,
                                AutoButtonColor = true
                            },list)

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
                        local distance = info.distance == math.huge
                            and "indisponivel"
                            or (math.floor(info.distance+0.5).." studs")

                        local b = item.object

                        b.Text = (selectedId == id and "[X] " or "") .. label .. "  |  " .. distance
                        b.BackgroundColor3 = selectedId == id
                            and Color3.fromRGB(137,21,40)
                            or Color3.fromRGB(33,13,20)

                        b.LayoutOrder = index
                        b.Visible = true
                    end

                    local selected = selectedId and Players:GetPlayerByUserId(selectedId)

                    selection.Text = selected
                        and ("Selecionado: @" .. selected.Name)
                        or "Selecione um jogador"

                    go.Text = selected
                        and ("TELEPORTAR: @"..selected.Name)
                        or "TELEPORTAR PARA SELECIONADO"

                    go.Active = selected ~= nil

                    if #items == 0 and not selected then
                        selection.Text = "Nenhum jogador encontrado"
                    end
                end

                on(search:GetPropertyChangedSignal("Text"),refresh)

                activate(go,function()
                    local selected = selectedId and Players:GetPlayerByUserId(selectedId)

                    if selected then
                        invoke(s.Callback,selected)
                    end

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

                return {
                    GetSelected = function()
                        if selectedId then
                            return Players:GetPlayerByUserId(selectedId)
                        end
                    end
                }
            end

            function tab:AddConfigProfile()
                local card = row(178,"Perfil","salvar importar exportar configuracoes json")

                local label = text(card,status,UDim2.new(1,-20,0,42))
                label.Position = UDim2.fromOffset(10,3)
                label.TextWrapped = true
                label.TextSize = 12

                statusChanged = function(message,tag,kind)
                    if label.Parent then
                        label.Text = message
                    end

                    if saveBadge.Parent then
                        saveBadge.Text=tag
                        saveBadge.TextColor3=badgeColors[kind] or badgeColors.idle
                    end
                end

                statusChanged(status,badge,tone)

                local field = make("TextBox", {
                    Position = UDim2.fromOffset(10,50),
                    Size = UDim2.new(1,-20,0,73),
                    BackgroundColor3 = Color3.fromRGB(20,9,13),
                    BorderSizePixel = 0,
                    TextColor3 = Color3.new(1,1,1),
                    TextSize = 12,
                    Font = Enum.Font.Code,
                    Text = "",
                    MultiLine = true,
                    ClearTextOnFocus = false,
                    TextWrapped = true,
                    PlaceholderText = "Exporte ou cole seu perfil JSON aqui"
                }, card)

                round(field,6)

                local exportButton = button(
                    card,
                    "Exportar perfil",
                    UDim2.new(0.5,-15,0,34),
                    UDim2.fromOffset(10,132)
                )

                local importButton = button(
                    card,
                    "Importar perfil",
                    UDim2.new(0.5,-15,0,34),
                    UDim2.new(0.5,5,0,132)
                )

                activate(exportButton,function()
                    cancelBind()

                    local ok, payload = pcall(exportConfig)

                    if not ok then
                        self._configNotify("Falha ao exportar.")
                        return
                    end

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
                OrionLib:MakeNotification({
                    Content = message,
                    Time = 5
                })
            end

            function tab:AddButton(s)
                if controlDescriptions[s.Name] then
                    self:AddParagraph("Sobre esta ação", controlDescriptions[s.Name])
                end

                local r = row(38,s.Name)
                local b = button(r,s.Name,UDim2.fromScale(1,1))

                activate(b,function()
                    cancelBind()
                    invoke(s.Callback)
                end)
            end

            return tab
        end

        on(UIS.WindowFocusReleased,flushProfile)
        on(player.OnTeleport,flushProfile)
        on(player.AncestryChanged,function(_,parent)
            if parent==nil then
                flushProfile()
            end
        end)

        on(Players.PlayerRemoving,function(leaving)
            if leaving==player then
                flushProfile()
            end
        end)

        -- BindToClose pode não existir em contexto cliente; quando disponível, força a última gravação.
        pcall(function()
            game:BindToClose(function()
                if ready and not closed then
                    flushProfile()
                else
                    updateCache()
                end
            end)
        end)

        if root.Destroying then
            on(root.Destroying,flushProfile)
        end

        -- LKZ COLOR THEMES: recolore apenas os tons vermelhos da interface.
        -- Preto, branco, cinza e cores funcionais (ex.: verde de aliado/vida) permanecem intactos.
        local panelThemeKey = "Aparencia:Paleta de cores"
        local panelThemeSpeedKey = "Aparencia:Velocidade RGB do painel"
        local panelThemePresets = {
            {name="Vermelho LKZ", hue=0.995},
            {name="Roxo Neon", hue=0.765},
            {name="Rosa Neon", hue=0.925},
            {name="Magenta", hue=0.835},
            {name="Verde Matrix", hue=0.365},
            {name="Azul Eletrico", hue=0.615},
            {name="Ciano Ice", hue=0.515},
            {name="Turquesa", hue=0.465},
            {name="Laranja Fusion", hue=0.075},
            {name="Dourado Chrome", hue=0.125},
            {name="Indigo", hue=0.685},
            {name="RGB Dinâmico", hue=0.995, rgb=true}
        }

        local panelThemeLookup = {}
        for _,preset in ipairs(panelThemePresets) do
            panelThemeLookup[preset.name]=preset
        end

        local savedPanelTheme=preferences[panelThemeKey]
        local activePanelTheme=panelThemeLookup[savedPanelTheme] and savedPanelTheme or "Vermelho LKZ"
        local savedPanelThemeSpeed=preferences[panelThemeSpeedKey]
        local panelThemeRGBSpeed=type(savedPanelThemeSpeed)=="number"
            and savedPanelThemeSpeed==savedPanelThemeSpeed
            and math.abs(savedPanelThemeSpeed)<math.huge
            and math.clamp(savedPanelThemeSpeed,10,200) or 100

        -- Mantém os tipos no perfil para que exportação/importação aceite estes novos campos.
        if not panelThemeLookup[preferences[panelThemeKey]] then
            preferences[panelThemeKey]=activePanelTheme
        end
        if type(preferences[panelThemeSpeedKey])~="number"
            or preferences[panelThemeSpeedKey]~=preferences[panelThemeSpeedKey]
            or math.abs(preferences[panelThemeSpeedKey])==math.huge then
            preferences[panelThemeSpeedKey]=panelThemeRGBSpeed
        end

        local panelThemeCurrentHue=(os.clock()*.14)%1
        local panelThemeRGBBudget=0
        local panelThemeRegistry=setmetatable({}, {__mode="k"})
        local panelThemeRootConnection=nil

        local function getPanelThemeHue()
            if activePanelTheme=="RGB Dinâmico" then
                return panelThemeCurrentHue
            end

            local palette=panelThemeLookup[activePanelTheme] or panelThemeLookup["Vermelho LKZ"]
            return palette.hue
        end

        local function mapPanelThemeColor(color,hue)
            local originalHue,saturation,value=color:ToHSV()

            -- Tons muito escuros ou pouco saturados são tratados como preto/cinza.
            if saturation<.20 or value<.12 then return color end

            -- Só recolore vermelho, vinho, coral e rosa-avermelhado.
            if originalHue>.105 and originalHue<.91 then return color end

            local offset=originalHue>.5 and originalHue-1 or originalHue
            local targetHue=(hue+math.clamp(offset*.18,-.014,.014))%1
            return Color3.fromHSV(targetHue,saturation,value)
        end

        local function mapPanelThemeValue(value,hue)
            if typeof(value)=="Color3" then
                return mapPanelThemeColor(value,hue)
            end

            if typeof(value)=="ColorSequence" then
                local points={}
                for i,keypoint in ipairs(value.Keypoints) do
                    points[i]=ColorSequenceKeypoint.new(
                        keypoint.Time,
                        mapPanelThemeColor(keypoint.Value,hue)
                    )
                end
                return ColorSequence.new(points)
            end

            return value
        end

        local function samePanelThemeValue(a,b)
            local kind=typeof(a)
            if kind~=typeof(b) then return false end
            if kind=="Color3" then return a==b end

            if kind=="ColorSequence" then
                local first,second=a.Keypoints,b.Keypoints
                if #first~=#second then return false end
                for i=1,#first do
                    if first[i].Time~=second[i].Time or first[i].Value~=second[i].Value then
                        return false
                    end
                end
                return true
            end

            return a==b
        end

        local function trackPanelThemeObject(object)
            if panelThemeRegistry[object] then return end

            local properties={}
            if object:IsA("UIStroke") then
                properties={"Color"}
            elseif object:IsA("UIGradient") then
                properties={"Color"}
            elseif object:IsA("GuiObject") then
                properties={
                    "BackgroundColor3",
                    "BorderColor3",
                    "TextColor3",
                    "TextStrokeColor3",
                    "ImageColor3",
                    "ScrollBarImageColor3",
                    "PlaceholderColor3",
                    "CursorColor3"
                }
            else
                return
            end

            local records={}
            panelThemeRegistry[object]=records

            for _,property in ipairs(properties) do
                local ok,original=pcall(function()
                    return object[property]
                end)

                if ok and (typeof(original)=="Color3" or typeof(original)=="ColorSequence") then
                    local record={original=original,lastApplied=nil}
                    records[property]=record

                    on(object:GetPropertyChangedSignal(property),function()
                        local readOK,current=pcall(function()
                            return object[property]
                        end)
                        if not readOK then return end

                        -- Ignora o evento gerado pela própria aplicação do tema.
                        if record.lastApplied~=nil and samePanelThemeValue(current,record.lastApplied) then
                            return
                        end

                        -- Atualizações posteriores do painel continuam herdando o tema atual.
                        record.original=current
                        local recolored=mapPanelThemeValue(current,getPanelThemeHue())

                        if not samePanelThemeValue(current,recolored) then
                            record.lastApplied=recolored
                            pcall(function()
                                object[property]=recolored
                            end)
                        else
                            record.lastApplied=nil
                        end
                    end)
                end
            end

            for property,record in pairs(records) do
                local recolored=mapPanelThemeValue(record.original,getPanelThemeHue())
                record.lastApplied=recolored
                pcall(function()
                    object[property]=recolored
                end)
            end
        end

        local function applyPanelTheme(name)
            local palette=panelThemeLookup[name] or panelThemeLookup["Vermelho LKZ"]
            activePanelTheme=palette.name

            if activePanelTheme=="RGB Dinâmico" then
                panelThemeCurrentHue=(os.clock()*panelThemeRGBSpeed/100*.14)%1
            end

            if not root then return false end

            if not panelThemeRootConnection then
                panelThemeRootConnection=on(root.DescendantAdded,trackPanelThemeObject)
            end

            trackPanelThemeObject(root)
            for _,object in ipairs(root:GetDescendants()) do
                trackPanelThemeObject(object)
            end

            -- Reaplica a partir das cores originais, sem acumular conversões.
            for object,records in pairs(panelThemeRegistry) do
                if object==root or (object.Parent and object:IsDescendantOf(root)) then
                    for property,record in pairs(records) do
                        local recolored=mapPanelThemeValue(record.original,getPanelThemeHue())
                        record.lastApplied=recolored
                        pcall(function()
                            object[property]=recolored
                        end)
                    end
                end
            end

            -- O orbe flutuante do MOBILE acompanha a mesma paleta do painel.
            if type(self._applyMobileTheme) == "function" then
                pcall(
                    self._applyMobileTheme,
                    getPanelThemeHue(),
                    activePanelTheme == "RGB Dinâmico",
                    panelThemeRGBSpeed
                )
            end

            return true
        end

        local function setPanelTheme(name)
            if not panelThemeLookup[name] then return false end
            local ok,err=pcall(applyPanelTheme,name)
            if not ok then
                issue("tema",err)
                return false
            end
            remember(panelThemeKey,name)

            if ready and not importing then
                OrionLib:MakeNotification({
                    Content="Tema aplicado: "..name,
                    Time=3
                })
            end

            return true
        end

        configSetters[panelThemeKey]=function(value)
            return setPanelTheme(value)
        end

        local function setPanelThemeSpeed(value)
            if type(value)~="number" or value~=value then return false end
            panelThemeRGBSpeed=math.clamp(math.floor(value+.5),10,200)
            remember(panelThemeSpeedKey,panelThemeRGBSpeed)
            return true
        end

        configSetters[panelThemeSpeedKey]=setPanelThemeSpeed

        -- O ciclo só anima enquanto a paleta RGB está selecionada e o painel está aberto.
        on(game:GetService("RunService").Heartbeat,function(dt)
            if activePanelTheme~="RGB Dinâmico" or closed or not root or not panelShown then
                return
            end

            panelThemeRGBBudget=panelThemeRGBBudget+dt
            local interval=perf.rgb or (1/30)
            if panelThemeRGBBudget<interval then return end

            local elapsed=panelThemeRGBBudget
            panelThemeRGBBudget=0
            panelThemeCurrentHue=(panelThemeCurrentHue+panelThemeRGBSpeed/100*.14*elapsed)%1
            local hue=panelThemeCurrentHue

            for object,records in pairs(panelThemeRegistry) do
                if object==root or (object.Parent and object:IsDescendantOf(root)) then
                    for property,record in pairs(records) do
                        local recolored=mapPanelThemeValue(record.original,hue)
                        local readOK,current=pcall(function()
                            return object[property]
                        end)

                        if readOK and not samePanelThemeValue(current,recolored) then
                            record.lastApplied=recolored
                            pcall(function()
                                object[property]=recolored
                            end)
                        end
                    end
                end
            end

            if type(self._applyMobileTheme) == "function" then
                pcall(self._applyMobileTheme, hue, true, panelThemeRGBSpeed)
            end
        end)

        -- Expõe a restauração do tema salvo para OrionLib:Init, que vive fora deste escopo.
        self._applySavedPanelTheme=function()
            return applyPanelTheme(activePanelTheme)
        end

        local function safeAppearanceSlider(visual,settings)
            local addMethod=visual and visual.AddSlider

            if type(addMethod)=="function" then
                local ok,result=pcall(addMethod,visual,settings)
                if ok then return result end
                issue("slider Aparência "..tostring(settings.Name),result)
            end

            -- Fallback simples: a falha de um slider nunca pode impedir o painel de abrir.
            local key="Aparencia:"..tostring(settings.Name)
            local minimum=tonumber(settings.Min) or 0
            local maximum=tonumber(settings.Max) or 100
            local step=tonumber(settings.Increment) or 1
            local value=preferences[key]
            if type(value)~="number" or value~=value or math.abs(value)==math.huge then
                value=tonumber(settings.Default) or minimum
            end
            value=math.clamp(value,minimum,maximum)

            local function advance()
                value=value+step
                if value>maximum then value=minimum end

                if type(settings.Callback)=="function" then
                    local ok,err=pcall(settings.Callback,value)
                    if not ok then issue("fallback "..tostring(settings.Name),err) end
                end

                remember(key,value)
                OrionLib:MakeNotification({
                    Content=tostring(settings.Name)..": "..tostring(value).." "..tostring(settings.ValueName or ""),
                    Time=2
                })
            end

            if visual and type(visual.AddButton)=="function" then
                local ok,err=pcall(function()
                    visual:AddButton({
                        Name=tostring(settings.Name)..": "..tostring(value).." (clique para alterar)",
                        Callback=advance
                    })
                end)
                if not ok then issue("fallback slider "..tostring(settings.Name),err) end
            end
        end

        self._initVisual = function()
            local visual = api:MakeTab({Name = "Aparencia"})

            visual:AddSection({Name = "PERSONALIZAR PAINEL"})

            visual:AddSection({Name = "TEMAS DE CORES"})
            visual:AddParagraph(
                "Paletas LKZ",
                "Escolha uma paleta para os detalhes vermelhos do painel, das abas, dos textos, dos gradientes e da janela R6. Preto, branco, cinza e cores funcionais ficam preservados. A escolha e salva no perfil da sua conta. RGB Dinâmico percorre todas as cores."
            )

            for _,preset in ipairs(panelThemePresets) do
                local themeName=preset.name
                visual:AddButton({
                    Name="Tema • "..themeName,
                    Callback=function()
                        setPanelTheme(themeName)
                    end
                })
            end

            safeAppearanceSlider(visual,{
                Name="Velocidade RGB do painel",
                Min=10,
                Max=200,
                Default=panelThemeRGBSpeed,
                Increment=5,
                ValueName="%",
                Callback=setPanelThemeSpeed
            })

            visual:AddBind({
                Name = "Mostrar / ocultar janela",
                Default = "Insert",
                Callback = function()
                    endOpening()
                    dismiss()

                    if self._setPanelVisible then
                        self._setPanelVisible(not panelTargetVisible)
                    else
                        window.Visible = not window.Visible
                        refreshCustomCursor()
                    end
                end
            })

            -- LKZ ADD-ON: o atalho existente passa a usar o fade.
            -- O callback antigo continua definido acima; este wrapper controla a transicao.
            for _, slot in ipairs(binds) do
                if slot.title == "Aparencia / Mostrar / ocultar janela" then
                    local previousCallback = slot.callback

                    slot.callback = function()
                        endOpening()
                        dismiss()
                        cancelBind()

                        self._setPanelVisible(not panelTargetVisible)
                    end

                    break
                end
            end

            visual:AddParagraph(
                "Fechar e reabrir",
                "O X no canto superior apenas oculta o painel: ESP, Aimbot, Fly, Ghost e Municao continuam ativos. No celular, toque no orbe LKZ animado para abrir de novo; no PC, use Insert ou o atalho Mostrar / ocultar janela. Para encerrar tudo, use Configuracoes > Encerrar painel."
            )

            visual:AddToggle({
                Name="Animação de abertura",
                Default=true,
                Callback=function(v)
                    introEnabled=v
                    if not v then endOpening() end
                end
            })

            visual:AddButton({
                Name="Rever abertura",
                Callback=playOpening
            })

            visual:AddSection({Name="CURSOR DO MOUSE"})

            visual:AddParagraph(
                "Ponteiro padrao do Roblox",
                "O cursor personalizado LKZ foi removido. O painel usa o ponteiro nativo do Roblox, sem desenho por cima, mantendo o formato e o comportamento padrao do jogo."
            )

            visual:AddToggle({
                Name = "Animacao do fundo",
                Default = true,
                Callback = function(v)
                    animationEnabled = v
                    OrionLib._mobileMotionEnabled = v == true
                end
            })

            visual:AddToggle({
                Name = "Poeira no fundo",
                Default = true,
                Callback = function(v)
                    dustEnabled = v
                end
            })

            safeAppearanceSlider(visual,{
                Name = "Quantidade de particulas",
                Min = 0,
                Max = 32,
                Default = 24,
                Increment = 1,
                ValueName = "particulas",
                Callback = function(v)
                    dustAmount = v
                end
            })

            safeAppearanceSlider(visual,{
                Name = "Velocidade da animacao",
                Min = 10,
                Max = 200,
                Default = 100,
                Increment = 5,
                ValueName = "%",
                Callback = function(v)
                    animationSpeed = v / 100
                    OrionLib._mobileMotionSpeed = animationSpeed
                end
            })

            safeAppearanceSlider(visual,{
                Name = "Escala do painel",
                Min = 70,
                Max = 120,
                Default = 100,
                Increment = 5,
                ValueName = "%",
                Callback = function(v)
                    panelUserScale = math.clamp(tonumber(v) or 100,70,120)
                    applyPanelResponsiveScale()
                end
            })

            visual:AddParagraph(
                "Escala automatica",
                "A interface detecta a resolucao util do Roblox e se ajusta sozinha. Em 1920x1080 ela fica maior; em telas menores, reduz apenas o necessario para caber. O ajuste manual acima continua salvo no seu perfil."
            )

            visual:AddButton({
                Name = "Centralizar janela",
                Callback = function()
                    window.AnchorPoint = Vector2.new(0.5,0.5)
                    window.Position = UDim2.fromScale(0.5,0.5)
                end
            })

            visual:AddButton({
                Name = "Salvar configuracoes agora",
                Callback = function()
                    self:MakeNotification({
                        Content = saveNow(true)
                            and "Configuracoes salvas e verificadas."
                            or "Nao foi possivel confirmar a gravacao local. Exporte o perfil.",
                        Time = 5
                    })
                end
            })

            visual:AddParagraph(
                "Configuracoes",
                "Perfil separado pelo UserId da conta Roblox e compartilhado entre jogos. Trocar de jogo mantém seus ajustes; trocar de conta carrega outro perfil. Salvo ou Conta confirma a revisão em disco. Quando o armazenamento local do executor não está disponível, exporte o perfil JSON para guardar seus ajustes entre sessões."
            )

            visual:AddConfigProfile()
        end

        return api
    end

    function OrionLib:Init()
        if self._initVisual then
            local visualOK,visualError=pcall(self._initVisual)
            if not visualOK then
                issue("Aparência",visualError)
            end
        end

        -- Restaura a paleta salva sem permitir que uma falha visual bloqueie a interface.
        if self._applySavedPanelTheme then
            local themeOK,themeError=pcall(self._applySavedPanelTheme)
            if not themeOK then
                issue("tema ao iniciar",themeError)
            end
        end

        window.Visible = true
        root.Enabled = true
        refreshCustomCursor()

        -- LKZ ADD-ON: inicializa o painel visivel sem fade de carregamento.
        -- A partir daqui, o Insert controla as animacoes de entrada e saida.
        if self._setPanelVisible then
            self._setPanelVisible(true,true)
        end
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
    esp = false,
    aim = false,
    showFOV = true,
    radius = 150,
    smooth = 0.35,
    speed = 0.2,
    transparency = 0.45,
    teamCheck = false,
    maxDistance = 0,
    skeleton = false,
    tracer = false,
    names = false,
    health = false,
    distance = false,
    espTeam = false,
    espRGB = true,
    lineThickness = 2,
    identify = true,
    espOpacity = 1,
    box = false,
    smartVis = false,
    aimBody = false,
    aimPredict = false,
    aimLead = 0.08,
    targetMode = "distance"
}

local AimbotEnabled = false
local EspEnabled = false
local FOV_RADIUS = state.radius
local SMOOTHNESS = 6
local DEADZONE = 4
local PREDICTION = 0.08
local AIM_PART = "Head"
local WALL_CHECK = false
SMOOTHNESS = math.clamp(12 - state.smooth*10, 2, 12)
PREDICTION = state.aimLead

-- Layout compartilhado entre a prévia R6 e os elementos do ESP existente.
-- As posições são presets discretos: Top, Bottom, Left e Right.
local refreshLayoutPreview = function() end
local layoutDefaults = {
    health = "Left",
    name = "Top",
    identify = "Top",
    distance = "Top",
    tracer = "Bottom"
}
local layoutPreferenceKeys = {
    health = "ESP:Layout:Barra de vida",
    name = "ESP:Layout:Nome",
    identify = "ESP:Layout:Identificação",
    distance = "ESP:Layout:Distância",
    tracer = "ESP:Layout:Tracer"
}
local validLayoutPositions = {
    Top = true,
    Bottom = true,
    Left = true,
    Right = true
}
local espLayout={}
local espLayoutCustom={}
local layoutCustomPreferenceKeys={
    health="ESP:Layout:Custom:Barra de vida",
    name="ESP:Layout:Custom:Nome",
    identify="ESP:Layout:Custom:Identificação",
    distance="ESP:Layout:Custom:Distância",
    tracer="ESP:Layout:Custom:Tracer"
}

local function parseCustomLayout(key,value)
    if type(value)~="string" then return nil end
    local xs,ys,side=value:match("^([%-]?[%d%.]+)|([%-]?[%d%.]+)|([%a]+)$")
    local x,y=tonumber(xs),tonumber(ys)
    if not x or not y or not validLayoutPositions[side] then return nil end
    if key=="tracer" then
        x,y=math.clamp(x,0,1),math.clamp(y,0,1)
    else
        x,y=math.clamp(x,-280,280),math.clamp(y,-280,280)
    end
    return {x=x,y=y,side=side,screen=key=="tracer"}
end

for key,defaultPosition in pairs(layoutDefaults) do
    local layoutKey=key
    local preferenceKey=layoutPreferenceKeys[layoutKey]
    local savedPosition=preferences[preferenceKey]
    if not validLayoutPositions[savedPosition] then
        savedPosition=defaultPosition
        preferences[preferenceKey]=savedPosition
    end
    espLayout[layoutKey]=savedPosition

    configSetters[preferenceKey]=function(value)
        if not validLayoutPositions[value] then return false end
        espLayout[layoutKey]=value
        remember(preferenceKey,value)
        pcall(refreshLayoutPreview)
        return true
    end

    local customPreferenceKey=layoutCustomPreferenceKeys[layoutKey]
    local savedCustom=parseCustomLayout(layoutKey,preferences[customPreferenceKey])
    if savedCustom then
        espLayoutCustom[layoutKey]=savedCustom
        espLayout[layoutKey]=savedCustom.side
    end

    configSetters[customPreferenceKey]=function(value)
        if value=="NONE" then
            espLayoutCustom[layoutKey]=nil
            remember(customPreferenceKey,"NONE",true)
            pcall(refreshLayoutPreview)
            return true
        end
        local custom=parseCustomLayout(layoutKey,value)
        if not custom then return false end
        espLayoutCustom[layoutKey]=custom
        espLayout[layoutKey]=custom.side
        remember(customPreferenceKey,value,true)
        pcall(refreshLayoutPreview)
        return true
    end
end

local function setESPLayoutPosition(key,value)
    if not layoutDefaults[key] or not validLayoutPositions[value] then return false end
    espLayoutCustom[key]=nil
    local customKey=layoutCustomPreferenceKeys[key]
    if preferences[customKey]~="NONE" then remember(customKey,"NONE",true) end
    espLayout[key]=value
    remember(layoutPreferenceKeys[key],value,true)
    pcall(refreshLayoutPreview)
    return true
end

local function setESPCustomLayoutPosition(key,x,y)
    if not layoutDefaults[key] or type(x)~="number" or type(y)~="number" then return false end

    local side,encoded,custom
    if key=="tracer" then
        x,y=math.clamp(x,0,1),math.clamp(y,0,1)
        if math.abs(x-.5)>math.abs(y-.5) then side=x<.5 and "Left" or "Right"
        else side=y<.5 and "Top" or "Bottom" end
        encoded=string.format("%.3f|%.3f|%s",x,y,side)
        custom={x=x,y=y,side=side,screen=true}
    else
        x=math.floor(math.clamp(x,-280,280)+.5)
        y=math.floor(math.clamp(y,-280,280)+.5)
        if math.abs(x)>math.abs(y)*.75 then side=x<0 and "Left" or "Right"
        else side=y<0 and "Top" or "Bottom" end
        encoded=string.format("%d|%d|%s",x,y,side)
        custom={x=x,y=y,side=side}
    end

    espLayout[key]=side
    espLayoutCustom[key]=custom
    remember(layoutPreferenceKeys[key],side,true)
    remember(layoutCustomPreferenceKeys[key],encoded,true)
    pcall(refreshLayoutPreview)
    return true
end

-- Migra uma única vez o antigo padrão superior para a barra lateral esquerda.
-- Se o usuário já escolheu outro lado, a preferência existente é preservada.
local healthPresetMigrationKey = "ESP:Layout:HealthPresetV2"
if preferences[healthPresetMigrationKey] ~= true then
    if espLayout.health == "Top" then
        setESPLayoutPosition("health","Left")
    end
    remember(healthPresetMigrationKey,true)
end

local connections, tracked, highlights = {}, {}, {}
local highlightPenalty, occlusionCache = {}, {}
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
        or state.box or (state.esp and state.identify)
end

local function anyESP()
    return not destroyed and (state.esp or anyOverlay())
end

-- O mesmo criterio alimenta o texto e a opcao de ocultar aliados.
local allyTag = {
    text="ALIADO",
    color=Color3.fromRGB(86,235,149)
}

local enemyTag = {
    text="INIMIGO",
    color=Color3.fromRGB(255,85,93)
}

local unknownTag = {
    text="INDEFINIDO",
    color=Color3.fromRGB(208,214,226)
}

local teamAttributes = {"Team", "team", "TeamId", "Ally", "ally"}

-- Mesmo time por Team, TeamColor ou atributos usados por jogos sem Teams.
local function sameTeam(player)
    if not player or player == me then return true end

    local myTeam, otherTeam = me.Team, player.Team
    if myTeam ~= nil and otherTeam ~= nil then
        return myTeam == otherTeam
    end

    if me.Neutral == true or player.Neutral == true then
        return false
    end

    local myColor, otherColor = me.TeamColor, player.TeamColor
    if myColor ~= nil and otherColor ~= nil
        and (myColor ~= Enum.TeamColor.White or otherColor ~= Enum.TeamColor.White) then
        return myColor == otherColor
    end

    for _, attribute in ipairs(teamAttributes) do
        local mine, other = me:GetAttribute(attribute), player:GetAttribute(attribute)
        if mine ~= nil and other ~= nil then
            return mine == other
        end
    end

    return false
end

local function relation(player)
    if not player or player == me then return unknownTag end
    if sameTeam(player) then return allyTag end

    local known = false
    if me.Team ~= nil and player.Team ~= nil then
        known = true
    else
        local myColor, otherColor = me.TeamColor, player.TeamColor
        if myColor ~= nil and otherColor ~= nil
            and (myColor ~= Enum.TeamColor.White or otherColor ~= Enum.TeamColor.White) then
            known = true
        end
    end

    if not known then
        for _, attribute in ipairs(teamAttributes) do
            if me:GetAttribute(attribute) ~= nil and player:GetAttribute(attribute) ~= nil then
                known = true
                break
            end
        end
    end

    return known and enemyTag or unknownTag
end

local function highlightOpacity(h, penalty)
    local fade = math.clamp(1 - state.espOpacity + (penalty or 0), 0, 1)
    h.OutlineTransparency = fade
    h.FillTransparency = math.clamp(1 - (1 - state.transparency) * state.espOpacity + (penalty or 0), 0, 1)
end

local function textOpacity(item, penalty)
    local fade = math.clamp(1 - state.espOpacity + (penalty or 0), 0, 1)
    item.TextTransparency = fade
    item.TextStrokeTransparency = math.clamp(1 - 0.85 * state.espOpacity + (penalty or 0), 0, 1)
end

local function visualOpacity(v)
    local penalty = v.penalty or 0
    local alpha = math.clamp(1 - state.espOpacity + penalty, 0, 1)

    v.tracer.BackgroundTransparency = alpha
    v.empty.BackgroundTransparency = alpha
    v.fill.BackgroundTransparency = alpha

    for _,line in pairs(v.lines) do
        line.BackgroundTransparency = alpha
    end

    if v.boxLines then
        for _,line in pairs(v.boxLines) do
            line.BackgroundTransparency = alpha
        end
    end

    textOpacity(v.tag, penalty)
    textOpacity(v.name, penalty)
    textOpacity(v.hp, penalty)
    textOpacity(v.distance, penalty)
end

local function setOpacity(percent)
    state.espOpacity = math.clamp(percent/100,0,1)

    for player, h in pairs(highlights) do
        highlightOpacity(h, highlightPenalty[player] or 0)
    end

    for _,v in pairs(visuals) do
        visualOpacity(v)
    end

    if espGui then
        espGui.Enabled = state.espOpacity > 0
    end

    pcall(refreshLayoutPreview)
end

local function ui(class, properties, parent)
    local obj = Instance.new(class)

    for k, v in pairs(properties) do
        obj[k] = v
    end

    obj.Parent = parent
    return obj
end

-- ============================================================
-- CONTROLES DE TOQUE (MOBILE)
-- Orbe flutuante animado que abre/fecha o painel + controles de Fly/Ghost.
-- O Aimbot no celular dispara sozinho ao atirar (Tool, toque ou remoto).
-- ============================================================
local lkzMobile = nil

do
    local function buildMobileControls()
        local gui = ui("ScreenGui",{
            Name = "LKZ_MobileControls",
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            DisplayOrder = 2147483645,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        },localGui)

        local accent = Color3.fromRGB(255,65,90)
        local dark = Color3.fromRGB(30,10,18)
        local textColor = Color3.fromRGB(255,236,240)

        local controls = {
            gui = gui,
            connections = {},
            autoAim = false,
            fireUntil = 0,
            wasAiming = false,
            combatTouches = 0,
            mode = nil,
            moveX = 0,
            moveY = 0,
            vertical = 0,
            boost = false,
            touchCount = 0,
            lookGate = nil,
            lookDelta = Vector2.zero,
            lookTouches = {},
            onAimRelease = nil
        }

        local function addCorner(object,radius)
            ui("UICorner",{CornerRadius=UDim.new(0,radius)},object)
        end

        local function addStroke(object,color,transparency,thickness)
            ui("UIStroke",{
                ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
                Color=color or accent,
                Transparency=transparency or 0.25,
                Thickness=thickness or 1.3
            },object)
        end

        -- Orbe flutuante LKZ (abre/fecha o painel). Segue o visual do painel:
        -- vidro vinho, aro metalico em gradiente, brilho varrendo, halo pulsante,
        -- diamantes em orbita e onda de choque ao tocar. Reage ao tema ativo.
        local themeTargets = {}
        local function themeColor(color, hue)
            local h, s, v = color:ToHSV()
            if s < 0.20 or v < 0.12 then return color end
            if h > 0.105 and h < 0.91 then return color end
            local offset = h > 0.5 and h - 1 or h
            local target = (hue + math.clamp(offset * 0.18, -0.014, 0.014)) % 1
            return Color3.fromHSV(target, s, v)
        end
        local function trackTheme(object, property)
            local ok, original = pcall(function() return object[property] end)
            if not ok or original == nil then return end
            themeTargets[#themeTargets + 1] = {
                object = object,
                property = property,
                original = original
            }
        end
        local function applyOrbTheme(hue)
            hue = (tonumber(hue) or 0.995) % 1
            for _, item in ipairs(themeTargets) do
                local original = item.original
                local kind = typeof(original)
                local mapped = original
                if kind == "Color3" then
                    mapped = themeColor(original, hue)
                elseif kind == "ColorSequence" then
                    local points = {}
                    for i, keypoint in ipairs(original.Keypoints) do
                        points[i] = ColorSequenceKeypoint.new(
                            keypoint.Time,
                            themeColor(keypoint.Value, hue)
                        )
                    end
                    mapped = ColorSequence.new(points)
                end
                pcall(function() item.object[item.property] = mapped end)
            end
        end

        local panelButton = ui("TextButton",{
            Name = "LKZPanelToggle",
            Text = "",
            AutoButtonColor = false,
            Active = true,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(64,64),
            AnchorPoint = Vector2.new(1,0),
            ZIndex = 30
        },gui)

        local orbAura = ui("Frame",{
            Name = "Aura",
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.fromScale(0.5,0.5),
            Size = UDim2.new(1,26,1,26),
            BackgroundColor3 = Color3.fromRGB(255,45,72),
            BackgroundTransparency = 0.82,
            BorderSizePixel = 0,
            ZIndex = 1
        },panelButton)
        ui("UICorner",{CornerRadius=UDim.new(0,999)},orbAura)
        trackTheme(orbAura,"BackgroundColor3")

        local orbHalo = ui("Frame",{
            Name = "Halo",
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.fromScale(0.5,0.5),
            Size = UDim2.new(1,12,1,12),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 2
        },panelButton)
        ui("UICorner",{CornerRadius=UDim.new(0,999)},orbHalo)
        local orbHaloStroke = ui("UIStroke",{
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = Color3.fromRGB(255,86,106),
            Transparency = 0.4,
            Thickness = 1.3
        },orbHalo)
        trackTheme(orbHaloStroke,"Color")

        local orbOrbit = ui("Frame",{
            Name = "Orbit",
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.fromScale(0.5,0.5),
            Size = UDim2.new(1,10,1,10),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 3
        },panelButton)
        local orbDots = {}
        for i = 1, 2 do
            local dot = ui("Frame",{
                Name = "Spark" .. i,
                AnchorPoint = Vector2.new(0.5,0.5),
                Position = i == 1 and UDim2.new(0.5,0,0,0) or UDim2.new(0.5,0,1,0),
                Size = UDim2.fromOffset(i == 1 and 5 or 3, i == 1 and 5 or 3),
                BackgroundColor3 = i == 1 and Color3.fromRGB(255,150,160) or Color3.fromRGB(255,70,92),
                BackgroundTransparency = i == 1 and 0.12 or 0.35,
                BorderSizePixel = 0,
                Rotation = 45,
                ZIndex = 3
            },orbOrbit)
            ui("UICorner",{CornerRadius=UDim.new(0,1)},dot)
            trackTheme(dot,"BackgroundColor3")
            orbDots[i] = dot
        end

        -- Nucleo: aro, corpo, reflexo e texto. Escala junto no toque.
        local orbCore = ui("Frame",{
            Name = "Core",
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.fromScale(0.5,0.5),
            Size = UDim2.fromScale(1,1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 4
        },panelButton)

        local orbRing = ui("Frame",{
            Name = "Ring",
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.fromScale(0.5,0.5),
            Size = UDim2.fromScale(1,1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 4
        },orbCore)
        ui("UICorner",{CornerRadius=UDim.new(0,999)},orbRing)
        local orbRingStroke = ui("UIStroke",{
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = Color3.fromRGB(255,255,255),
            Transparency = 0.05,
            Thickness = 2.2
        },orbRing)
        local orbRingGradient = ui("UIGradient",{
            Rotation = 0,
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(80,6,20)),
                ColorSequenceKeypoint.new(0.22, Color3.fromRGB(255,74,92)),
                ColorSequenceKeypoint.new(0.36, Color3.fromRGB(255,188,176)),
                ColorSequenceKeypoint.new(0.52, Color3.fromRGB(170,14,40)),
                ColorSequenceKeypoint.new(0.78, Color3.fromRGB(255,104,112)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(64,4,16))
            })
        },orbRingStroke)
        trackTheme(orbRingGradient,"Color")

        local orbBody = ui("Frame",{
            Name = "Body",
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.fromScale(0.5,0.5),
            Size = UDim2.new(1,-7,1,-7),
            BackgroundColor3 = Color3.fromRGB(255,255,255),
            BorderSizePixel = 0,
            ZIndex = 5
        },orbCore)
        ui("UICorner",{CornerRadius=UDim.new(0,999)},orbBody)
        local orbBodyGradient = ui("UIGradient",{
            Rotation = 125,
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(108,8,30)),
                ColorSequenceKeypoint.new(0.42, Color3.fromRGB(34,6,14)),
                ColorSequenceKeypoint.new(0.72, Color3.fromRGB(64,8,22)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(255,52,82))
            })
        },orbBody)
        trackTheme(orbBodyGradient,"Color")
        local orbBodyStroke = ui("UIStroke",{
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = Color3.fromRGB(255,112,126),
            Transparency = 0.55,
            Thickness = 1
        },orbBody)
        trackTheme(orbBodyStroke,"Color")

        local orbFace = ui("Frame",{
            Name = "Face",
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.fromScale(0.5,0.5),
            Size = UDim2.new(1,-7,1,-7),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            ZIndex = 6
        },orbCore)
        ui("UICorner",{CornerRadius=UDim.new(0,999)},orbFace)

        local orbSheen = ui("Frame",{
            Name = "Sheen",
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.new(-0.35,0,0.5,0),
            Size = UDim2.new(0.34,0,1,12),
            Rotation = 22,
            BackgroundColor3 = Color3.fromRGB(255,236,232),
            BackgroundTransparency = 0.45,
            BorderSizePixel = 0,
            ZIndex = 6
        },orbFace)
        ui("UIGradient",{
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.5, 0.15),
                NumberSequenceKeypoint.new(1, 1)
            })
        },orbSheen)

        local orbGloss = ui("Frame",{
            Name = "Gloss",
            AnchorPoint = Vector2.new(0.5,0),
            Position = UDim2.new(0.5,0,0.09,0),
            Size = UDim2.fromScale(0.58,0.32),
            BackgroundColor3 = Color3.fromRGB(255,255,255),
            BackgroundTransparency = 0.74,
            BorderSizePixel = 0,
            Rotation = -8,
            ZIndex = 7
        },orbFace)
        ui("UICorner",{CornerRadius=UDim.new(0,999)},orbGloss)
        ui("UIGradient",{
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.15),
                NumberSequenceKeypoint.new(1, 1)
            })
        },orbGloss)

        local orbMark = ui("TextLabel",{
            Name = "Mark",
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.new(0.5,0,0.5,1),
            Size = UDim2.new(1,0,0,22),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Font = Enum.Font.GothamBlack,
            Text = "LKZ",
            TextSize = 17,
            TextColor3 = Color3.fromRGB(255,255,255),
            ZIndex = 8
        },orbCore)
        local okOrbFont, orbFaceFont = pcall(function()
            local base = Font.fromEnum(Enum.Font.GothamBlack)
            return Font.new(base.Family, base.Weight, Enum.FontStyle.Italic)
        end)
        if okOrbFont and orbFaceFont then
            pcall(function() orbMark.FontFace = orbFaceFont end)
        end
        local orbMarkStroke = ui("UIStroke",{
            ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
            Color = Color3.fromRGB(48,4,14),
            Transparency = 0.3,
            Thickness = 1.2
        },orbMark)
        trackTheme(orbMarkStroke,"Color")
        local orbMarkGradient = ui("UIGradient",{
            Rotation = 18,
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255,214,208)),
                ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255,106,112)),
                ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255,250,246)),
                ColorSequenceKeypoint.new(0.68, Color3.fromRGB(255,64,82)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(176,20,44))
            })
        },orbMark)
        trackTheme(orbMarkGradient,"Color")

        local orbRipple = ui("Frame",{
            Name = "Ripple",
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.fromScale(0.5,0.5),
            Size = UDim2.fromScale(1,1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 9
        },panelButton)
        ui("UICorner",{CornerRadius=UDim.new(0,999)},orbRipple)
        local orbRippleStroke = ui("UIStroke",{
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = Color3.fromRGB(255,96,112),
            Transparency = 1,
            Thickness = 1.8
        },orbRipple)
        trackTheme(orbRippleStroke,"Color")

        applyOrbTheme(0.995)

        -- Joystick virtual (Fly/Ghost).
        local joyBase = ui("Frame",{
            Name = "LKZMovePad",
            Size = UDim2.fromOffset(124,124),
            BackgroundColor3 = dark,
            BackgroundTransparency = 0.42,
            BorderSizePixel = 0,
            Active = true,
            Visible = false,
            ZIndex = 22
        },gui)
        addCorner(joyBase,62)
        addStroke(joyBase,accent,0.2,1.7)

        local joyRing = ui("Frame",{
            Name = "Ring",
            Size = UDim2.fromScale(0.62,0.62),
            Position = UDim2.fromScale(0.5,0.5),
            AnchorPoint = Vector2.new(0.5,0.5),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Active = false,
            ZIndex = 22
        },joyBase)
        addCorner(joyRing,999)
        addStroke(joyRing,Color3.fromRGB(255,120,138),0.45,1)

        local joyKnob = ui("Frame",{
            Name = "Knob",
            Size = UDim2.fromOffset(48,48),
            Position = UDim2.fromScale(0.5,0.5),
            AnchorPoint = Vector2.new(0.5,0.5),
            BackgroundColor3 = Color3.fromRGB(190,30,62),
            BackgroundTransparency = 0.06,
            BorderSizePixel = 0,
            Active = false,
            ZIndex = 23
        },joyBase)
        addCorner(joyKnob,24)
        addStroke(joyKnob,Color3.fromRGB(255,150,165),0.15,1.4)

        local function roundButton(name,label)
            local b = ui("TextButton",{
                Name = name,
                Text = label,
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                TextColor3 = textColor,
                BackgroundColor3 = dark,
                BackgroundTransparency = 0.12,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Active = true,
                Visible = false,
                Size = UDim2.fromOffset(64,56),
                ZIndex = 24
            },gui)
            addCorner(b,15)
            addStroke(b,accent,0.24,1.4)
            return b
        end

        local upButton = roundButton("LKZFlyUp","SUBIR")
        local downButton = roundButton("LKZFlyDown","DESCER")
        local boostButton = roundButton("LKZBoost","TURBO")
        boostButton.TextSize = 9

        local joyRef = nil
        local upRef = nil
        local downRef = nil

        -- Estado do orbe, do painel e do gatilho automatico de mira.
        local orbClock = 0
        local orbScale = 1
        local orbPressed = false
        local orbPressRef = nil
        local orbKick = 0
        local orbRippleT = -1
        local orbOpen = false
        local orbHue = 0.995
        local orbHueClock = 0
        local orbRGB = false
        local orbRGBSpeed = 100
        local orbLastHue = -1
        local touchPoints = {}
        local toolConnections = {}
        local currentCharacterConnections = {}

        local function panelOpen()
            local rootGui = OrionLib and OrionLib.Root
            local shell = rootGui and rootGui:FindFirstChild("Shell")
            return shell ~= nil and shell.Visible == true
        end

        local function releaseAim()
            local had = controls.fireUntil > 0 or controls.wasAiming
            controls.fireUntil = 0
            controls.wasAiming = false
            if had and controls.onAimRelease then
                pcall(controls.onAimRelease)
            end
        end

        -- Janela de mira automatica: cada disparo renova o tempo em que a mira gruda no alvo.
        local function noteShot(duration)
            if not controls.autoAim or controls.destroyed or panelOpen() then return end
            local untilTime = os.clock() + (tonumber(duration) or 0.85)
            if untilTime > controls.fireUntil then
                controls.fireUntil = untilTime
            end
        end

        local FIRE_TOKENS = {
            "fire","shoot","shot","trigger","bullet","projectile","attack","swing",
            "slash","stab","punch","atirar","disparo","tiro","ataque","golpe"
        }
        local NOT_FIRE_TOKENS = {
            "reload","recarreg","ammo","muni","refill","equip","inventory","inventario",
            "move","walk","sprint","jump","crouch","slide","dash","look","camera",
            "interact","chat","ping","menu","spawn","respawn","ready","join","leave"
        }
        local function nameHasToken(name, tokens)
            if type(name) ~= "string" then return false end
            local low = name:lower()
            for _, token in ipairs(tokens) do
                if low:find(token, 1, true) then return true end
            end
            return false
        end

        -- Ferramentas equipadas: Tool.Activated cobre jogos com arma padrao do Roblox.
        local function bindTool(tool)
            if not tool or not tool:IsA("Tool") or toolConnections[tool] then return end
            toolConnections[tool] = tool.Activated:Connect(function()
                noteShot(0.95)
            end)
        end

        local function clearToolConnections()
            for tool, connection in pairs(toolConnections) do
                pcall(function() connection:Disconnect() end)
                toolConnections[tool] = nil
            end
        end

        local function clearCharacterConnections()
            for _, connection in ipairs(currentCharacterConnections) do
                pcall(function() connection:Disconnect() end)
            end
            table.clear(currentCharacterConnections)
        end

        local function bindCharacter(character)
            clearCharacterConnections()
            clearToolConnections()
            if not character then return end

            for _, child in ipairs(character:GetChildren()) do
                if child:IsA("Tool") then bindTool(child) end
            end

            local list = currentCharacterConnections
            list[#list + 1] = character.ChildAdded:Connect(function(child)
                if child:IsA("Tool") then bindTool(child) end
            end)
            list[#list + 1] = character.ChildRemoved:Connect(function(child)
                local connection = toolConnections[child]
                if connection then
                    pcall(function() connection:Disconnect() end)
                    toolConnections[child] = nil
                end
            end)
        end

        -- Remotos de disparo: escuta FireServer/InvokeServer com nomes ou toque de combate ativo.
        local shotHookInstalled, shotOldNamecall, shotInside = false, nil, false

        local function remoteInEquippedTool(inst)
            local character = me.Character
            if not character or not inst then return false end
            local node = inst
            for _ = 1, 6 do
                node = node.Parent
                if not node then return false end
                if node == character then return false end
                if node:IsA("Tool") and node:IsDescendantOf(character) then return true end
            end
            return false
        end

        local function installShotHook()
            if shotHookInstalled then return true end

            local mm = type(hookmetamethod) == "function" and hookmetamethod
                or (type(env.hookmetamethod) == "function" and env.hookmetamethod or nil)
            local rawmeta = type(getrawmetatable) == "function" and getrawmetatable
                or (type(env.getrawmetatable) == "function" and env.getrawmetatable or nil)
            local makeClosure = type(newcclosure) == "function" and newcclosure
                or (type(env.newcclosure) == "function" and env.newcclosure or nil)
            local toggleReadonly = type(setreadonly) == "function" and setreadonly
                or (type(env.setreadonly) == "function" and env.setreadonly or nil)
            local getMethod = type(getnamecallmethod) == "function" and getnamecallmethod
                or (type(env.getnamecallmethod) == "function" and env.getnamecallmethod or nil)

            if not getMethod then return false end

            local function wrapper(self, ...)
                if not shotInside and controls.autoAim and not controls.destroyed then
                    local okMethod, method = pcall(getMethod)
                    if okMethod and (method == "FireServer" or method == "InvokeServer") then
                        shotInside = true
                        local ok, isShot = pcall(function()
                            local className = self.ClassName
                            if className ~= "RemoteEvent" and className ~= "UnreliableRemoteEvent"
                                and className ~= "RemoteFunction" then
                                return false
                            end
                            local name = self.Name
                            if nameHasToken(name, NOT_FIRE_TOKENS) then return false end
                            if remoteInEquippedTool(self) then return true end
                            if nameHasToken(name, FIRE_TOKENS) then return true end
                            return controls.combatTouches > 0
                        end)
                        shotInside = false
                        if ok and isShot then noteShot(0.9) end
                    end
                end

                if not shotOldNamecall then return nil end
                return shotOldNamecall(self, ...)
            end

            local wrapperClosure = makeClosure and makeClosure(wrapper) or wrapper

            if mm then
                local ok, original = pcall(function()
                    return mm(game, "__namecall", wrapperClosure)
                end)
                if ok and type(original) == "function" then
                    shotOldNamecall = original
                    shotHookInstalled = true
                    return true
                end
            end

            if rawmeta then
                local ok, mt = pcall(rawmeta, game)
                if ok and type(mt) == "table" and type(mt.__namecall) == "function" then
                    local original = mt.__namecall
                    local assignOK = pcall(function()
                        if toggleReadonly then pcall(toggleReadonly, mt, false) end
                        mt.__namecall = wrapperClosure
                        if toggleReadonly then pcall(toggleReadonly, mt, true) end
                    end)
                    if assignOK then
                        shotOldNamecall = original
                        shotHookInstalled = true
                        return true
                    end
                end
            end

            return false
        end

        -- Animacao do orbe: respira, gira o aro, varre o brilho, pulsa no toque e segue o tema.
        local function applyOrbMotion(dt)
            local enabled = OrionLib._mobileMotionEnabled ~= false
            local speed = math.clamp(tonumber(OrionLib._mobileMotionSpeed) or 1, 0.1, 2)
            local motion = enabled and speed or 0
            orbClock = orbClock + dt * motion
            orbKick = math.max(0, orbKick - dt * 3.2)

            if orbRippleT >= 0 then
                orbRippleT = orbRippleT + dt
                if orbRippleT > 0.55 then orbRippleT = -1 end
            end

            local targetScale = orbPressed and 0.9 or 1
            orbScale = orbScale + (targetScale - orbScale) * math.min(1, dt * 18)
            local scale = orbScale + math.sin(orbKick * math.pi) * 0.09
            orbCore.Size = UDim2.fromScale(scale, scale)

            local breathe = 0.5 + 0.5 * math.sin(orbClock * (orbOpen and 3.4 or 2.2))
            local auraSize = (orbOpen and 1.16 or 0.94) + breathe * (orbOpen and 0.10 or 0.07)
            orbAura.Size = UDim2.new(auraSize, 20, auraSize, 20)
            orbAura.BackgroundTransparency = orbOpen and (0.66 - breathe * 0.10) or (0.80 - breathe * 0.08)
            orbHalo.Size = UDim2.new(0.98 + breathe * 0.10, 8, 0.98 + breathe * 0.10, 8)
            orbHaloStroke.Transparency = 0.36 + breathe * 0.3

            orbRingGradient.Rotation = (orbClock * (orbOpen and 110 or 66)) % 360
            orbOrbit.Rotation = (-orbClock * (orbOpen and 96 or 54)) % 360

            local sweep = (orbClock * (orbOpen and 0.85 or 0.55)) % 1
            orbSheen.Position = UDim2.new(-0.38 + sweep * 1.76, 0, 0.5, 0)
            orbSheen.BackgroundTransparency = motion > 0 and 0.42 or 1
            orbMarkGradient.Offset = Vector2.new(0.28 * math.sin(orbClock * 0.9), 0)

            local hue = orbRGB
                and ((orbHue + (os.clock() - orbHueClock) * (orbRGBSpeed / 100) * 0.14) % 1)
                or orbHue
            if orbLastHue < 0
                or (orbRGB and math.abs(hue - orbLastHue) > 0.006)
                or (not orbRGB and hue ~= orbLastHue) then
                orbLastHue = hue
                applyOrbTheme(hue)
            end

            if orbRippleT >= 0 then
                local p = orbRippleT / 0.55
                local s = 1 + p * 0.85
                orbRipple.Size = UDim2.fromScale(s, s)
                orbRippleStroke.Transparency = p
            else
                orbRippleStroke.Transparency = 1
            end
        end

        local function resetMovementState()
            joyRef = nil
            upRef = nil
            downRef = nil
            controls.moveX, controls.moveY = 0, 0
            controls.vertical = 0
            joyKnob.Position = UDim2.fromScale(0.5,0.5)
            joyBase.BackgroundTransparency = 0.42
        end

        local function refreshVertical()
            controls.vertical = (upRef and 1 or 0) - (downRef and 1 or 0)
        end

        local function setBoostVisual()
            if controls.boost then
                boostButton.BackgroundColor3 = Color3.fromRGB(132,18,46)
                boostButton.BackgroundTransparency = 0.04
            else
                boostButton.BackgroundColor3 = dark
                boostButton.BackgroundTransparency = 0.12
            end
        end

        local function setPressedVisual(button, pressed)
            button.BackgroundTransparency = pressed and 0.34 or 0.12
        end

        local function isTouchLike(input)
            local kind = input.UserInputType
            return kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1
        end

        local function pointerPosition(input)
            if input.UserInputType == Enum.UserInputType.Touch then
                return input.Position.X, input.Position.Y
            end
            local pos = UIS:GetMouseLocation()
            return pos.X, pos.Y
        end

        local function updateJoystick()
            if not joyRef then return end
            local px, py = pointerPosition(joyRef)
            local pos = joyBase.AbsolutePosition
            local size = joyBase.AbsoluteSize
            local halfX = math.max(size.X * 0.5, 1)
            local halfY = math.max(size.Y * 0.5, 1)
            local dx = (px - (pos.X + halfX)) / halfX
            local dy = (py - (pos.Y + halfY)) / halfY
            local magnitude = math.sqrt(dx*dx + dy*dy)
            if magnitude > 1 then
                dx, dy = dx / magnitude, dy / magnitude
            end
            controls.moveX, controls.moveY = dx, dy
            joyKnob.Position = UDim2.new(0.5, dx * 38, 0.5, dy * 38)
        end

        local function refreshControlsVisibility()
            local movementActive = controls.mode ~= nil
            joyBase.Visible = movementActive
            upButton.Visible = movementActive
            downButton.Visible = movementActive
            boostButton.Visible = movementActive
        end

        local function layoutControls()
            local screenSize = gui and gui.AbsoluteSize
            local width = screenSize and screenSize.X or 0
            local height = screenSize and screenSize.Y or 0
            if width <= 0 or height <= 0 then
                local camera = Workspace.CurrentCamera
                local viewport = camera and camera.ViewportSize
                if not viewport or viewport.X <= 0 or viewport.Y <= 0 then return end
                width, height = viewport.X, viewport.Y
            end

            local topInset = 0
            pcall(function()
                topInset = math.max(0, game:GetService("GuiService"):GetGuiInset().Y)
            end)
            -- Fica abaixo da barra nativa do Roblox para o toque nao ser roubado.
            local floatY = math.clamp(math.max(64, topInset + 10), 64, math.max(64, height * 0.24))

            panelButton.Position = UDim2.fromOffset(width - 18, floatY)

            local joyTop = math.max(40, height - 144)
            joyBase.Position = UDim2.fromOffset(18, joyTop)

            local columnX = math.max(12, width - 80)
            local downY = math.max(60, height - 128 - 56)
            local upY = downY - 64
            local boostY = upY - 64
            local minY = 66
            if boostY < minY then
                local shift = minY - boostY
                boostY = boostY + shift
                upY = upY + shift
                downY = downY + shift
            end

            boostButton.Position = UDim2.fromOffset(columnX, boostY)
            upButton.Position = UDim2.fromOffset(columnX, upY)
            downButton.Position = UDim2.fromOffset(columnX, downY)
        end

        local function pointInside(object, px, py)
            if not object or not object.Visible then return false end
            local pos = object.AbsolutePosition
            local size = object.AbsoluteSize
            return px >= pos.X and py >= pos.Y and px <= pos.X + size.X and py <= pos.Y + size.Y
        end

        local function overOwnControl(px, py)
            if pointInside(panelButton, px, py) then return true end
            if controls.mode then
                return pointInside(joyBase, px, py)
                    or pointInside(upButton, px, py)
                    or pointInside(downButton, px, py)
                    or pointInside(boostButton, px, py)
            end
            return false
        end

        local function releaseAllInputs()
            releaseAim()
            resetMovementState()
            controls.touchCount = 0
            controls.combatTouches = 0
            controls.lookDelta = Vector2.zero
            table.clear(controls.lookTouches)
            table.clear(touchPoints)
            orbPressed = false
            orbPressRef = nil
            setPressedVisual(upButton, false)
            setPressedVisual(downButton, false)
        end

        local function connect(signal, fn)
            local c = signal:Connect(fn)
            controls.connections[#controls.connections + 1] = c
            return c
        end

        connect(panelButton.InputBegan, function(input)
            if isTouchLike(input) and not orbPressRef then
                orbPressRef = input
                orbPressed = true
            end
        end)

        connect(panelButton.Activated, function()
            orbPressed = false
            orbPressRef = nil
            orbKick = 1
            orbRippleT = 0
            if OrionLib and type(OrionLib.TogglePanel) == "function" then
                pcall(OrionLib.TogglePanel)
            end
        end)

        connect(joyBase.InputBegan, function(input)
            if not isTouchLike(input) or not joyBase.Visible or joyRef then return end
            joyRef = input
            joyBase.BackgroundTransparency = 0.28
            updateJoystick()
        end)

        connect(upButton.InputBegan, function(input)
            if not isTouchLike(input) or not upButton.Visible or upRef then return end
            upRef = input
            setPressedVisual(upButton, true)
            refreshVertical()
        end)

        connect(downButton.InputBegan, function(input)
            if not isTouchLike(input) or not downButton.Visible or downRef then return end
            downRef = input
            setPressedVisual(downButton, true)
            refreshVertical()
        end)

        connect(boostButton.Activated, function()
            if not boostButton.Visible then return end
            controls.boost = not controls.boost
            setBoostVisual()
        end)

        connect(UIS.InputBegan, function(input, processed)
            if input.UserInputType ~= Enum.UserInputType.Touch then return end
            controls.touchCount = controls.touchCount + 1

            local px, py = input.Position.X, input.Position.Y
            local own = overOwnControl(px, py)

            if not own and not panelOpen() then
                local width, height = 0, 0
                local camera = Workspace.CurrentCamera
                local viewport = camera and camera.ViewportSize
                if viewport then width, height = viewport.X, viewport.Y end

                -- Zona de combate: lado direito/dedo do botao de tiro (fora da barra superior).
                local combat = (width <= 0 or px > width * 0.42)
                    and (height <= 0 or py > height * 0.16)

                touchPoints[input] = {
                    x = px,
                    y = py,
                    at = os.clock(),
                    moved = 0,
                    combat = combat
                }

                if combat then
                    controls.combatTouches = controls.combatTouches + 1
                end
            end

            if controls.lookGate and controls.lookGate()
                and not processed
                and not own then
                controls.lookTouches[input] = true
            end
        end)

        connect(UIS.InputChanged, function(input)
            local kind = input.UserInputType

            if kind == Enum.UserInputType.Touch then
                local data = touchPoints[input]
                if data then
                    local dx = input.Position.X - data.x
                    local dy = input.Position.Y - data.y
                    local distance = math.sqrt(dx * dx + dy * dy)
                    if distance > data.moved then data.moved = distance end
                end

                if joyRef and input == joyRef then
                    updateJoystick()
                elseif controls.lookTouches[input] and controls.lookGate and controls.lookGate() then
                    local delta = input.Delta
                    local nextDelta = controls.lookDelta + Vector2.new(delta.X, delta.Y)
                    if nextDelta.Magnitude > 260 then
                        nextDelta = nextDelta.Unit * 260
                    end
                    controls.lookDelta = nextDelta
                end
            elseif kind == Enum.UserInputType.MouseMovement and joyRef
                and joyRef.UserInputType == Enum.UserInputType.MouseButton1 then
                updateJoystick()
            end
        end)

        connect(UIS.InputEnded, function(input)
            if input == orbPressRef then
                orbPressRef = nil
                orbPressed = false
                orbKick = math.max(orbKick, 0.45)
            end

            if input.UserInputType == Enum.UserInputType.Touch then
                controls.touchCount = math.max(0, controls.touchCount - 1)
                controls.lookTouches[input] = nil

                local data = touchPoints[input]
                if data then
                    touchPoints[input] = nil
                    if data.combat then
                        controls.combatTouches = math.max(0, controls.combatTouches - 1)
                    end

                    -- Toque rapido sem arrastar: tiro por toque (tap to shoot) ou botao de tiro.
                    local held = os.clock() - data.at
                    if data.moved < 14 and held < 0.42 then
                        noteShot(0.65)
                    end
                end
            end

            if input == joyRef then
                joyRef = nil
                controls.moveX, controls.moveY = 0, 0
                joyKnob.Position = UDim2.fromScale(0.5,0.5)
                joyBase.BackgroundTransparency = 0.42
            end

            if input == upRef then
                upRef = nil
                setPressedVisual(upButton, false)
                refreshVertical()
            end

            if input == downRef then
                downRef = nil
                setPressedVisual(downButton, false)
                refreshVertical()
            end
        end)

        connect(UIS.WindowFocusReleased, releaseAllInputs)

        local cameraConnection = nil
        local function bindViewport()
            if cameraConnection then
                pcall(function() cameraConnection:Disconnect() end)
                cameraConnection = nil
            end
            local camera = Workspace.CurrentCamera
            if camera then
                cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutControls)
                controls.connections[#controls.connections + 1] = cameraConnection
            end
            layoutControls()
        end

        connect(Workspace:GetPropertyChangedSignal("CurrentCamera"), bindViewport)
        pcall(function()
            connect(gui:GetPropertyChangedSignal("AbsoluteSize"), layoutControls)
        end)
        bindViewport()

        bindCharacter(me.Character)
        connect(me.CharacterAdded, function(character)
            bindCharacter(character)
        end)
        connect(me.CharacterRemoving, function()
            bindCharacter(nil)
        end)

        connect(RunService.RenderStepped, function(dt)
            if controls.destroyed then return end
            applyOrbMotion(dt)

            -- Segurar o disparo sem arrastar (botao de tiro) mantem a mira grudada.
            if controls.autoAim and next(touchPoints) ~= nil and not panelOpen() then
                local now = os.clock()
                for _, data in pairs(touchPoints) do
                    if data.combat and now - data.at > 0.12 and data.moved < 14 then
                        noteShot(0.24)
                        break
                    end
                end
            end
        end)

        controls.noteShot = noteShot

        function controls.isAimDown()
            if not controls.autoAim or controls.destroyed then return false end

            if os.clock() < controls.fireUntil then
                controls.wasAiming = true
                return true
            end

            if controls.wasAiming then
                controls.wasAiming = false
                if controls.onAimRelease then pcall(controls.onAimRelease) end
            end

            return false
        end

        function controls.getMove()
            return -controls.moveY, controls.moveX
        end

        function controls.getVertical()
            return controls.vertical
        end

        function controls.isBoost()
            return controls.boost == true
        end

        function controls.setAim(enabled)
            controls.autoAim = enabled == true
            if controls.autoAim then
                installShotHook()
            else
                releaseAim()
            end
        end

        function controls.setPanelOpen(open)
            open = open == true
            if orbOpen == open then return end
            orbOpen = open
            orbKick = 1
            orbRippleT = 0
            orbPressed = false
            orbPressRef = nil

            if open then
                controls.combatTouches = 0
                table.clear(touchPoints)
                releaseAim()
            end
        end

        function controls.applyTheme(hue, isRGB, speed)
            orbHue = (tonumber(hue) or 0.995) % 1
            orbHueClock = os.clock()
            orbRGB = isRGB == true
            if type(speed) == "number" then
                orbRGBSpeed = math.clamp(speed, 10, 200)
            end
            orbLastHue = -1
            if not orbRGB then
                orbLastHue = orbHue
                applyOrbTheme(orbHue)
            end
        end

        function controls.setMode(mode)
            controls.mode = mode
            resetMovementState()
            setPressedVisual(upButton, false)
            setPressedVisual(downButton, false)
            controls.boost = false
            setBoostVisual()
            refreshControlsVisibility()
            layoutControls()
        end

        function controls.getMode()
            return controls.mode
        end

        function controls.setLookGate(gate)
            controls.lookGate = gate
            controls.lookDelta = Vector2.zero
            table.clear(controls.lookTouches)
        end

        function controls.consumeLookDelta()
            local delta = controls.lookDelta
            controls.lookDelta = Vector2.zero
            return delta
        end

        function controls.clearLook()
            controls.lookDelta = Vector2.zero
            table.clear(controls.lookTouches)
        end

        function controls.destroy()
            if controls.destroyed then return end
            controls.destroyed = true
            controls.lookGate = nil
            controls.autoAim = false

            clearCharacterConnections()
            clearToolConnections()
            releaseAim()

            if OrionLib then
                if OrionLib._onPanelVisibility == controls.setPanelOpen then
                    OrionLib._onPanelVisibility = nil
                end
                if OrionLib._applyMobileTheme == controls.applyTheme then
                    OrionLib._applyMobileTheme = nil
                end
            end

            for _, connection in ipairs(controls.connections) do
                pcall(function() connection:Disconnect() end)
            end
            table.clear(controls.connections)

            if cameraConnection then
                pcall(function() cameraConnection:Disconnect() end)
                cameraConnection = nil
            end

            if gui then
                pcall(function() gui:Destroy() end)
                controls.gui = nil
            end
        end

        refreshControlsVisibility()
        setBoostVisual()
        applyOrbMotion(0)
        layoutControls()

        return controls
    end

    if LKZ_IS_MOBILE then
        local ok, result = pcall(buildMobileControls)
        if ok and result then
            lkzMobile = result
            OrionLib._onPanelVisibility = result.setPanelOpen
            OrionLib._applyMobileTheme = result.applyTheme
        else
            issue("mobile", result)
        end
    end

    controller.StopMobile = function()
        if lkzMobile then
            pcall(function() lkzMobile.destroy() end)
            lkzMobile = nil
        end
    end
end

local function getESPGui()
    if not espGui then
        espGui = ui("ScreenGui",{
            Name = "LKZ_ESP_Overlay",
            ResetOnSpawn = false,
            Enabled = state.espOpacity > 0,
            IgnoreGuiInset = true,
            DisplayOrder = 99,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        },me:WaitForChild("PlayerGui"))
    end

    return espGui
end

local function newLine(parent)
    return ui("Frame",{
        BackgroundColor3 = baseColor,
        BackgroundTransparency = 1-state.espOpacity,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5,0.5),
        Visible = false,
        Active = false
    }, parent)
end

local function newText(parent, width, height)
    return ui("TextLabel",{
        Size = UDim2.fromOffset(width,height),
        AnchorPoint = Vector2.new(0.5,0.5),
        BackgroundTransparency = 1,
        TextColor3 = white,
        TextStrokeTransparency = 0.15,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        Visible = false,
        Active = false
    }, parent)
end

local function newVisual(player, character)
    local root = ui("Frame",{
        Name = "Player_" .. player.UserId,
        Size = UDim2.fromScale(1,1),
        BackgroundTransparency = 1,
        Visible = false,
        Active = false
    }, getESPGui())

    local v = {
        character = character,
        player = player,
        root = root,
        lines = {},
        lineCount = 0,
        parts = {},
        penalty = 0,
        tracer = newLine(root)
    }

    v.tag = newText(root, 130, 16)
    v.name = newText(root, 220, 16)
    v.distance = newText(root, 150, 15)
    v.hp = newText(root, 120, 15)
    v.boxLines = {}

    for i = 1, 4 do
        v.boxLines[i] = newLine(root)
    end

    v.bar = ui("Frame",{
        Size = UDim2.fromOffset(64,5),
        AnchorPoint = Vector2.new(0.5,0.5),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false
    },root)

    -- As duas metades da barra ficam lado a lado para nao somar opacidades.
    v.empty = ui("Frame",{
        AnchorPoint=Vector2.new(0,0),
        Position=UDim2.fromScale(0,0),
        Size=UDim2.fromScale(1,1),
        BackgroundColor3=Color3.fromRGB(24,24,28),
        BorderSizePixel=0
    },v.bar)

    v.fill = ui("Frame",{
        Size = UDim2.fromScale(1,1),
        BackgroundColor3 = Color3.fromRGB(50,230,90),
        BorderSizePixel = 0
    },v.bar)

    visualOpacity(v)
    visuals[player] = v

    return v
end

local function removeVisual(player)
    local v = visuals[player]

    if v then
        v.root:Destroy()
        visuals[player] = nil
    end
end

local function removeHighlight(player)
    if highlights[player] then
        highlights[player]:Destroy()
    end

    highlights[player] = nil
    highlightPenalty[player] = nil
end

local function applyHighlight(player, character)
    removeHighlight(player)

    if not state.esp or destroyed or player == me or not character then return end

    local h = Instance.new("Highlight")
    h.Name = "OrionPC_RGB"
    h.Adornee = character
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlightPenalty[player] = 0

    highlightOpacity(h, 0)

    local initialColor = state.espRGB
        and Color3.fromHSV((tick() * math.max(state.speed, 0.01)) % 1, 1, 1)
        or baseColor
    h.FillColor = initialColor
    h.OutlineColor = initialColor
    h.Enabled = not state.espTeam or relation(player) ~= allyTag
    h.Parent = character

    highlights[player] = h
end

-- NPCs usam um registro próprio para não interferir nos visuais indexados por Player.
local universalHighlights = {}
local universalScanGeneration = 0

local function removeUniversalHighlight(model)
    local record = universalHighlights[model]
    if not record then return end
    if record.deathConnection then record.deathConnection:Disconnect() end
    if record.highlight then record.highlight:Destroy() end
    universalHighlights[model] = nil
end

local function applyUniversalHighlight(model)
    if not EspEnabled or destroyed or not model or not model:IsA("Model") then return end
    if model == me.Character or Players:GetPlayerFromCharacter(model) then return end

    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        root = model:FindFirstChild("Head", true)
    end
    if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then return end

    local current = universalHighlights[model]
    if current and current.highlight and current.highlight.Parent then
        if current.humanoid == humanoid then return end
        removeUniversalHighlight(model)
    end

    local highlight = Instance.new("Highlight")
    highlight.Name = "LKZ_UniversalRGB"
    highlight.Adornee = model
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.FillTransparency = 0.45
    highlight.OutlineTransparency = 0

    local color = state.espRGB
        and Color3.fromHSV((tick() * math.max(state.speed, 0.01)) % 1, 1, 1)
        or baseColor
    highlight.FillColor = color
    highlight.OutlineColor = color
    highlight.Enabled = state.espOpacity > 0
    highlight.Parent = model

    local record = {highlight=highlight, humanoid=humanoid}
    record.deathConnection = humanoid.Died:Connect(function()
        removeUniversalHighlight(model)
    end)
    universalHighlights[model] = record
end

local function refreshUniversalESP()
    universalScanGeneration = universalScanGeneration + 1
    local generation = universalScanGeneration

    if not EspEnabled or destroyed then
        local toRemove = {}
        for model in pairs(universalHighlights) do toRemove[#toRemove+1] = model end
        for _, model in ipairs(toRemove) do removeUniversalHighlight(model) end
        return
    end

    task.spawn(function()
        for index, object in ipairs(Workspace:GetDescendants()) do
            if generation ~= universalScanGeneration or not EspEnabled or destroyed then return end
            if object:IsA("Humanoid") and object.Parent and object.Parent:IsA("Model") then
                applyUniversalHighlight(object.Parent)
            end
            if index % 350 == 0 then task.wait() end
        end
    end)
end

local function updateUniversalESP()
    if not EspEnabled then return end

    local speed = math.clamp((state.speed or 0.2) * 1.25, 0.01, 2)
    local rgbColor = Color3.fromHSV((tick() * speed) % 1, 1, 1)
    local color = state.espRGB and rgbColor or baseColor
    local outlineTransparency = math.clamp(1 - state.espOpacity, 0, 1)
    local fillTransparency = math.clamp(
        1 - (1 - state.transparency) * state.espOpacity, 0, 1
    )

    for model, record in pairs(universalHighlights) do
        local humanoid, highlight = record.humanoid, record.highlight
        if not model.Parent or not model:IsDescendantOf(Workspace)
            or not humanoid or humanoid.Health <= 0
            or not highlight or not highlight.Parent then
            removeUniversalHighlight(model)
        else
            highlight.Enabled = state.espOpacity > 0
            highlight.FillColor = color
            highlight.OutlineColor = color
            highlight.FillTransparency = fillTransparency
            highlight.OutlineTransparency = outlineTransparency
        end
    end
end

connect(Workspace.DescendantAdded, function(object)
    if not EspEnabled then return end

    local model
    if object:IsA("Humanoid") then
        model = object.Parent
    elseif object:IsA("BasePart") then
        model = object:FindFirstAncestorOfClass("Model")
    end
    if not model then return end

    task.delay(0.12, function()
        if EspEnabled and model.Parent and model:IsDescendantOf(Workspace) then
            applyUniversalHighlight(model)
        end
    end)
end)

connect(Workspace.DescendantRemoving, function(object)
    if object:IsA("Model") and universalHighlights[object] then
        removeUniversalHighlight(object)
    elseif object:IsA("Humanoid") and object.Parent then
        local model = object.Parent
        task.defer(function()
            if not model:FindFirstChildOfClass("Humanoid") then removeUniversalHighlight(model) end
        end)
    end
end)

local function attach(player, character)
    removeVisual(player)
    applyHighlight(player, character)
end

local function untrack(player)
    if tracked[player] then
        for _, c in ipairs(tracked[player]) do
            c:Disconnect()
        end
    end

    tracked[player] = nil
    highlightPenalty[player] = nil
    occlusionCache[player] = nil
    removeHighlight(player)
    removeVisual(player)
end

local function track(player)
    if player == me or tracked[player] or not anyESP() then return end

    tracked[player] = {
        player.CharacterAdded:Connect(function(character)
            attach(player, character)
        end),

        player.CharacterRemoving:Connect(function(character)
            local v = visuals[player]

            if v and v.character == character then
                removeVisual(player)
            end

            local h = highlights[player]

            if h and h.Adornee == character then
                removeHighlight(player)
            end
        end)
    }

    if player.Character then
        attach(player, player.Character)
    end
end

local function refreshESP()
    refreshUniversalESP()

    if anyESP() then
        for _, player in ipairs(Players:GetPlayers()) do
            track(player)

            local character = player.Character

            if state.esp and player ~= me and character and not highlights[player] then
                applyHighlight(player, character)
            elseif not state.esp then
                removeHighlight(player)
            end

            if not anyOverlay() then
                removeVisual(player)
            end
        end
    else
        local list = {}

        for player in pairs(tracked) do
            table.insert(list, player)
        end

        for _, player in ipairs(list) do
            untrack(player)
        end
    end

    if (destroyed or not anyOverlay()) and espGui then
        espGui:Destroy()
        espGui = nil
    end
end

local function setESP(value)
    state.esp = value and not destroyed
    EspEnabled = state.esp
    refreshESP()
    pcall(refreshLayoutPreview)
end

local function setESPOption(key, value)
    state[key] = value and not destroyed
    refreshESP()
    pcall(refreshLayoutPreview)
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
    if not a or not b then
        obj.Visible = false
        return
    end

    local delta = b-a
    local length = delta.Magnitude

    if length < 0.5 then
        obj.Visible = false
        return
    end

    local center = (a+b)*0.5

    obj.Position = UDim2.fromOffset(center.X,center.Y)
    obj.Size = UDim2.fromOffset(length,state.lineThickness)
    obj.Rotation = math.deg(math.atan2(delta.Y,delta.X))

    if obj.BackgroundColor3 ~= color then
        obj.BackgroundColor3 = color
    end

    if not obj.Visible then
        obj.Visible = true
    end
end

local updateESP

do
    -- LKZ SMART SKELETON: reconhece ossos por nome normalizado em qualquer
    -- personagem (R6, R15, pacotes, morphs e rigs personalizados) e tambem
    -- monta o esqueleto real a partir das articulacoes Motor6D/Weld.
    local skeletonAliases = {}

    local function skeletonRegister(canonical, names)
        for _, name in ipairs(names) do
            skeletonAliases[name] = canonical
        end
    end

    skeletonRegister("head", {"head","cabeca","skull","cranio"})
    skeletonRegister("uppertorso", {"uppertorso","upperchest","upperbody","chest","torso","body","trunk","tronco","peito"})
    skeletonRegister("lowertorso", {"lowertorso","lowerbody","pelvis","hips","hip","waist","quadril","cintura"})
    skeletonRegister("leftupperarm", {"leftupperarm","lupperarm","leftarm","larm","leftshoulder","bracoesquerdo","braoesquerdo"})
    skeletonRegister("leftlowerarm", {"leftlowerarm","llowerarm","leftforearm","lforearm","leftelbow","antebracoesquerdo"})
    skeletonRegister("lefthand", {"lefthand","lhand","handleft","maoesquerda"})
    skeletonRegister("rightupperarm", {"rightupperarm","rupperarm","rightarm","rarm","rightshoulder","bracodireito"})
    skeletonRegister("rightlowerarm", {"rightlowerarm","rlowerarm","rightforearm","rforearm","rightelbow","antebracodireito"})
    skeletonRegister("righthand", {"righthand","rhand","handright","maodireita"})
    skeletonRegister("leftupperleg", {"leftupperleg","lupperleg","leftleg","lleg","leftthigh","pernaesquerda"})
    skeletonRegister("leftlowerleg", {"leftlowerleg","llowerleg","leftcalf","leftshin","canelaesquerda"})
    skeletonRegister("leftfoot", {"leftfoot","lfoot","footleft","peesquerdo"})
    skeletonRegister("rightupperleg", {"rightupperleg","rupperleg","rightleg","rleg","rightthigh","pernadireita"})
    skeletonRegister("rightlowerleg", {"rightlowerleg","rlowerleg","rightcalf","rightshin","caneladireita"})
    skeletonRegister("rightfoot", {"rightfoot","rfoot","footright","pedireito"})

    local function skeletonNormalize(name)
        local text = tostring(name or "")
        text = text:gsub("(%l)(%u)", "%1 %2")
        text = string.lower(text)
        return (text:gsub("[^a-z0-9]", ""))
    end

    local function skeletonCanonical(name)
        return skeletonAliases[skeletonNormalize(name)]
    end

    local function skeletonPart(part, character)
        if not part or not part:IsA("BasePart") then return false end
        if part.Name == "HumanoidRootPart" then return false end

        local parent = part.Parent

        while parent and parent ~= character do
            if parent:IsA("Accessory") or parent:IsA("Accoutrement") or parent:IsA("Tool") then
                return false
            end
            parent = parent.Parent
        end

        return parent == character
    end

    local function smartRootPart(character, humanoid)
        local root = part(character, "HumanoidRootPart")
        if root then return root end

        if humanoid and humanoid.RootPart and humanoid.RootPart:IsA("BasePart") then
            return humanoid.RootPart
        end

        local primary = character.PrimaryPart
        if primary and primary:IsA("BasePart") then return primary end

        local ok, descendants = pcall(function() return character:GetDescendants() end)

        if ok and type(descendants) == "table" then
            for _, obj in ipairs(descendants) do
                if skeletonPart(obj, character) then return obj end
            end
        end

        return nil
    end

    local function cachedPart(v, name)
        local obj = v.parts[name]
        local wanted = skeletonCanonical(name)

        if obj and obj.Parent == v.character
            and (obj.Name == name or (wanted ~= nil and skeletonCanonical(obj.Name) == wanted)) then
            return obj
        end

        obj = part(v.character, name)

        if not obj and wanted then
            local ok, descendants = pcall(function() return v.character:GetDescendants() end)

            if ok and type(descendants) == "table" then
                for _, candidate in ipairs(descendants) do
                    if skeletonPart(candidate, v.character)
                        and skeletonCanonical(candidate.Name) == wanted then
                        obj = candidate
                        break
                    end
                end
            end
        end

        v.parts[name] = obj
        return obj
    end

    local function buildSmartRig(character)
        local ok, descendants = pcall(function() return character:GetDescendants() end)
        if not ok or type(descendants) ~= "table" then return nil end

        local parts, partSet, motors, recipes = {}, {}, {}, {}

        for _, obj in ipairs(descendants) do
            if skeletonPart(obj, character) then
                parts[#parts + 1] = obj
                partSet[obj] = true
            end
        end

        if #parts == 0 then return nil end

        -- 1) Motor6D: desenha cada osso usando a articulacao real (funciona em
        --    R6, R15, pacotes e rigs personalizados, mesmo com nomes trocados).
        for _, obj in ipairs(descendants) do
            if obj:IsA("Motor6D") then
                local okJoin, p0, p1, c0 = pcall(function()
                    return obj.Part0, obj.Part1, obj.C0.Position
                end)

                if okJoin and partSet[p0] and partSet[p1] then
                    motors[#motors + 1] = {
                        motor = obj,
                        part0 = p0,
                        part1 = p1,
                        c0 = c0
                    }
                end
            end
        end

        if #motors > 0 then
            local incoming, outgoing = {}, {}

            for index, m in ipairs(motors) do
                local ins = incoming[m.part1]
                if not ins then ins = {}; incoming[m.part1] = ins end
                ins[#ins + 1] = index

                local outs = outgoing[m.part0]
                if not outs then outs = {}; outgoing[m.part0] = outs end
                outs[#outs + 1] = index
            end

            for part, ins in pairs(incoming) do
                local first = ins[1]
                local outs = outgoing[part]

                if outs and #outs > 0 then
                    for _, outIndex in ipairs(outs) do
                        recipes[#recipes + 1] = {
                            kind = "jointJoint",
                            a = first,
                            b = outIndex
                        }
                    end
                else
                    recipes[#recipes + 1] = {
                        kind = "jointTip",
                        joint = first,
                        part = part
                    }
                end
            end

            for part, outs in pairs(outgoing) do
                if not incoming[part] then
                    for _, outIndex in ipairs(outs) do
                        recipes[#recipes + 1] = {
                            kind = "centerJoint",
                            part = part,
                            joint = outIndex
                        }
                    end
                end
            end
        end

        -- 2) Sem Motor6D: usa Weld/JointInstance/WeldConstraint entre as pecas.
        if #recipes == 0 then
            local seenLinks = {}

            for _, obj in ipairs(descendants) do
                if #recipes >= 64 then break end

                if obj:IsA("JointInstance") or obj:IsA("WeldConstraint") then
                    local okJoin, p0, p1 = pcall(function()
                        return obj.Part0, obj.Part1
                    end)

                    if okJoin and partSet[p0] and partSet[p1] and p0 ~= p1 then
                        local set0 = seenLinks[p0]
                        if not set0 then set0 = {}; seenLinks[p0] = set0 end

                        if not set0[p1] then
                            set0[p1] = true
                            recipes[#recipes + 1] = { kind = "partPart", a = p0, b = p1 }
                        end
                    end
                end
            end
        end

        -- 3) Sem articulacoes: monta o esqueleto por nomes flexiveis
        --    (R6, R15, variacoes com espaco, underscore, camelCase etc.).
        if #recipes == 0 then
            local named = {}

            for _, p in ipairs(parts) do
                local canonical = skeletonCanonical(p.Name)
                if canonical and not named[canonical] then
                    named[canonical] = p
                end
            end

            local function addLink(a, b)
                if a and b and a ~= b then
                    recipes[#recipes + 1] = { kind = "partPart", a = a, b = b }
                end
            end

            local headPart = named.head
            local upper = named.uppertorso or named.lowertorso
            local lower = named.lowertorso or upper

            addLink(headPart, upper)
            addLink(upper, lower)

            local torsoForArms = upper or lower
            local torsoForLegs = lower or upper

            addLink(torsoForArms, named.leftupperarm or named.leftlowerarm or named.lefthand)

            if named.leftupperarm and named.leftlowerarm then
                addLink(named.leftupperarm, named.leftlowerarm)
            end

            if (named.leftlowerarm or named.leftupperarm) and named.lefthand then
                addLink(named.leftlowerarm or named.leftupperarm, named.lefthand)
            end

            addLink(torsoForArms, named.rightupperarm or named.rightlowerarm or named.righthand)

            if named.rightupperarm and named.rightlowerarm then
                addLink(named.rightupperarm, named.rightlowerarm)
            end

            if (named.rightlowerarm or named.rightupperarm) and named.righthand then
                addLink(named.rightlowerarm or named.rightupperarm, named.righthand)
            end

            addLink(torsoForLegs, named.leftupperleg or named.leftlowerleg or named.leftfoot)

            if named.leftupperleg and named.leftlowerleg then
                addLink(named.leftupperleg, named.leftlowerleg)
            end

            if (named.leftlowerleg or named.leftupperleg) and named.leftfoot then
                addLink(named.leftlowerleg or named.leftupperleg, named.leftfoot)
            end

            addLink(torsoForLegs, named.rightupperleg or named.rightlowerleg or named.rightfoot)

            if named.rightupperleg and named.rightlowerleg then
                addLink(named.rightupperleg, named.rightlowerleg)
            end

            if (named.rightlowerleg or named.rightupperleg) and named.rightfoot then
                addLink(named.rightlowerleg or named.rightupperleg, named.rightfoot)
            end

            local function addTip(target, from, factor)
                if target and from and target ~= from then
                    recipes[#recipes + 1] = {
                        kind = "partTip",
                        part = target,
                        from = from,
                        factor = factor or 0.45
                    }
                end
            end

            addTip(headPart, upper, 0.55)
            addTip(named.lefthand, named.leftlowerarm or named.leftupperarm or torsoForArms, 0.35)
            addTip(named.righthand, named.rightlowerarm or named.rightupperarm or torsoForArms, 0.35)
            addTip(named.leftfoot, named.leftlowerleg or named.leftupperleg or torsoForLegs, 0.35)
            addTip(named.rightfoot, named.rightlowerleg or named.rightupperleg or torsoForLegs, 0.35)

            -- Rigs estilo R6 sem articulacoes: estende braco/perna inteiros.
            if not named.leftlowerarm and not named.lefthand then
                addTip(named.leftupperarm, torsoForArms, 0.45)
            end

            if not named.rightlowerarm and not named.righthand then
                addTip(named.rightupperarm, torsoForArms, 0.45)
            end

            if not named.leftlowerleg and not named.leftfoot then
                addTip(named.leftupperleg, torsoForLegs, 0.55)
            end

            if not named.rightlowerleg and not named.rightfoot then
                addTip(named.rightupperleg, torsoForLegs, 0.55)
            end
        end

        -- 4) Ultimo recurso: personagem totalmente fora do padrao, conecta as
        --    pecas a partir da maior parte (torso/corpo) para ainda aparecer.
        if #recipes == 0 and #parts >= 2 and #parts <= 32 then
            table.sort(parts, function(a, b)
                local sa, sb = a.Size, b.Size
                return sa.X * sa.Y * sa.Z > sb.X * sb.Y * sb.Z
            end)

            local anchor = parts[1]

            for i = 2, #parts do
                recipes[#recipes + 1] = { kind = "partPart", a = anchor, b = parts[i] }
            end
        end

        return {
            character = character,
            parts = parts,
            motors = motors,
            recipes = recipes,
            at = 0
        }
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

        if state.skeleton and v.character and v.character.Parent then
            local now = os.clock()
            local rig = v.rig
            local firstPart = rig and rig.parts and rig.parts[1]

            if not rig or rig.character ~= v.character or now - (rig.at or 0) >= 0.4
                or (firstPart and not firstPart.Parent) then
                rig = buildSmartRig(v.character)
                if rig then rig.at = now end
                v.rig = rig
            end

            if rig and #rig.recipes > 0 then
                for _, m in ipairs(rig.motors) do
                    m._w = m.part0.CFrame:PointToWorldSpace(m.c0)
                    m._p = project(camera, m._w)
                end

                for _, recipe in ipairs(rig.recipes) do
                    local a, b = nil, nil
                    local kind = recipe.kind

                    if kind == "jointJoint" then
                        local ma, mb = rig.motors[recipe.a], rig.motors[recipe.b]
                        if ma and mb then
                            a, b = ma._p, mb._p
                        end
                    elseif kind == "jointTip" then
                        local m, target = rig.motors[recipe.joint], recipe.part
                        if m and target and target.Parent then
                            a = m._p
                            b = project(camera, target.Position * 2 - m._w)
                        end
                    elseif kind == "centerJoint" then
                        local target, m = recipe.part, rig.motors[recipe.joint]
                        if target and target.Parent and m then
                            a = project(camera, target.Position)
                            b = m._p
                        end
                    elseif kind == "partPart" then
                        if recipe.a.Parent and recipe.b.Parent then
                            a = project(camera, recipe.a.Position)
                            b = project(camera, recipe.b.Position)
                        end
                    elseif kind == "partTip" then
                        if recipe.part.Parent and recipe.from.Parent then
                            local startPos = recipe.part.Position
                            local dir = startPos - recipe.from.Position
                            a = project(camera, startPos)
                            b = project(camera, startPos + dir * (recipe.factor or 0.45))
                        end
                    end

                    count = count + 1
                    segment(v, count, a, b, color)
                end
            end
        end

        for i = count + 1, v.lineCount do
            local line = v.lines[i]

            if line and line.Visible then
                line.Visible = false
            end
        end

        v.lineCount = count
    end

    local function show(object, on)
        if object.Visible ~= on then
            object.Visible = on
        end
    end

    local function label(obj, point, offset, content, color)
        show(obj,true)

        obj.Position = UDim2.fromOffset(point.X,point.Y+offset)

        if obj.Text ~= content then
            obj.Text = content
        end

        if obj.TextColor3 ~= color then
            obj.TextColor3 = color
        end
    end

    local function placeLayoutLabel(object,point,side,slot,width,content,color,layoutKey)
        local x,y=point.X,point.Y
        local custom=espLayoutCustom[layoutKey]

        if custom then
            x,y=point.X+custom.x,point.Y+custom.y
        else
            local offsets={[0]=9,[1]=25,[2]=66}
            local offset=offsets[slot] or (22+slot*16)
            if side=="Top" then y=y-offset
            elseif side=="Bottom" then y=y+offset
            elseif side=="Left" then x=x-(width*.5+18); y=y+(slot-1)*16
            elseif side=="Right" then x=x+(width*.5+18); y=y+(slot-1)*16 end
        end

        label(object,Vector2.new(x,y),0,content,color)
    end

    local function updateHealthLayout(v,point,humanoid)
        local side=espLayout.health or "Top"
        local vertical=side=="Left" or side=="Right"
        local x,y=point.X,point.Y

        local custom=espLayoutCustom.health
        if custom then
            x,y=point.X+custom.x,point.Y+custom.y
            side=custom.side or side
            vertical=side=="Left" or side=="Right"
            if vertical then
                v.bar.Size=UDim2.fromOffset(8,170)
                v.hp.Position=UDim2.fromOffset(x,y-96)
            else
                v.bar.Size=UDim2.fromOffset(64,6)
                v.hp.Position=UDim2.fromOffset(x,y+(side=="Top" and -11 or 11))
            end
        elseif side=="Left" then
            x,y=point.X-76,point.Y+80
            v.bar.Size=UDim2.fromOffset(8,170)
            v.hp.Position=UDim2.fromOffset(x,y-96)
        elseif side=="Right" then
            x,y=point.X+76,point.Y+80
            v.bar.Size=UDim2.fromOffset(8,170)
            v.hp.Position=UDim2.fromOffset(x,y-96)
        elseif side=="Top" then
            y=point.Y-41
            v.bar.Size=UDim2.fromOffset(64,6)
            v.hp.Position=UDim2.fromOffset(point.X,point.Y-51)
        else
            y=point.Y+41
            v.bar.Size=UDim2.fromOffset(64,6)
            v.hp.Position=UDim2.fromOffset(point.X,point.Y+51)
        end

        v.bar.Position=UDim2.fromOffset(x,y)

        local hp,cap=humanoid.Health,humanoid.MaxHealth
        local ratio=math.clamp(hp/math.max(cap,1),0,1)

        v.empty.Position=UDim2.fromScale(0,0)
        v.empty.Size=UDim2.fromScale(1,1)

        if vertical then
            v.fill.AnchorPoint=Vector2.new(0,1)
            v.fill.Position=UDim2.new(0,0,1,0)
            v.fill.Size=UDim2.new(1,0,ratio,0)
        else
            v.fill.AnchorPoint=Vector2.new(0,0)
            v.fill.Position=UDim2.new(0,0,0,0)
            v.fill.Size=UDim2.new(ratio,0,1,0)
        end

        if hp~=v.hpLast or cap~=v.capLast then
            v.hpLast,v.capLast=hp,cap
            v.fill.BackgroundColor3=Color3.fromHSV(ratio/3,.85,1)
            v.hpText=string.format("%d / %d HP",math.ceil(hp),math.ceil(cap))
        end

        show(v.hp,true)
        v.hp.Text=v.hpText or "0 / 0 HP"
        v.hp.TextColor3=white
    end

    local function updateLabels(v, player, point, rootPart, ownRoot, humanoid, color, tag)
        if not point then
            if v.labels then
                show(v.tag,false)
                show(v.name,false)
                show(v.bar,false)
                show(v.hp,false)
                show(v.distance,false)
                v.labels=false
            end
            return
        end

        v.labels=true

        if state.names then
            if v.display~=player.DisplayName or v.username~=player.Name then
                v.display,v.username=player.DisplayName,player.Name
                v.title=v.display==v.username and v.username or (v.display.." (@"..v.username..")")
            end
            placeLayoutLabel(v.name,point,espLayout.name or "Top",0,220,v.title,color,"name")
        else
            show(v.name,false)
        end

        if state.identify then
            placeLayoutLabel(v.tag,point,espLayout.identify or "Top",1,130,tag.text,tag.color,"identify")
        else
            show(v.tag,false)
        end

        show(v.bar,state.health)
        if state.health then
            updateHealthLayout(v,point,humanoid)
        else
            show(v.hp,false)
        end

        if state.distance and ownRoot then
            local distance=math.floor((rootPart.Position-ownRoot.Position).Magnitude+.5)
            if distance~=v.lastDistance then
                v.lastDistance=distance
                v.distanceText=tostring(distance).." studs"
            end
            placeLayoutLabel(v.distance,point,espLayout.distance or "Top",2,150,v.distanceText,white,"distance")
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

        return p.X >= -pad
            and p.Y >= -pad
            and p.X <= size.X+pad
            and p.Y <= size.Y+pad
    end

    local rgbClock, lastRGB = 1, baseColor

    local espSight = RaycastParams.new()
    espSight.FilterType = Enum.RaycastFilterType.Exclude
    espSight.IgnoreWater = true

    -- Visibilidade inteligente premium: amostra cabeca, tronco e raiz.
    -- O alvo so e considerado oculto quando todos os pontos validos estao bloqueados.
    -- Cache curto evita varios raycasts repetidos a cada quadro.
    local function espOccluded(player, character, rootPart, camera, now)
        local cache = occlusionCache[player]
        if cache and cache.character == character and now - cache.at < 0.085 then
            return cache.occluded
        end

        local occluded = false
        if camera and rootPart and rootPart.Parent then
            local ignore = {character}
            if me.Character then ignore[#ignore + 1] = me.Character end
            espSight.FilterDescendantsInstances = ignore

            local points = {}
            local head = character:FindFirstChild("Head",true)
            local upper = character:FindFirstChild("UpperTorso",true)
                or character:FindFirstChild("Torso",true)
                or character:FindFirstChild("Chest",true)

            if head and head:IsA("BasePart") then
                points[#points+1] = head.Position
            end
            if upper and upper:IsA("BasePart") then
                points[#points+1] = upper.Position
            end
            points[#points+1] = rootPart.Position + Vector3.new(0,1.1,0)

            local origin = camera.CFrame.Position
            occluded = true

            for _,targetPos in ipairs(points) do
                local delta = targetPos-origin
                if delta.Magnitude > 0.05 then
                    local hit = Workspace:Raycast(origin,delta,espSight)
                    if not hit or hit.Instance:IsDescendantOf(character) then
                        occluded = false
                        break
                    end
                end
            end
        end

        occlusionCache[player] = {character=character,at=now,occluded=occluded}
        return occluded
    end

    local function setVisualPenalty(v, penalty)
        if (v.penalty or 0) == penalty then return end
        v.penalty = penalty
        visualOpacity(v)
    end

    local function drawBox(v, camera, rootPart, humanoid, color)
        local boxLines = v.boxLines
        if not boxLines then return end

        local headPart = cachedPart(v, "Head")
        local top = headPart and project(camera, headPart.Position + Vector3.new(0, headPart.Size.Y * 0.5 + 0.35, 0))
        local hip = (humanoid and tonumber(humanoid.HipHeight)) or 2
        local bottom = project(camera, rootPart.Position - Vector3.new(0, hip + rootPart.Size.Y * 0.5, 0))

        if not top or not bottom then
            for _, line in ipairs(boxLines) do
                if line.Visible then show(line, false) end
            end
            return
        end

        local boxHeight = math.max(bottom.Y - top.Y, 18)
        local boxWidth = math.max(boxHeight * 0.56, 14)
        local centerX = (top.X + bottom.X) * 0.5
        local leftX, rightX = centerX - boxWidth * 0.5, centerX + boxWidth * 0.5
        local topLeft = Vector2.new(leftX, top.Y)
        local topRight = Vector2.new(rightX, top.Y)
        local bottomLeft = Vector2.new(leftX, bottom.Y)
        local bottomRight = Vector2.new(rightX, bottom.Y)

        drawLine(boxLines[1], topLeft, topRight, color)
        drawLine(boxLines[2], bottomLeft, bottomRight, color)
        drawLine(boxLines[3], topLeft, bottomLeft, color)
        drawLine(boxLines[4], topRight, bottomRight, color)
    end

    updateESP = function(camera,dt)
        if not anyESP() then return end
        local now = os.clock()

        local overlay = anyOverlay()
        local labels = state.identify or state.names or state.health or state.distance
        local ownRoot = state.distance and me.Character and part(me.Character,"HumanoidRootPart")
        local size = overlay and camera and camera.ViewportSize
        local fov = size and camera.FieldOfView

        local scale = type(fov) == "number"
            and fov > 0
            and 6*size.Y/math.tan(math.rad(fov)*0.5)

        local tracerOrigin
        if size and state.tracer then
            local custom=espLayoutCustom.tracer
            if custom then
                tracerOrigin=Vector2.new(size.X*custom.x,size.Y*custom.y)
            else
                local side=espLayout.tracer or "Bottom"
                if side=="Top" then tracerOrigin=Vector2.new(size.X*.5,2)
                elseif side=="Left" then tracerOrigin=Vector2.new(2,size.Y*.5)
                elseif side=="Right" then tracerOrigin=Vector2.new(size.X-2,size.Y*.5)
                else tracerOrigin=Vector2.new(size.X*.5,size.Y-2) end
            end
        end

        rgbClock = rgbClock + dt

        local refresh = rgbClock >= perf.rgb

        if refresh then
            rgbClock = rgbClock % perf.rgb
            lastRGB = Color3.fromHSV((now*state.speed)%1,1,1)
        end

        local color = state.espRGB and lastRGB or baseColor

        for player in pairs(tracked) do
            local character = player.Character
            local v = visuals[player]

            if v and v.character ~= character then
                removeVisual(player)
                v = nil
            end

            local h = highlights[player]
            local rootPart, humanoid
            local tag = (state.identify or state.espTeam) and relation(player) or unknownTag

            if character and not (state.espTeam and tag == allyTag) then
                humanoid = v and v.humanoid

                if not humanoid or humanoid.Parent ~= character then
                    humanoid = character:FindFirstChildOfClass("Humanoid")

                    if v then
                        v.humanoid = humanoid
                    end
                end

                -- Raiz inteligente: HumanoidRootPart padrao ou PrimaryPart/RootPart
                -- em personagens personalizados que trocam o corpo.
                rootPart = v and cachedPart(v,"HumanoidRootPart")
                    or part(character,"HumanoidRootPart")
                    or smartRootPart(character,humanoid)
            end

            local active = rootPart ~= nil and humanoid ~= nil and humanoid.Health > 0

            local penalty = 0
            if state.smartVis and active and rootPart and camera then
                if espOccluded(player, character, rootPart, camera, now) then
                    penalty = 0.58
                end
            elseif state.smartVis then
                occlusionCache[player] = nil
            end

            if h and h.Parent then
                local enabled = active and state.esp

                if h.Enabled ~= enabled then
                    h.Enabled = enabled
                end

                if enabled and refresh then
                    local highlightColor = state.espRGB and lastRGB or baseColor
                    h.FillColor = highlightColor
                    h.OutlineColor = highlightColor
                end

                if enabled and (highlightPenalty[player] or 0) ~= penalty then
                    highlightPenalty[player] = penalty
                    highlightOpacity(h, penalty)
                end
            elseif h then
                highlights[player] = nil
                highlightPenalty[player] = nil
            end

            if overlay and active and size and nearViewport(camera,rootPart.Position,size,scale) then
                if not v then
                    v = newVisual(player,character)
                end

                setVisualPenalty(v, penalty)
                show(v.root,true)

                if tracerOrigin then
                    drawLine(v.tracer,tracerOrigin,project(camera,rootPart.Position),color)
                else
                    show(v.tracer,false)
                end

                if state.skeleton or v.lineCount > 0 then
                    updateSkeleton(v,camera,humanoid,color)
                end

                if state.box then
                    drawBox(v,camera,rootPart,humanoid,color)
                elseif v.boxLines then
                    for _, line in ipairs(v.boxLines) do
                        if line.Visible then show(line,false) end
                    end
                end

                if labels or v.labels then
                    local head = labels and cachedPart(v,"Head")
                    local point = head and project(
                        camera,
                        head.Position+Vector3.new(0,head.Size.Y*0.5+0.35,0)
                    )

                    if not point then
                        point = project(camera,rootPart.Position+Vector3.new(0,3.2,0))
                    end

                    updateLabels(v,player,point,rootPart,ownRoot,humanoid,color,tag)
                end
            elseif v then
                show(v.root,false)
            end
        end
    end
end

local function notify(message)
    OrionLib:MakeNotification({
        Name = "LKZ " .. LKZ_DEVICE_LABEL,
        Content = message,
        Image = "rbxassetid://4483345998",
        Time = 6
    })
end

-- Ataque TP removido: nenhum ciclo de teleporte/ataque e iniciado pelo painel.

-- Circulo nativo, sem depender de leitura/escrita de propriedades externas.
local circleGui, circleSize, circleStroke
local circleRetry = 0

local function removeCircle()
    if circleGui then
        pcall(function()
            circleGui:Destroy()
        end)
    end

    circleGui, circle, circleSize, circleStroke = nil, nil, nil, nil
end

local function ensureCircle()
    if circle and circle.Parent and circleGui and circleGui.Parent then
        return true
    end

    if os.clock() < circleRetry then return false end

    removeCircle()

    local ok, err=pcall(function()
        circleGui = ui("ScreenGui",{
            Name="LKZ_FOV",
            DisplayOrder=98,
            ResetOnSpawn=false,
            IgnoreGuiInset=true,
            ZIndexBehavior=Enum.ZIndexBehavior.Sibling
        },localGui)

        circle = ui("Frame",{
            Name="FOV",
            Visible=false,
            Active=false,
            BorderSizePixel=0,
            BackgroundTransparency=1,
            AnchorPoint=Vector2.new(0.5,0.5),
            Size=UDim2.fromOffset(state.radius*2,state.radius*2)
        },circleGui)

        ui("UICorner",{
            CornerRadius=UDim.new(0.5,0)
        },circle)

        circleStroke = ui("UIStroke",{
            ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
            Color=Color3.fromRGB(0,255,255),
            Thickness=1.5
        },circle)

        circleSize = state.radius
    end)

    if not ok then
        circleRetry = os.clock() + 5
        removeCircle()
        issue("FOV",err)
    end

    return ok
end

local function renderCircle(camera)
    if not (state.aim and state.showFOV and camera) then
        if circle and circle.Visible then
            circle.Visible = false
        end

        return
    end

    if not ensureCircle() then return end

    local cursor
    if LKZ_IS_MOBILE then
        local cameraRef = camera or Workspace.CurrentCamera
        local viewport = cameraRef and cameraRef.ViewportSize
        if viewport and viewport.X > 0 and viewport.Y > 0 then
            cursor = Vector2.new(viewport.X*0.5, viewport.Y*0.5)
        end
    end
    if not cursor then
        cursor = UIS:GetMouseLocation()
    end
    circle.Position = UDim2.fromOffset(cursor.X, cursor.Y)

    if circleSize ~= state.radius then
        circleSize = state.radius
        circle.Size = UDim2.fromOffset(circleSize*2,circleSize*2)
    end

    if not circle.Visible then
        circle.Visible = true
    end
end

-- AIMBOT CLIENT-SIDE: mouse relativo, alvo persistente e acumulador de sub-pixels.
-- Não escreve em Camera.CFrame; a câmera continua sob controle do jogo.
local aimStepName = "LKZ_PainelPC_Mouse_35"
local aimBound, hasFocus = false, true
local lock = {camera=nil, character=nil}
local LockedTarget, LockedPart = nil, nil
local AlvosCache = {}
local remainderX, remainderY = 0, 0
local smoothedVelocity = Vector3.new(0,0,0)

local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
sight.IgnoreWater = true

local AIM_CIRCLE_IDLE = Color3.fromRGB(0, 255, 255)
local AIM_CIRCLE_SEARCH = Color3.fromRGB(255, 190, 70)
local AIM_CIRCLE_LOCKED = Color3.fromRGB(80, 255, 140)
local AIM_CIRCLE_BLOCKED = Color3.fromRGB(255, 80, 90)

local function setCircleColor(color)
    if not circleStroke or circleStroke.Color == color then return end
    circleStroke.Color = color
end

local function resetAim()
    LockedTarget, LockedPart = nil, nil
    remainderX, remainderY = 0, 0
    smoothedVelocity = Vector3.new(0,0,0)
    lock.lost = 0
end

local function atualizarAlvos()
    table.clear(AlvosCache)
    local seen = {}

    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("Humanoid") and object.Parent and object.Parent:IsA("Model") then
            local model = object.Parent
            if model ~= me.Character and not seen[model] and object.Health > 0 then
                local head = model:FindFirstChild("Head", true)
                local root = model:FindFirstChild("HumanoidRootPart", true)
                local targetPart = (AIM_PART == "Head" and head) or root or head
                if targetPart and targetPart:IsA("BasePart") then
                    seen[model] = true
                    AlvosCache[#AlvosCache+1] = model
                end
            end
        end
    end
end

task.spawn(function()
    while not destroyed do
        local ok, err = pcall(atualizarAlvos)
        if not ok then issue("Aimbot cache", err) end
        task.wait(1.5)
    end
end)

local function resolveTargetPart(model)
    if not model or not model:IsA("Model") then return nil end

    local targetPart
    if state.aimBody then
        targetPart = model:FindFirstChild("UpperTorso", true)
            or model:FindFirstChild("Torso", true)
            or model:FindFirstChild("Chest", true)
            or model:FindFirstChild("LowerTorso", true)
    else
        targetPart = model:FindFirstChild(AIM_PART, true)
    end
    if not targetPart or not targetPart:IsA("BasePart") then
        targetPart = model:FindFirstChild("Head", true)
    end
    if not targetPart or not targetPart:IsA("BasePart") then
        targetPart = model:FindFirstChild("HumanoidRootPart", true)
    end
    if not targetPart or not targetPart:IsA("BasePart") then return nil end
    return targetPart
end

local function targetVisible(targetPart, targetModel)
    if not WALL_CHECK then return true end

    local camera = Workspace.CurrentCamera
    if not camera then return false end
    local origin = camera.CFrame.Position
    local direction = targetPart.Position - origin
    if direction.Magnitude < 0.01 then return false end

    sight.FilterDescendantsInstances = {me.Character, camera}
    local result = Workspace:Raycast(origin, direction, sight)
    return not result or result.Instance:IsDescendantOf(targetModel)
end

local function getTargetInfo(model, camera, cursor, ownRoot, radius)
    if not model or model == me.Character or not model:IsDescendantOf(Workspace) then return nil end

    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local targetPart = resolveTargetPart(model)
    if not humanoid or humanoid.Health <= 0 or not targetPart then return nil end

    local player = Players:GetPlayerFromCharacter(model)
    if player and state.teamCheck and sameTeam(player) then return nil end

    local rootPart = model:FindFirstChild("HumanoidRootPart", true)
    if not rootPart or not rootPart:IsA("BasePart") then
        rootPart = targetPart
    end
    local realDistance = ownRoot and (rootPart.Position-ownRoot.Position).Magnitude or 0
    if state.maxDistance > 0 and realDistance > state.maxDistance then return nil end

    local screenPosition, onScreen = camera:WorldToViewportPoint(targetPart.Position)
    if not onScreen or screenPosition.Z <= 0 then return nil end

    local deltaX, deltaY = screenPosition.X-cursor.X, screenPosition.Y-cursor.Y
    local pixelDistance = math.sqrt(deltaX*deltaX + deltaY*deltaY)
    if pixelDistance > radius or not targetVisible(targetPart, model) then return nil end

    return {
        model=model,
        humanoid=humanoid,
        part=targetPart,
        root=rootPart,
        pixels=pixelDistance,
        distance=realDistance
    }
end

local function isTargetValido(model, camera, cursor, ownRoot)
    return getTargetInfo(model, camera, cursor, ownRoot, FOV_RADIUS + 40)
end

local function GetClosestTarget(camera, cursor, ownRoot)
    local closestInfo, bestScore = nil, math.huge
    for _, model in ipairs(AlvosCache) do
        local info = getTargetInfo(model, camera, cursor, ownRoot, FOV_RADIUS)
        if info then
            local score
            if state.targetMode == "crosshair" then
                score = info.pixels
            elseif state.targetMode == "health" then
                score = info.humanoid.Health + info.pixels*0.01
            else
                score = info.distance
            end
            if score < bestScore then
                bestScore, closestInfo = score, info
            end
        end
    end
    return closestInfo
end

if lkzMobile then
    lkzMobile.onAimRelease = resetAim
end

local function aimFrame(dt, input)
    local camera = Workspace.CurrentCamera
    local held = (input and input:IsDown())
        or (LKZ_IS_MOBILE and lkzMobile and lkzMobile.isAimDown())

    if destroyed or not AimbotEnabled or (not hasFocus and not LKZ_IS_MOBILE)
        or not camera or not held then
        if LockedTarget then resetAim() end
        setCircleColor(AIM_CIRCLE_IDLE)
        return
    end

    local character = me.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local ownRoot = character and (
        character:FindFirstChild("HumanoidRootPart")
        or (humanoid and smartRootPart(character, humanoid))
    )
    if not ownRoot or not humanoid or humanoid.Health <= 0 then
        resetAim()
        return
    end

    if camera ~= lock.camera or character ~= lock.character then
        resetAim()
        lock.camera, lock.character = camera, character
        sight.FilterDescendantsInstances = {character, camera}
    end

    local cursor
    if LKZ_IS_MOBILE then
        local viewport = camera.ViewportSize
        cursor = Vector2.new(viewport.X*0.5, viewport.Y*0.5)
    else
        cursor = UIS:GetMouseLocation()
    end

    local info
    if LockedTarget then
        info = isTargetValido(LockedTarget, camera, cursor, ownRoot)
        if not info then resetAim() end
    end

    if not info then
        info = GetClosestTarget(camera, cursor, ownRoot)
        if info then
            LockedTarget, LockedPart = info.model, info.part
            smoothedVelocity = Vector3.new(0,0,0)
            lock.lost = 0
        end
    end

    if not info then
        setCircleColor(AIM_CIRCLE_SEARCH)
        return
    end

    LockedPart = info.part
    local predictedPosition = info.part.Position
    if state.aimPredict then
        local rawVelocity = info.root.AssemblyLinearVelocity
        smoothedVelocity = smoothedVelocity:Lerp(rawVelocity, 0.25)
        predictedPosition = predictedPosition + smoothedVelocity*PREDICTION
    else
        smoothedVelocity = Vector3.new(0,0,0)
    end

    -- Touch não tem ponteiro físico para mousemoverel; movimento relativo fica no PC.
    if not LKZ_IS_MOBILE and type(mousemoverel) == "function" then
        local screenPosition, onScreen = camera:WorldToViewportPoint(predictedPosition)
        if onScreen and screenPosition.Z > 0 then
            local diffX = screenPosition.X - cursor.X
            local diffY = screenPosition.Y - cursor.Y
            local distanceToCenter = math.sqrt(diffX*diffX + diffY*diffY)

            if distanceToCenter <= DEADZONE then
                remainderX, remainderY = 0, 0
            else
                local moveX = (diffX / SMOOTHNESS) + remainderX
                local moveY = (diffY / SMOOTHNESS) + remainderY
                local intX, fracX = math.modf(moveX)
                local intY, fracY = math.modf(moveY)
                remainderX, remainderY = fracX, fracY

                if intX ~= 0 or intY ~= 0 then
                    pcall(mousemoverel, intX, intY)
                end
            end
        end
    end

    setCircleColor(AIM_CIRCLE_LOCKED)
end

-- Iluminacao local. Apenas os valores alterados por este painel sao restaurados.
local lightControl = {
    extra=false,
    day=false,
    amount=40
}

do
    local lighting, effect, connection
    local original, written, goals = {}, {}, {}
    local amountApplied

    local function release(prop)
        local last = written[prop]
        if last == nil then return end

        if lighting[prop] == last then
            lighting[prop] = original[prop]
        end

        original[prop], written[prop], goals[prop] = nil, nil, nil
    end

    local function update(prop, mode, amount)
        local current = lighting[prop]
        local previous = written[prop]

        -- Se o jogo mudou a luz desde o ultimo quadro, use o valor novo como base.
        if previous == nil or current ~= previous then
            original[prop] = current
        end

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
        if connection then
            connection:Disconnect()
            connection = nil
        end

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
        if destroyed or closed then
            lightControl.stop()
            return
        end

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

        local extra = tab:AddToggle({
            Name="Brilho extra",
            Default=false,
            Callback=function(on)
                lightControl.extra = on
                lightControl.refresh()
            end
        })

        tab:AddSlider({
            Name="Intensidade do brilho",
            Min=0,
            Max=100,
            Default=40,
            Increment=1,
            ValueName="%",
            Callback=function(amount)
                lightControl.amount = amount
                lightControl.refresh()
            end
        })

        local day = tab:AddToggle({
            Name="Sempre de dia",
            Default=false,
            Callback=function(on)
                lightControl.day = on
                lightControl.refresh()
            end
        })

        tab:AddButton({
            Name="Restaurar luz do jogo",
            Callback=function()
                extra:Set(false)
                day:Set(false)
            end
        })

        tab:AddParagraph(
            "Como usar",
            "Brilho extra clareia a cena sem mudar a hora. Sempre de dia fixa o meio-dia na sua tela. Combine os dois ou use os atalhos de cada opção."
        )
    end
end

function controller.Destroy()
    if destroyed then return end

    destroyed = true

    if controller.CancelTeleportBurst then
        pcall(controller.CancelTeleportBurst)
    end

    if controller.StopGhost then
        pcall(controller.StopGhost, "destroy")
    end

    if controller.StopFly then
        pcall(controller.StopFly, "destroy")
    end

    if controller.StopAmmo then
        pcall(controller.StopAmmo)
    end

    if controller.StopTpAll then
        pcall(controller.StopTpAll)
    end

    if controller.StopMobile then
        pcall(controller.StopMobile)
    end

    -- Depois de encerrar o painel, garante que o ponteiro continue visivel.
    task.spawn(function()
        for _ = 1, 15 do
            pcall(function()
                if UIS.MouseBehavior ~= Enum.MouseBehavior.Default then
                    UIS.MouseBehavior = Enum.MouseBehavior.Default
                end
                if not UIS.MouseIconEnabled then
                    UIS.MouseIconEnabled = true
                end
            end)
            task.wait(0.1)
        end
    end)

    lightControl.stop()

    if aimBound then
        pcall(function()
            RunService:UnbindFromRenderStep(aimStepName)
        end)

        aimBound = false
    end

    resetAim()
    pcall(finishConfig)

    closed = true

    -- Invalida a sessao de atualizacao ao encerrar o painel de verdade.
    -- O X apenas oculta a janela; Configuracoes > Encerrar painel chama esta funcao.
    if env.LKZ_AutoUpdaterSession==LKZ_UPDATE_SESSION then
        env.LKZ_AutoUpdaterSession=nil
    end

    state.aim = false

    pcall(refreshESP)

    for _, c in ipairs(connections) do
        c:Disconnect()
    end

    table.clear(connections)
    removeCircle()
    pcall(function()
        OrionLib:Destroy()
    end)

    if env.OrionPCController == controller then
        writeShared("OrionPCController", nil)
    end
end

local aimInput
local lkzManualUpdate = function() end

local function startPanel()
    local Window = OrionLib:MakeWindow({
        Name = "LKZ PAINEL | " .. LKZ_DEVICE_LABEL,
        HidePremium = true,
        SaveConfig = false,
        IntroEnabled = true,
        -- O X apenas oculta o painel: tudo continua ativo (ESP, Aimbot, Fly, Ghost).
        -- Use o orbe LKZ / Insert para reabrir e Configuracoes > Encerrar painel para sair.
        CloseCallback = function()
            if OrionLib._setPanelVisible then
                OrionLib._setPanelVisible(false)
            else
                controller.Destroy()
            end
        end
    })

    refreshLayoutPreview = OrionLib:CreateR6LayoutPreview(state,espLayout,setESPLayoutPosition,espLayoutCustom,setESPCustomLayoutPosition)

    local Home = Window:MakeTab({Name = "Inicio"})

    Home:AddPlayerProfile()
    Home:AddGameInfo()

    Home:AddParagraph(
        "Identificação",
        "O Roblox fornece o nome e o ícone pelo ID da experiência. O painel não analisa as regras da partida."
    )

    Home:AddParagraph(
        "Compatibilidade",
        "Funções universais usam a câmera e os personagens padrão do Roblox. Outras exigem integração com o jogo."
    )

    Home:AddParagraph(
        "Pacote V5.1 BRUTO",
        "Atualização inteligente: ESP Caixa, visibilidade que esmaece alvos atrás de parede, aliados por Team/TeamColor/atributos, Aimbot com prioridade (centro, distância ou vida), mira no corpo, compensação de movimento e FOV que muda de cor. TP com presets de rajada e TP All que pode ignorar aliados. Fly e Ghost com Turbo ajustável. Munição com preenchimento imediato. No MOBILE: Aimbot automático ao atirar, orbe flutuante animado no tema do painel e X que apenas oculta o painel."
    )

    Home:AddParagraph(
        "Dispositivo " .. LKZ_DEVICE_LABEL,
        LKZ_IS_MOBILE
            and "Toque detectado: use o orbe LKZ animado para abrir ou ocultar o painel; o X apenas fecha a janela e mantem tudo ativo. Aimbot: sem botao MIRA, atire normalmente e a mira gruda no alvo sozinha (Tool, toque ou remoto de tiro). Fly e Ghost: joystick virtual, SUBIR/DESCER, TURBO e arraste a tela para olhar. Para encerrar tudo use Configuracoes > Encerrar painel."
            or "Mouse e teclado detectados: o painel usa o perfil PC. Arraste o cabecalho com o mouse, use o botao direito configurado para a mira e W/A/S/D + Espaco/Ctrl no Fly e no Ghost. O X apenas oculta a janela; use Insert para reabrir ou Configuracoes > Encerrar painel para encerrar."
    )

    local ESP = Window:MakeTab({
        Name = "ESP",
        Icon = "rbxassetid://4483345998",
        PremiumOnly = false
    })

    ESP:AddSection({Name = "ESP | VISUAIS INDEPENDENTES"})

    ESP:AddParagraph(
        "Editor visual R6",
        LKZ_IS_MOBILE
            and "Use a janela LKZ R6 ao lado do painel. Toque e arraste a barra, o nome, a identificação, a distância ou a alça vermelha do tracer para qualquer ponto da prévia. Solte para aplicar a posição ao ESP; o perfil salva os ajustes. Arraste o cabeçalho da prévia para move-la."
            or "Use a janela LKZ R6 ao lado do painel. Clique diretamente na barra, no nome, na identificação ou na distância e arraste para qualquer ponto da prévia. Solte para aplicar a posição ao ESP; o perfil salva os ajustes. O tracer também pode ser movido pela alça vermelha."
    )

    ESP:AddParagraph(
        "Alcance",
        "Sem limite de studs imposto pelo painel. Depende dos personagens replicados pelo Roblox. Linhas e textos aparecem dentro da tela."
    )

    ESP:AddToggle({
        Name = "Ativar ESP RGB",
        Default = false,
        Callback = setESP
    })

    ESP:AddSlider({
        Name = "Opacidade geral do ESP",
        Min = 0,
        Max = 100,
        Default = 100,
        Increment = 1,
        ValueName = "%",
        Callback = setOpacity
    })

    ESP:AddToggle({
        Name = "Identificar aliado e inimigo",
        Default = true,
        Callback = function(v)
            setESPOption("identify",v)
        end
    })

    ESP:AddSlider({
        Name = "Velocidade RGB",
        Min = 1,
        Max = 100,
        Default = 20,
        Increment = 1,
        ValueName = "%",
        Callback = function(v)
            state.speed = v / 100
            pcall(refreshLayoutPreview)
        end
    })

    ESP:AddSlider({
        Name = "Transparencia do preenchimento",
        Min = 0,
        Max = 100,
        Default = 45,
        Increment = 1,
        ValueName = "%",
        Callback = function(v)
            state.transparency = v / 100

            for _, h in pairs(highlights) do
                highlightOpacity(h)
            end
        end
    })

    ESP:AddToggle({
        Name = "ESP Skeleton",
        Default = false,
        Callback = function(v)
            setESPOption("skeleton",v)
        end
    })

    ESP:AddToggle({
        Name = "ESP Caixa",
        Default = false,
        Callback = function(v)
            setESPOption("box",v)
        end
    })

    ESP:AddToggle({
        Name = "ESP Line",
        Default = false,
        Callback = function(v)
            setESPOption("tracer",v)
        end
    })

    ESP:AddToggle({
        Name = "ESP Name",
        Default = false,
        Callback = function(v)
            setESPOption("names",v)
        end
    })

    ESP:AddToggle({
        Name = "ESP Vida",
        Default = false,
        Callback = function(v)
            setESPOption("health",v)
        end
    })

    ESP:AddToggle({
        Name = "ESP Distancia",
        Default = false,
        Callback = function(v)
            setESPOption("distance",v)
        end
    })

    ESP:AddSection({Name = "ESP INTELIGENTE | PREMIUM"})

    ESP:AddParagraph(
        "Leitura inteligente",
        "A caixa acompanha a altura real do personagem. O esqueleto reconhece articulacoes e nomes alternativos. A visibilidade verifica varios pontos do corpo e suaviza o ESP quando todos estao atras de obstaculos."
    )

    ESP:AddToggle({
        Name = "Ignorar aliados no ESP",
        Default = false,
        Callback = function(v)
            state.espTeam = v
        end
    })

    ESP:AddToggle({
        Name = "RGB nos elementos ESP",
        Default = true,
        Callback = function(v)
            state.espRGB = v
            pcall(refreshLayoutPreview)
        end
    })

    ESP:AddSlider({
        Name = "Espessura das linhas ESP",
        Min = 1,
        Max = 5,
        Default = 2,
        Increment = 1,
        ValueName = "px",
        Callback = function(v)
            state.lineThickness = v
            pcall(refreshLayoutPreview)
        end
    })

    ESP:AddToggle({
        Name = "ESP Visibilidade inteligente",
        Default = false,
        Callback = function(v)
            state.smartVis = v == true

            if not state.smartVis then
                for player, h in pairs(highlights) do
                    if (highlightPenalty[player] or 0) ~= 0 then
                        highlightPenalty[player] = 0
                        highlightOpacity(h, 0)
                    end
                end

                for _, vis in pairs(visuals) do
                    if (vis.penalty or 0) ~= 0 then
                        vis.penalty = 0
                        visualOpacity(vis)
                    end
                end
            end
        end
    })

    local Aim = Window:MakeTab({
        Name = "Aimbot",
        Icon = "rbxassetid://4483345998",
        PremiumOnly = false
    })

    Aim:AddParagraph(
        "Como usar",
        LKZ_IS_MOBILE
            and "Ative o Aimbot e oculte o painel pelo orbe LKZ. Nao existe botao de mira: atire normalmente (toque na tela, botao de tiro, Tool ou remoto de disparo) e a mira gruda sozinha no alvo visivel mais perto do centro do FOV por cerca de 1 segundo, renovando a cada tiro. Pare de atirar e o travamento solta para trocar de alvo. Comece com forca de 35%."
            or "Segure a tecla configurada (padrao: botao direito). Solte e segure de novo para trocar de alvo. Comece com forca de 35%."
    )

    Aim:AddToggle({
        Name = "Ativar Aimbot",
        Default = false,
        Callback = function(v)
            state.aim = v and not destroyed
            AimbotEnabled = state.aim

            if lkzMobile then
                lkzMobile.setAim(state.aim)
            end

            if not state.aim then
                resetAim()
            end

            if state.aim and state.showFOV and not ensureCircle() then
                notify("Nao foi possivel criar o circulo FOV. Consulte o console.")
            end

            if circle then
                circle.Visible = state.aim and state.showFOV
            end
        end
    })

    aimInput = Aim:AddBind({
        Name = "Segurar para mirar",
        Default = "MouseButton2"
    })

    Aim:AddToggle({
        Name = "Team check",
        Default = true,
        Callback = function(v)
            state.teamCheck = v
        end
    })

    Aim:AddSlider({
        Name = "Distancia maxima",
        Min = 0,
        Max = 5000,
        Default = 0,
        Increment = 50,
        ValueName = "studs (0 = sem limite)",
        Callback = function(v)
            state.maxDistance = v
        end
    })

    Aim:AddToggle({
        Name = "Mostrar circulo FOV",
        Default = true,
        Callback = function(v)
            state.showFOV = v

            if v and state.aim and not ensureCircle() then
                notify("Nao foi possivel criar o circulo FOV. Consulte o console.")
            end

            if circle then
                circle.Visible = v and state.aim
            end
        end
    })

    Aim:AddSlider({
        Name = "Raio do FOV",
        Min = 25,
        Max = 600,
        Default = 150,
        Increment = 1,
        ValueName = "px",
        Callback = function(v)
            state.radius = v
            FOV_RADIUS = v
        end
    })

    Aim:AddSlider({
        Name = "Forca da mira",
        Min = 1,
        Max = 100,
        Default = 35,
        Increment = 1,
        ValueName = "%",
        Callback = function(v)
            state.smooth = v / 100
            SMOOTHNESS = math.clamp(12 - state.smooth*10, 2, 12)
        end
    })

    Aim:AddSection({Name = "AIMBOT INTELIGENTE | PREMIUM"})

    Aim:AddParagraph(
        "Rastreio adaptativo",
        "Priorize centro do FOV, menor distancia ou menor vida. O alvo permanece travado dentro de uma margem inteligente, o teste de visibilidade aceita pecas do mesmo personagem e a previsao pode ser ajustada em milissegundos. O circulo muda de cor conforme procura, bloqueio e travamento."
    )

    Aim:AddButton({
        Name = "Alvo: Centro do FOV",
        Callback = function()
            state.targetMode = "crosshair"
            resetAim()
            notify("Prioridade de alvo: mais perto do centro do FOV.")
        end
    })

    Aim:AddButton({
        Name = "Alvo: Mais proximo",
        Callback = function()
            state.targetMode = "distance"
            resetAim()
            notify("Prioridade de alvo: mais proximo de voce.")
        end
    })

    Aim:AddButton({
        Name = "Alvo: Menor vida",
        Callback = function()
            state.targetMode = "health"
            resetAim()
            notify("Prioridade de alvo: menor vida (desempate pelo centro do FOV).")
        end
    })

    Aim:AddToggle({
        Name = "Mira no corpo (peito)",
        Default = false,
        Callback = function(v)
            state.aimBody = v == true
            AIM_PART = state.aimBody and "UpperTorso" or "Head"
            resetAim()
        end
    })

    Aim:AddToggle({
        Name = "Compensar movimento do alvo",
        Default = false,
        Callback = function(v)
            state.aimPredict = v == true
        end
    })

    Aim:AddSlider({
        Name = "Antecipacao do movimento",
        Min = 0,
        Max = 200,
        Default = 80,
        Increment = 5,
        ValueName = "ms",
        Callback = function(v)
            state.aimLead = math.clamp((tonumber(v) or 80)/1000,0,0.20)
            PREDICTION = state.aimLead
        end
    })

    lightControl.install(Window)

    local ManualTP = Window:MakeTab({Name = "TP Jogadores"})
    local manualOffset = 5

    ManualTP:AddSection({Name = "TELEPORTE MANUAL"})

    ManualTP:AddParagraph(
        "Selecao inteligente",
        "Lista por distancia atual, do mais proximo ao mais distante. Selecione pelo nome e confirme. Nao segue jogadores nem executa ataques."
    )

    ManualTP:AddSlider({
        Name = "Distancia atras do jogador",
        Min = 3,
        Max = 15,
        Default = 5,
        Increment = 1,
        ValueName = "studs",
        Callback = function(v)
            manualOffset = v
        end
    })

    -- TELEPORTE MULTIPLO: dispara varios metodos em sequencia rapida, com intervalo
    -- em milissegundos, repetindo durante a duracao escolhida. Varios metodos podem
    -- agir ao mesmo tempo para ajudar em jogos que bloqueiam o teleporte comum.
    local tpTweenService = game:GetService("TweenService")
    local tpBurst = {
        enabled = true,
        follow = true,
        interval = 5,
        duration = 600,
        cframe = true,
        pivot = true,
        position = true,
        primary = true,
        tween = true,
        velocity = true,
        body = true,
        walk = true,
        anchored = true
    }
    local tpSerial, tpActive = 0, nil

    local function tpOwnParts()
        local character = me.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        return character, root, humanoid
    end

    local function tpRestore(run)
        if not run or run.cleaned then return end
        run.cleaned = true
        run.stopped = true

        if run.tween then
            pcall(function() run.tween:Cancel() end)
            run.tween = nil
        end

        if run.bodyPosition then
            pcall(function() run.bodyPosition:Destroy() end)
            run.bodyPosition = nil
        end

        if run.bodyGyro then
            pcall(function() run.bodyGyro:Destroy() end)
            run.bodyGyro = nil
        end

        if run.anchoredRoot then
            pcall(function() run.anchoredRoot.Anchored = false end)
            run.anchoredRoot = nil
        end

        if run.walkBoosted and run.humanoid and run.originalWalkSpeed ~= nil then
            pcall(function()
                if run.humanoid.WalkSpeed >= run.boostedSpeed then
                    run.humanoid.WalkSpeed = run.originalWalkSpeed
                end
            end)
            run.walkBoosted = false
        end

        if run.token == tpSerial and run.root and run.root.Parent then
            pcall(function()
                run.root.AssemblyLinearVelocity = Vector3.zero
                run.root.AssemblyAngularVelocity = Vector3.zero
            end)
        end
    end

    local function tpDestinationFor(target)
        local character, root, humanoid = tpOwnParts()

        if not root or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then
            return nil, "Seu personagem precisa estar disponivel e fora de um assento."
        end

        local targetCharacter = target.Character
        local targetRoot = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
        local targetHumanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")

        if not targetRoot or not targetHumanoid or targetHumanoid.Health <= 0 then
            return nil, "O personagem selecionado ainda nao esta carregado ou esta renascendo."
        end

        -- A posicao e calculada usando a orientacao atual do alvo.
        local forward = targetRoot.CFrame.LookVector
        forward = Vector3.new(forward.X,0,forward.Z)

        if forward.Magnitude < 0.001 then
            return nil, "Orientacao do personagem indisponivel."
        end

        forward = forward.Unit

        local destination = targetRoot.Position - forward * manualOffset

        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {character,targetCharacter}
        params.RespectCanCollide = true

        if Workspace:Raycast(targetRoot.Position, destination-targetRoot.Position,params) then
            -- Se o ponto atras estiver bloqueado, testa outras posicoes ao redor do alvo.
            local right = targetRoot.CFrame.RightVector
            local alternatives = {
                targetRoot.Position + forward * manualOffset,
                targetRoot.Position + right * manualOffset,
                targetRoot.Position - right * manualOffset,
                targetRoot.Position + Vector3.new(0,manualOffset,0)
            }
            local free = false

            for _, candidate in ipairs(alternatives) do
                if not Workspace:Raycast(targetRoot.Position, candidate-targetRoot.Position,params) then
                    destination = candidate
                    free = true
                    break
                end
            end

            if not free then
                return nil, "Posicao atras do jogador bloqueada. Teleporte cancelado."
            end
        end

        return CFrame.lookAt(destination,destination+forward), character, root, humanoid, targetCharacter
    end

    local tpMethods = {
        {
            id = "cframe",
            apply = function(run, dest)
                run.root.CFrame = dest
                run.root.AssemblyLinearVelocity = Vector3.zero
                run.root.AssemblyAngularVelocity = Vector3.zero
            end
        },
        {
            id = "pivot",
            apply = function(run, dest)
                run.char:PivotTo(dest)
            end
        },
        {
            id = "position",
            apply = function(run, dest)
                run.root.Position = dest.Position
                pcall(function() run.char:MoveTo(dest.Position) end)
            end
        },
        {
            id = "primary",
            apply = function(run, dest)
                run.char:SetPrimaryPartCFrame(dest)
            end
        },
        {
            id = "tween",
            apply = function(run, dest)
                if run.tween then
                    pcall(function() run.tween:Cancel() end)
                end

                local seconds = math.clamp(tpBurst.interval / 1000 * 2, 0.02, 0.12)
                local tween = tpTweenService:Create(
                    run.root,
                    TweenInfo.new(seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
                    {CFrame = dest}
                )
                run.tween = tween
                tween:Play()
            end
        },
        {
            id = "velocity",
            apply = function(run, dest)
                local delta = dest.Position - run.root.Position

                if delta.Magnitude > 1.5 then
                    local speed = math.min(delta.Magnitude * 60, 20000)
                    run.root.AssemblyLinearVelocity = delta.Unit * speed
                    run.root.AssemblyAngularVelocity = Vector3.zero
                else
                    run.root.AssemblyLinearVelocity = Vector3.zero
                end
            end
        },
        {
            id = "body",
            apply = function(run, dest)
                if run.bodyPosition and run.bodyPosition.Parent == run.root
                    and run.bodyGyro and run.bodyGyro.Parent == run.root then
                    run.bodyPosition.Position = dest.Position
                    run.bodyGyro.CFrame = dest
                    return
                end

                if run.bodyPosition then pcall(function() run.bodyPosition:Destroy() end) end
                if run.bodyGyro then pcall(function() run.bodyGyro:Destroy() end) end

                local bodyPosition = Instance.new("BodyPosition")
                bodyPosition.Name = "LKZ_TP_BodyPosition"
                bodyPosition.MaxForce = Vector3.new(1e6,1e6,1e6)
                bodyPosition.P = 12500
                bodyPosition.D = 500
                bodyPosition.Position = dest.Position
                bodyPosition.Parent = run.root

                local bodyGyro = Instance.new("BodyGyro")
                bodyGyro.Name = "LKZ_TP_BodyGyro"
                bodyGyro.MaxTorque = Vector3.new(1e6,1e6,1e6)
                bodyGyro.P = 12500
                bodyGyro.D = 500
                bodyGyro.CFrame = dest
                bodyGyro.Parent = run.root

                run.bodyPosition, run.bodyGyro = bodyPosition, bodyGyro
            end
        },
        {
            id = "walk",
            apply = function(run, dest)
                if not run.walkBoosted then
                    run.originalWalkSpeed = run.humanoid.WalkSpeed
                    run.boostedSpeed = math.max(run.originalWalkSpeed or 16, 1000)
                    run.humanoid.WalkSpeed = run.boostedSpeed
                    run.walkBoosted = true
                end

                run.humanoid:MoveTo(dest.Position)
            end
        },
        {
            id = "anchored",
            apply = function(run, dest)
                local root = run.root
                local serial = (run.anchorSerial or 0) + 1
                run.anchorSerial = serial
                run.anchoredRoot = root
                root.Anchored = true

                task.delay(math.clamp(tpBurst.interval / 1000 * 2, 0.008, 0.03), function()
                    if run.anchorSerial == serial and run.anchoredRoot == root then
                        if root.Parent then
                            pcall(function() root.Anchored = false end)
                        end

                        run.anchoredRoot = nil
                    end
                end)

                root.CFrame = dest
            end
        }
    }

    local function tpRunBurst(run, methods)
        local interval = math.clamp(tonumber(tpBurst.interval) or 5, 1, 500) / 1000
        local duration = math.clamp(tonumber(tpBurst.duration) or 600, 50, 10000) / 1000
        local started = os.clock()
        local failReason = nil

        while not run.stopped and not destroyed and tpSerial == run.token do
            if run.cycles > 0 and os.clock() - started >= duration then break end

            local dest = run.dest

            if tpBurst.follow then
                local fresh, info, root, humanoid = tpDestinationFor(run.target)

                if not fresh then
                    failReason = info
                    break
                end

                if root ~= run.root then
                    failReason = "O seu personagem foi alterado durante a rajada."
                    break
                end

                run.char, run.root, run.humanoid = info, root, humanoid
                run.dest, dest = fresh, fresh
            else
                local character, root, humanoid = tpOwnParts()

                if not root or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart or character ~= run.char then
                    failReason = "Seu personagem precisa estar disponivel e fora de um assento."
                    break
                end
            end

            for index, method in ipairs(methods) do
                local delay = (index - 1) * interval

                local function fire()
                    if run.stopped or destroyed or tpSerial ~= run.token then return end
                    pcall(method.apply, run, dest)
                end

                if delay <= 0 then
                    fire()
                else
                    task.delay(delay, fire)
                end
            end

            run.cycles = run.cycles + 1
            task.wait(math.max(1/30, (#methods - 1) * interval + 0.02))
        end

        run.stopped = true

        if tpActive == run then
            tpActive = nil
        end

        tpRestore(run)

        if not destroyed and tpSerial == run.token then
            if failReason then
                notify(failReason)
            else
                notify("Teleporte multiplo concluido para @"..run.target.Name.." ("..run.cycles.." ciclo(s)).")
            end
        end
    end

    local function tpTeleport(target)
        if controller.StopTpAll then
            pcall(controller.StopTpAll)
        end

        local destination, info, root, humanoid = tpDestinationFor(target)

        if not destination then
            notify(type(info) == "string" and info or "Nao foi possivel calcular o destino do teleporte.")
            return
        end

        if not tpBurst.enabled then
            -- Caminho original: um unico teleporte direto por CFrame.
            local ok, err = pcall(function()
                root.CFrame = destination
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end)

            if not ok then
                notify("Falha no teleporte: "..tostring(err))
            else
                notify("Teleporte solicitado para @"..target.Name..".")
            end

            return
        end

        local methods = {}

        for _, method in ipairs(tpMethods) do
            if tpBurst[method.id] then
                methods[#methods + 1] = method
            end
        end

        if #methods == 0 then
            methods[1] = tpMethods[1]
        end

        tpSerial = tpSerial + 1
        local token = tpSerial

        if tpActive then
            tpRestore(tpActive)
            tpActive = nil
        end

        local run = {
            token = token,
            target = target,
            dest = destination,
            char = info,
            root = root,
            humanoid = humanoid,
            stopped = false,
            cycles = 0
        }
        tpActive = run

        notify("Rajada de teleporte iniciada para @"..target.Name.." ("..#methods.." metodos).")

        task.spawn(function()
            local ok, err = pcall(tpRunBurst, run, methods)
            if not ok then
                tpRestore(run)
                if tpActive == run then tpActive = nil end
                issue("teleporte", err)
            end
        end)
    end

    local function tpCancelBurst()
        tpSerial = tpSerial + 1

        if tpActive then
            tpRestore(tpActive)
            tpActive = nil
        end
    end

    controller.CancelTeleportBurst = tpCancelBurst

    local tpPicker = ManualTP:AddPlayerPicker({
        Callback = function(target)
            if destroyed or not target or target == me or target.Parent ~= Players then return end
            tpTeleport(target)
        end
    })

    ManualTP:AddBind({
        Name = "Atalho: Teleportar para selecionado",
        Default = "None",
        Callback = function()
            if destroyed then return end

            local target = tpPicker and tpPicker.GetSelected and tpPicker.GetSelected()

            if not target or target == me or target.Parent ~= Players then
                notify("Selecione um jogador na lista para usar o atalho de teleporte.")
                return
            end

            tpTeleport(target)
        end
    })

    ManualTP:AddSection({Name = "TELEPORTE MULTIPLO (RAJADA)"})

    ManualTP:AddParagraph(
        "Rajada em milissegundos",
        "Dispara varios metodos de teleporte em sequencia, com intervalo em milissegundos, repetindo durante a duracao escolhida. Todos os metodos ativos podem agir ao mesmo tempo. Desligue a rajada para usar o teleporte direto original."
    )

    local tpMethodToggles = {}

    tpMethodToggles.enabled = ManualTP:AddToggle({
        Name = "Rajada de metodos",
        Default = true,
        Callback = function(v)
            tpBurst.enabled = v
        end
    })

    ManualTP:AddToggle({
        Name = "Seguir alvo na rajada",
        Default = true,
        Callback = function(v)
            tpBurst.follow = v
        end
    })

    ManualTP:AddSlider({
        Name = "Intervalo entre metodos",
        Min = 1,
        Max = 200,
        Default = 5,
        Increment = 1,
        ValueName = "ms",
        Callback = function(v)
            tpBurst.interval = v
        end
    })

    ManualTP:AddSlider({
        Name = "Duracao da rajada",
        Min = 50,
        Max = 5000,
        Default = 600,
        Increment = 50,
        ValueName = "ms",
        Callback = function(v)
            tpBurst.duration = v
        end
    })

    tpMethodToggles.cframe = ManualTP:AddToggle({
        Name = "Metodo CFrame direto",
        Default = true,
        Callback = function(v)
            tpBurst.cframe = v
        end
    })

    tpMethodToggles.pivot = ManualTP:AddToggle({
        Name = "Metodo PivotTo",
        Default = true,
        Callback = function(v)
            tpBurst.pivot = v
        end
    })

    tpMethodToggles.position = ManualTP:AddToggle({
        Name = "Metodo Posicao direta",
        Default = true,
        Callback = function(v)
            tpBurst.position = v
        end
    })

    tpMethodToggles.primary = ManualTP:AddToggle({
        Name = "Metodo PrimaryPartCFrame",
        Default = true,
        Callback = function(v)
            tpBurst.primary = v
        end
    })

    tpMethodToggles.tween = ManualTP:AddToggle({
        Name = "Metodo Tween",
        Default = true,
        Callback = function(v)
            tpBurst.tween = v
        end
    })

    tpMethodToggles.velocity = ManualTP:AddToggle({
        Name = "Metodo Velocidade",
        Default = true,
        Callback = function(v)
            tpBurst.velocity = v
        end
    })

    tpMethodToggles.body = ManualTP:AddToggle({
        Name = "Metodo BodyPosition",
        Default = true,
        Callback = function(v)
            tpBurst.body = v
        end
    })

    tpMethodToggles.walk = ManualTP:AddToggle({
        Name = "Metodo MoveTo",
        Default = true,
        Callback = function(v)
            tpBurst.walk = v
        end
    })

    tpMethodToggles.anchored = ManualTP:AddToggle({
        Name = "Metodo CFrame ancorado",
        Default = true,
        Callback = function(v)
            tpBurst.anchored = v
        end
    })

    local tpMethodIds = {"cframe","pivot","position","primary","tween","velocity","body","walk","anchored"}

    local function tpApplyPreset(label, activeMethods)
        suppressToggleNotify = true
        local ok, err = pcall(function()
            if tpMethodToggles.enabled then
                tpMethodToggles.enabled:Set(true)
            end

            for _, id in ipairs(tpMethodIds) do
                local handle = tpMethodToggles[id]
                if handle then
                    handle:Set(activeMethods[id] == true)
                end
            end
        end)
        suppressToggleNotify = false

        if not ok then
            issue("preset TP", err)
        end

        notify("Preset de rajada aplicado: " .. label .. ".")
    end

    ManualTP:AddParagraph(
        "Presets rapidos",
        "Atalhos que ligam ou desligam os metodos de rajada de uma vez, mantendo o intervalo e a duracao escolhidos. Rajada total usa todos; rapida foca em CFrame/Pivot/Posicao/Ancorado; suave usa Tween/Velocidade/BodyPosition/MoveTo."
    )

    ManualTP:AddButton({
        Name = "Preset: rajada total",
        Callback = function()
            tpApplyPreset("rajada total", {
                cframe = true, pivot = true, position = true, primary = true,
                tween = true, velocity = true, body = true, walk = true, anchored = true
            })
        end
    })

    ManualTP:AddButton({
        Name = "Preset: rajada rapida",
        Callback = function()
            tpApplyPreset("rajada rapida", {
                cframe = true, pivot = true, position = true, anchored = true
            })
        end
    })

    ManualTP:AddButton({
        Name = "Preset: rajada suave",
        Callback = function()
            tpApplyPreset("rajada suave", {
                tween = true, velocity = true, body = true, walk = true
            })
        end
    })

    -- ============================================================
    -- TP ALL: teleporta para jogadores e NPCs, um por vez.
    -- Fica colado no alvo atual ate ele morrer, sumir ou ser pulado;
    -- depois passa automaticamente para o proximo e recomeca o ciclo.
    -- ============================================================
    local tpAllState = {
        enabled = false,
        players = true,
        npcs = true,
        ignoreTeam = false,
        offset = 4,
        interval = 120,
        switchDelay = 300
    }
    local tpAllToken = 0
    local tpAllSkipSerial = 0
    local tpAllVisited = {}
    local tpAllCycle = 0
    local _tpAllCurrent = nil
    local tpAllToggle = nil

    local function tpAllResolve(entry)
        if not entry then return nil end

        if entry.kind == "player" then
            local player = entry.player
            if not player or player == me or player.Parent ~= Players then return nil end
            if tpAllState.ignoreTeam and sameTeam(player) then return nil end

            local character = player.Character
            local root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChildWhichIsA("BasePart"))
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")

            if not root or not root:IsA("BasePart") or not root.Parent then return nil end
            if humanoid and humanoid.Health <= 0 then return nil end
            if root.Position.Y < -600 then return nil end

            return root, character, humanoid
        end

        local model = entry.model
        if not model or not model.Parent or not model:IsDescendantOf(Workspace) then return nil end

        local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
        local humanoid = model:FindFirstChildOfClass("Humanoid")

        if not root or not root:IsA("BasePart") then return nil end
        if humanoid and humanoid.Health <= 0 then return nil end
        if root.Position.Y < -600 then return nil end

        return root, model, humanoid
    end

    local function tpAllDestination(targetRoot, ownCharacter, targetBody)
        local offset = math.clamp(tonumber(tpAllState.offset) or 4, 2, 20)
        local base = targetRoot.Position
        local look = targetRoot.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)

        if flat.Magnitude < 0.001 then flat = Vector3.new(0, 0, -1) end
        flat = flat.Unit

        local right = targetRoot.CFrame.RightVector
        local flatRight = Vector3.new(right.X, 0, right.Z)

        if flatRight.Magnitude < 0.001 then flatRight = Vector3.new(1, 0, 0) end
        flatRight = flatRight.Unit

        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.RespectCanCollide = true

        local ignore = {}
        if ownCharacter then ignore[#ignore + 1] = ownCharacter end
        if targetBody then ignore[#ignore + 1] = targetBody end
        params.FilterDescendantsInstances = ignore

        local candidates = {
            base - flat * offset,
            base + flat * offset,
            base + flatRight * offset,
            base - flatRight * offset,
            base + Vector3.new(0, offset + 3, 0),
            base + Vector3.new(0, 3, 0)
        }
        local fallback = base - flat * offset

        for _, position in ipairs(candidates) do
            local delta = position - base

            if delta.Magnitude < 0.1 then
                return CFrame.lookAt(fallback, base)
            end

            if not Workspace:Raycast(base, delta, params) then
                return CFrame.lookAt(position, Vector3.new(base.X, position.Y, base.Z) + flat * 0.01)
            end
        end

        return CFrame.lookAt(fallback, base)
    end

    local function tpAllBuildTargets()
        local list, seen = {}, {}

        if tpAllState.players then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= me then
                    local key = "p:" .. tostring(player.UserId)
                    if not seen[key] then
                        seen[key] = true
                        list[#list + 1] = {
                            kind = "player",
                            player = player,
                            key = key,
                            label = player.Name
                        }
                    end
                end
            end
        end

        if tpAllState.npcs then
            local scanned = 0

            local function addModel(model)
                if not model or seen[model] then return end
                if model == me.Character or Players:GetPlayerFromCharacter(model) then return end

                local name = tostring(model.Name or "")
                if name == "LKZ_GhostAvatar" or name:find("LKZ_", 1, true) then return end
                if not model:IsDescendantOf(Workspace) then return end

                local humanoid = model:FindFirstChildOfClass("Humanoid")
                if not humanoid then return end

                local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
                if not root or not root:IsA("BasePart") then return end

                seen[model] = true
                list[#list + 1] = {
                    kind = "npc",
                    model = model,
                    key = model,
                    label = name ~= "" and name or "NPC"
                }
            end

            local ok, top = pcall(function() return Workspace:GetChildren() end)

            if ok and type(top) == "table" then
                local folders, subFolders = {}, {}

                for _, child in ipairs(top) do
                    if child:IsA("Model") then
                        addModel(child)
                    elseif child:IsA("Folder") then
                        folders[#folders + 1] = child
                    end
                end

                for _, folder in ipairs(folders) do
                    if scanned > 5000 then break end

                    local ok2, subs = pcall(function() return folder:GetChildren() end)
                    if ok2 and type(subs) == "table" then
                        for _, sub in ipairs(subs) do
                            scanned = scanned + 1
                            if sub:IsA("Model") then
                                addModel(sub)
                            elseif sub:IsA("Folder") then
                                subFolders[#subFolders + 1] = sub
                            end
                        end
                    end
                end

                for _, folder in ipairs(subFolders) do
                    if scanned > 8000 then break end

                    local ok3, subs = pcall(function() return folder:GetChildren() end)
                    if ok3 and type(subs) == "table" then
                        for _, sub in ipairs(subs) do
                            scanned = scanned + 1
                            if sub:IsA("Model") then addModel(sub) end
                        end
                    end
                end
            end
        end

        local ownCharacter = me.Character
        local ownRoot = ownCharacter and (ownCharacter:FindFirstChild("HumanoidRootPart") or ownCharacter:FindFirstChildWhichIsA("BasePart"))

        if ownRoot then
            local origin = ownRoot.Position

            table.sort(list, function(a, b)
                local rootA = tpAllResolve(a)
                local rootB = tpAllResolve(b)
                local distA = rootA and (rootA.Position - origin).Magnitude or math.huge
                local distB = rootB and (rootB.Position - origin).Magnitude or math.huge

                if distA ~= distB then return distA < distB end
                return tostring(a.label) < tostring(b.label)
            end)
        end

        return list
    end

    local function tpAllStop(syncToggle)
        tpAllState.enabled = false
        tpAllToken = tpAllToken + 1
        _tpAllCurrent = nil

        if syncToggle and tpAllToggle then
            task.defer(function()
                if tpAllToggle and tpAllState.enabled == false then
                    pcall(function() tpAllToggle:Set(false) end)
                end
            end)
        end
    end

    local function tpAllApply(ownCharacter, ownRoot, destination)
        if not ownRoot or not ownRoot.Parent then return end

        pcall(function()
            ownRoot.CFrame = destination
            ownRoot.AssemblyLinearVelocity = Vector3.zero
            ownRoot.AssemblyAngularVelocity = Vector3.zero
        end)

        if ownCharacter then
            pcall(function() ownCharacter:PivotTo(destination) end)
        end
    end

    local function tpAllRun(token)
        while not destroyed and tpAllState.enabled and tpAllToken == token do
            local ownCharacter, ownRoot, ownHumanoid = tpOwnParts()

            if not ownCharacter or not ownRoot or not ownHumanoid or ownHumanoid.Health <= 0
                or ownRoot.Parent == nil or ownHumanoid.SeatPart then
                task.wait(0.4)
            else
                local targets = tpAllBuildTargets()
                local nextEntry = nil

                if #targets == 0 then
                    tpAllVisited = {}
                    task.wait(0.5)
                else
                    for _, entry in ipairs(targets) do
                        if not tpAllVisited[entry.key] then
                            nextEntry = entry
                            break
                        end
                    end

                    if not nextEntry then
                        tpAllVisited = {}
                        tpAllCycle = tpAllCycle + 1
                        nextEntry = targets[1]
                    end

                    if nextEntry then
                        tpAllVisited[nextEntry.key] = true
                        _tpAllCurrent = nextEntry
                        local skipAtStart = tpAllSkipSerial
                        local announced = false

                        while not destroyed and tpAllState.enabled and tpAllToken == token do
                            local myChar, myRoot, myHum = tpOwnParts()

                            if not myChar or not myRoot or not myHum or myHum.Health <= 0 or myRoot.Parent == nil then
                                break
                            end

                            if tpAllSkipSerial ~= skipAtStart then
                                break
                            end

                            local targetRoot, targetBody, targetHumanoid = tpAllResolve(nextEntry)

                            if not targetRoot or not targetRoot.Parent then
                                break
                            end

                            if targetHumanoid and targetHumanoid.Health <= 0 then
                                break
                            end

                            local destination = tpAllDestination(targetRoot, myChar, targetBody)
                            tpAllApply(myChar, myRoot, destination)

                            if not announced then
                                announced = true

                                local distance = math.floor((targetRoot.Position - myRoot.Position).Magnitude + 0.5)
                                local kind = nextEntry.kind == "player" and "jogador" or "NPC"

                                if ready then
                                    notify("TP All: seguindo " .. kind .. " " .. nextEntry.label .. " (" .. tostring(distance) .. " studs).")
                                end
                            end

                            task.wait(math.clamp((tonumber(tpAllState.interval) or 120) / 1000, 0.03, 1))
                        end

                        _tpAllCurrent = nil
                        task.wait(math.clamp((tonumber(tpAllState.switchDelay) or 300) / 1000, 0.05, 2))
                    end
                end
            end
        end
    end

    local function tpAllSetEnabled(enabled)
        enabled = enabled == true

        if enabled then
            if tpAllState.enabled then return end
            tpAllState.enabled = true
            tpAllVisited = {}
            tpAllCycle = 0
            tpAllToken = tpAllToken + 1

            local token = tpAllToken
            tpCancelBurst()
            task.spawn(function()
                local ok, err = pcall(tpAllRun, token)
                if not ok then issue("tpall", err) end

                if tpAllState.enabled and tpAllToken == token then
                    tpAllState.enabled = false
                end
            end)

            notify("TP All ativado: seguindo jogadores e NPCs. Troca sozinho quando o alvo morre ou some.")
        else
            tpAllStop(false)
            notify("TP All desativado.")
        end
    end

    local function tpAllSkip()
        if not tpAllState.enabled then
            notify("Ative o TP All primeiro para pular de alvo.")
            return
        end

        tpAllSkipSerial = tpAllSkipSerial + 1
        notify("TP All: pulando para o proximo alvo.")
    end

    controller.StopTpAll = function()
        tpAllStop(true)
    end

    ManualTP:AddSection({Name = "TP ALL | JOGADORES + NPCs"})

    ManualTP:AddParagraph(
        "Como funciona",
        "Ao ativar, o painel escolhe um alvo por vez entre jogadores e NPCs (modelos com Humanoid no mapa) e fica teleportando junto com ele. Quando o alvo morre, desaparece ou e derrubado, o TP All troca automaticamente para o proximo mais proximo. Depois de passar por todos, recomeca o ciclo. Use Proximo alvo para pular na hora ou desligue o toggle para parar."
    )

    tpAllToggle = ManualTP:AddToggle({
        Name = "TP All (jogadores e NPCs)",
        Default = false,
        Callback = function(v)
            tpAllSetEnabled(v)
        end
    })

    ManualTP:AddSlider({
        Name = "Intervalo do TP All",
        Min = 30,
        Max = 1000,
        Default = 120,
        Increment = 10,
        ValueName = "ms",
        Callback = function(v)
            tpAllState.interval = v
        end
    })

    ManualTP:AddSlider({
        Name = "Distancia do TP All",
        Min = 2,
        Max = 15,
        Default = 4,
        Increment = 1,
        ValueName = "studs",
        Callback = function(v)
            tpAllState.offset = v
        end
    })

    ManualTP:AddToggle({
        Name = "TP All em jogadores",
        Default = true,
        Callback = function(v)
            tpAllState.players = v
        end
    })

    ManualTP:AddToggle({
        Name = "TP All em NPCs",
        Default = true,
        Callback = function(v)
            tpAllState.npcs = v
        end
    })

    ManualTP:AddToggle({
        Name = "TP All: ignorar aliados",
        Default = false,
        Callback = function(v)
            tpAllState.ignoreTeam = v == true
        end
    })

    ManualTP:AddButton({
        Name = "Proximo alvo do TP All",
        Callback = function()
            tpAllSkip()
        end
    })

    -- ============================================================
    -- ABA OUTROS | MODO GHOST
    -- ============================================================
    local Outros = Window:MakeTab({Name = "Outros"})

    local ghostState = {
        exitOnDamage = true,
        visibleModel = true,
        speed = 60,
        boost = 2.5
    }
    local ghostRun = nil
    local ghostRenderStepName = "LKZ_GhostRender_" .. accountId
    local ghostStop

    local function ghostPanelOpen()
        local rootGui = OrionLib.Root
        local shell = rootGui and rootGui:FindFirstChild("Shell")
        return shell ~= nil and shell.Visible == true
    end

    local function ghostSpotBlocked(point, character, model)
        local ignore = {character}
        if model then ignore[#ignore + 1] = model end

        local overlap = OverlapParams.new()
        overlap.FilterType = Enum.RaycastFilterType.Exclude
        overlap.FilterDescendantsInstances = ignore
        overlap.MaxParts = 30

        local parts = Workspace:GetPartBoundsInRadius(point, 1.8, overlap)

        for _, part in ipairs(parts) do
            if part.CanCollide and part.Transparency < 1 then
                return true
            end
        end

        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        rayParams.FilterDescendantsInstances = ignore
        rayParams.RespectCanCollide = true

        if not Workspace:Raycast(point, Vector3.new(0, -1000, 0), rayParams) then
            return true
        end

        return false
    end

    local function ghostSetModelTransparency(model, visible)
        if not model then return end

        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("BasePart") then
                pcall(function()
                    item.Transparency = visible and 0.55 or 1
                    item.LocalTransparencyModifier = 0
                end)
            end
        end
    end

    local function ghostBuildModel(character)
        local wasArchivable = character.Archivable
        pcall(function() character.Archivable = true end)
        local ok, model = pcall(function()
            return character:Clone()
        end)
        pcall(function() character.Archivable = wasArchivable end)

        if not ok or not model then return nil end

        model.Name = "LKZ_GhostAvatar"

        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("LuaSourceContainer") or item:IsA("ForceField") or item:IsA("Sound")
                or item:IsA("BillboardGui") or item:IsA("Highlight") or item:IsA("SelectionBox")
                or item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") then
                pcall(function() item:Destroy() end)
            end
        end

        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("BasePart") then
                pcall(function()
                    item.Anchored = true
                    item.CanCollide = false
                    item.CanTouch = false
                    item.CanQuery = false
                    item.Massless = true
                    item.CastShadow = false
                    item.LocalTransparencyModifier = 0
                end)
            end
        end

        ghostSetModelTransparency(model, ghostState.visibleModel)

        local cloneHumanoid = model:FindFirstChildOfClass("Humanoid")

        if cloneHumanoid then
            pcall(function()
                cloneHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                cloneHumanoid.NameDisplayDistance = 0
                cloneHumanoid.HealthDisplayDistance = 0
                cloneHumanoid.WalkSpeed = 0
                cloneHumanoid.JumpPower = 0
                cloneHumanoid.JumpHeight = 0
                cloneHumanoid.PlatformStand = true
            end)
        end

        model.PrimaryPart = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
        return model
    end

    local function ghostRender(run, dt)
        if destroyed or ghostRun ~= run then return end

        if Workspace.CurrentCamera ~= run.camera or not run.camera.Parent then
            ghostStop("auto")
            return
        end

        if me.Character ~= run.character or not run.humanoid or run.humanoid.Health <= 0
            or not run.root or not run.root.Parent then
            ghostStop("auto")
            return
        end

        -- Mantem o corpo real fixo na posicao de origem para os outros jogadores.
        pcall(function()
            if not run.root.Anchored then
                run.root.Anchored = true
            end

            run.root.CFrame = run.originRootCF
            run.root.AssemblyLinearVelocity = Vector3.zero
            run.root.AssemblyAngularVelocity = Vector3.zero
        end)

        local panelOpen = ghostPanelOpen()
        local typing = UIS:GetFocusedTextBox() ~= nil
        local menuOpen = false
        pcall(function() menuOpen = GuiService.MenuIsOpen == true end)
        local paused = panelOpen or typing or menuOpen

        if not paused then
            if LKZ_IS_MOBILE then
                if lkzMobile then
                    local delta = lkzMobile.consumeLookDelta()
                    if delta.X ~= 0 or delta.Y ~= 0 then
                        local sensitivity = 0.0042
                        run.yaw = run.yaw - delta.X * sensitivity
                        run.pitch = math.clamp(run.pitch - delta.Y * sensitivity, -1.52, 1.52)
                    end
                end
            else
                if UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
                    pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.LockCenter end)
                end

                local delta = UIS:GetMouseDelta()
                local sensitivity = 0.003
                run.yaw = run.yaw - delta.X * sensitivity
                run.pitch = math.clamp(run.pitch - delta.Y * sensitivity, -1.52, 1.52)
            end
        elseif not LKZ_IS_MOBILE and UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
            pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.Default end)
        end

        local orientation = CFrame.fromOrientation(run.pitch, run.yaw, 0)

        if not paused then
            local forward, right = orientation.LookVector, orientation.RightVector

            local forwardInput = (UIS:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
                - (UIS:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
            local strafeInput = (UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
                - (UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
            local verticalInput = (
                (UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E)) and 1 or 0
            ) - (
                (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.Q)) and 1 or 0
            )

            if LKZ_IS_MOBILE and lkzMobile then
                local touchForward, touchStrafe = lkzMobile.getMove()
                forwardInput = math.clamp(forwardInput + touchForward, -1, 1)
                strafeInput = math.clamp(strafeInput + touchStrafe, -1, 1)
                verticalInput = math.clamp(verticalInput + lkzMobile.getVertical(), -1, 1)
            end

            local move = forward * forwardInput + right * strafeInput
                + Vector3.new(0, verticalInput, 0)

            if move.Magnitude > 0 then
                local speed = math.clamp(tonumber(ghostState.speed) or 60, 5, 600)

                if UIS:IsKeyDown(Enum.KeyCode.LeftShift)
                    or (LKZ_IS_MOBILE and lkzMobile and lkzMobile.isBoost()) then
                    speed = speed * math.clamp(tonumber(ghostState.boost) or 2.5, 1.2, 5)
                end

                local moveScale = math.min(1, move.Magnitude)
                run.rootPos = run.rootPos + move.Unit * speed * moveScale * math.clamp(dt, 0, 0.1)
            end
        end

        pcall(function()
            run.camera.CameraType = Enum.CameraType.Scriptable
            run.camera.CFrame = CFrame.new(run.rootPos + run.camOffset) * orientation
        end)

        if run.ghostModel and run.ghostModel.Parent then
            pcall(function()
                run.ghostModel:PivotTo(CFrame.new(run.rootPos) * CFrame.fromOrientation(0, run.yaw, 0))
            end)
        end
    end

    ghostStop = function(reason)
        local run = ghostRun
        if not run then return end
        ghostRun = nil

        if lkzMobile then
            lkzMobile.clearLook()
            lkzMobile.setLookGate(nil)
            if lkzMobile.getMode() == "ghost" then
                lkzMobile.setMode(nil)
            end
        end

        if run.renderBound then
            pcall(function() RunService:UnbindFromRenderStep(ghostRenderStepName) end)
        end

        if run.renderConnection then
            pcall(function() run.renderConnection:Disconnect() end)
            run.renderConnection = nil
        end

        if run.healthConnection then
            pcall(function() run.healthConnection:Disconnect() end)
            run.healthConnection = nil
        end

        local character = run.character
        local root = run.root
        local humanoid = run.humanoid
        local alive = character and me.Character == character and root and root.Parent
            and humanoid and humanoid.Health > 0

        local destination = nil
        local fallback = false

        if alive then
            destination = run.rootPos

            if ghostSpotBlocked(destination, character, run.ghostModel) then
                local found = nil

                for i = 1, 16 do
                    local candidate = destination + Vector3.new(0, i, 0)

                    if not ghostSpotBlocked(candidate, character, run.ghostModel) then
                        found = candidate
                        break
                    end
                end

                if found then
                    destination = found
                else
                    destination = run.originRootCF.Position
                    fallback = true
                end
            end
        end

        if run.ghostModel then
            pcall(function() run.ghostModel:Destroy() end)
            run.ghostModel = nil
        end

        if run.camera then
            pcall(function()
                run.camera.CameraType = run.savedCamType
                run.camera.CameraSubject = run.savedCamSubject
            end)
        end

        if run.savedBehavior ~= nil then
            pcall(function() UIS.MouseBehavior = run.savedBehavior end)
        end

        for _, item in ipairs(run.transparency or {}) do
            pcall(function()
                if item.part and item.part.Parent then
                    item.part.LocalTransparencyModifier = item.value
                end
            end)
        end

        if root and root.Parent then
            if alive and destination then
                local finalCF = CFrame.new(destination) * CFrame.fromOrientation(0, run.yaw, 0)

                pcall(function() root.Anchored = false end)
                pcall(function() character:PivotTo(finalCF) end)
                pcall(function()
                    root.CFrame = finalCF
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                end)
            else
                pcall(function() root.Anchored = run.savedAnchored == true end)
            end
        end

        if reason ~= "destroy" then
            if not alive then
                notify("Ghost desativado.")
            elseif fallback then
                notify("Destino do ghost bloqueado ou fora do mapa. Voce voltou para a posicao original.")
            elseif reason == "dano" then
                notify("Ghost desativado: seu corpo levou dano.")
            else
                notify("Ghost desativado. Voce apareceu na nova posicao.")
            end
        end
    end

    local function ghostActivate()
        if destroyed or ghostRun then return true end

        if controller.StopFly then
            pcall(controller.StopFly, "ghost")
        end

        local character = me.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local camera = Workspace.CurrentCamera

        if not character or not root or not humanoid or humanoid.Health <= 0 then
            notify("Ghost: seu personagem precisa estar disponivel.")
            return false
        end

        if not camera then
            notify("Ghost: camera indisponivel.")
            return false
        end

        if humanoid.SeatPart then
            notify("Ghost: saia do assento antes de ativar.")
            return false
        end

        local originRootCF = root.CFrame
        local originCamCF = camera.CFrame
        local look = originCamCF.LookVector

        local run = {
            character = character,
            root = root,
            humanoid = humanoid,
            camera = camera,
            originRootCF = originRootCF,
            rootPos = originRootCF.Position,
            camOffset = originCamCF.Position - originRootCF.Position,
            yaw = math.atan2(-look.X, -look.Z),
            pitch = math.asin(math.clamp(look.Y, -1, 1)),
            savedCamType = camera.CameraType,
            savedCamSubject = camera.CameraSubject,
            savedBehavior = UIS.MouseBehavior,
            savedAnchored = root.Anchored == true,
            transparency = {},
            ghostModel = nil,
            lastHealth = humanoid.Health,
            renderBound = false,
            renderConnection = nil,
            healthConnection = nil
        }

        run.ghostModel = ghostBuildModel(character)

        if run.ghostModel then
            run.ghostModel.Parent = camera

            if run.ghostModel.PrimaryPart then
                pcall(function() run.ghostModel:PivotTo(originRootCF) end)
            end
        end

        -- Oculta o corpo real somente na tela local e guarda o estado original.
        for _, item in ipairs(character:GetDescendants()) do
            if item:IsA("BasePart") then
                local ok, value = pcall(function() return item.LocalTransparencyModifier end)

                if ok then
                    run.transparency[#run.transparency + 1] = {part = item, value = value}
                    pcall(function() item.LocalTransparencyModifier = 1 end)
                end
            end
        end

        pcall(function()
            root.Anchored = true
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            humanoid:Move(Vector3.zero, false)
        end)

        pcall(function()
            camera.CameraType = Enum.CameraType.Scriptable
            camera.CFrame = originCamCF
        end)

        ghostRun = run

        if lkzMobile then
            lkzMobile.setMode("ghost")
            lkzMobile.setLookGate(function()
                return ghostRun == run and not ghostPanelOpen()
            end)
        end

        run.healthConnection = humanoid.HealthChanged:Connect(function(newHealth)
            if ghostRun ~= run then return end

            if newHealth < run.lastHealth and ghostState.exitOnDamage then
                ghostStop("dano")
            end

            run.lastHealth = newHealth
        end)

        local function step(dt)
            if destroyed or ghostRun ~= run then return end

            local ok, err = pcall(ghostRender, run, dt)

            if not ok then
                issue("ghost", err)
                ghostStop("erro")
            end
        end

        local bound = pcall(function()
            RunService:BindToRenderStep(ghostRenderStepName, Enum.RenderPriority.Camera.Value + 2, step)
        end)

        if bound then
            run.renderBound = true
        else
            run.renderConnection = RunService.RenderStepped:Connect(step)
        end

        if LKZ_IS_MOBILE then
            notify("Modo Ghost ativado. Joystick move, SUBIR/DESCER mudam a altura, TURBO acelera e arrastar a tela gira a camera. Feche o painel pelo botao LKZ.")
        else
            notify("Modo Ghost ativado. W A S D voa, Espaco sobe, Ctrl desce, Shift acelera. Feche o painel (Insert) para controlar a camera.")
        end
        return true
    end

    local function ghostRequest(enable)
        if enable then
            if ghostRun then return true end
            return ghostActivate()
        end

        if ghostRun then
            ghostStop("manual")
        end

        return true
    end

    controller.StopGhost = ghostStop

    Outros:AddSection({Name = "MODO GHOST"})

    Outros:AddParagraph(
        "Como usar",
        LKZ_IS_MOBILE
            and "Ao ativar, seu corpo fica parado na posicao original enquanto voce voa livremente atravessando paredes. Feche o painel pelo botao flutuante LKZ. Use o joystick virtual para mover, os botoes SUBIR/DESCER para a altura, TURBO para acelerar e arraste a tela para girar a camera. Ao desligar, o destino e validado; se estiver dentro de uma parede ou fora do mapa, voce volta para a posicao original."
            or "Ao ativar, seu corpo fica parado na posicao original para os outros jogadores enquanto voce voa livremente atravessando paredes. Feche o painel (Insert) para controlar a camera com o mouse. W/A/S/D move, Espaco/E sobe, Ctrl/Q desce e Shift acelera. Ao desligar, o destino e validado e seu personagem aparece la; se estiver dentro de uma parede ou fora do mapa, voce volta para a posicao original."
    )

    local ghostToggle

    ghostToggle = Outros:AddToggle({
        Name = "Modo Ghost",
        Default = false,
        Callback = function(v)
            local ok = ghostRequest(v)

            if not ok and v and not ghostRun and ghostToggle then
                task.defer(function()
                    if ghostToggle and not ghostRun then
                        ghostToggle:Set(false)
                    end
                end)
            end
        end
    })

    Outros:AddToggle({
        Name = "Sair do ghost ao levar dano",
        Default = true,
        Callback = function(v)
            ghostState.exitOnDamage = v
        end
    })

    Outros:AddToggle({
        Name = "Mostrar corpo ghost",
        Default = true,
        Callback = function(v)
            ghostState.visibleModel = v

            if ghostRun then
                ghostSetModelTransparency(ghostRun.ghostModel, v)
            end
        end
    })

    Outros:AddSlider({
        Name = "Velocidade do ghost",
        Min = 10,
        Max = 500,
        Default = 60,
        Increment = 5,
        ValueName = "studs/s",
        Callback = function(v)
            ghostState.speed = v
        end
    })

    Outros:AddSlider({
        Name = "Turbo do ghost",
        Min = 120,
        Max = 500,
        Default = 250,
        Increment = 10,
        ValueName = "%",
        Callback = function(v)
            ghostState.boost = v / 100
        end
    })

    -- ============================================================
    -- ABA FLY | FLY INDETECTAVEL (CFrame suave, sem fisica)
    -- ============================================================
    local Fly = Window:MakeTab({Name = "Fly"})

    local flyState = {
        enabled = false,
        speed = 45,
        smooth = 70,
        boost = true,
        boostMultiplier = 1.8
    }
    local flyRun = nil
    local flyToggle = nil
    local flyRenderStepName = "LKZ_FlyRender_" .. accountId
    local flyStop, flyStep, flyAutoDisable

    local function flyRootFor(character, humanoid)
        if not character then return nil end

        local root = character:FindFirstChild("HumanoidRootPart")

        if (not root or not root:IsA("BasePart")) and humanoid and humanoid.RootPart then
            root = humanoid.RootPart
        end

        if (not root or not root:IsA("BasePart")) and character.PrimaryPart then
            root = character.PrimaryPart
        end

        if not root or not root:IsA("BasePart") then
            local ok, found = pcall(function()
                return character:FindFirstChildWhichIsA("BasePart")
            end)

            if ok then root = found end
        end

        if root and root:IsA("BasePart") then
            return root
        end

        return nil
    end

    local function flyGetCharacter()
        local character = me.Character
        if not character then return nil end

        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local root = flyRootFor(character, humanoid)

        return character, root, humanoid
    end

    flyStop = function(reason)
        local run = flyRun
        if not run then return end

        flyRun = nil

        if lkzMobile and lkzMobile.getMode() == "fly" then
            lkzMobile.setMode(nil)
        end

        if run.bound then
            pcall(function()
                RunService:UnbindFromRenderStep(flyRenderStepName)
            end)
        end

        if run.connection then
            pcall(function() run.connection:Disconnect() end)
            run.connection = nil
        end

        if run.root and run.root.Parent then
            pcall(function()
                run.root.AssemblyLinearVelocity = Vector3.zero
                run.root.AssemblyAngularVelocity = Vector3.zero
            end)
        end

        if reason == "error" then
            issue("fly", run.error or "erro desconhecido")
        end
    end

    local function flySyncToggleOff()
        flyState.enabled = false

        if destroyed or not flyToggle then return end

        task.defer(function()
            if flyToggle and not flyRun and not destroyed then
                pcall(function() flyToggle:Set(false) end)
            end
        end)
    end

    flyAutoDisable = function(reason)
        flyStop(reason)
        flySyncToggleOff()
    end

    local function flyRender(dt)
        if destroyed or not flyRun then return end

        local ok, err = pcall(flyStep, dt)

        if not ok then
            if flyRun then flyRun.error = err end
            flyAutoDisable("error")
        end
    end

    local function flyBind(run)
        local bound = pcall(function()
            RunService:BindToRenderStep(
                flyRenderStepName,
                Enum.RenderPriority.Camera.Value - 1,
                flyRender
            )
        end)

        if bound then
            run.bound = true
            return true
        end

        local ok, connection = pcall(function()
            return RunService.RenderStepped:Connect(flyRender)
        end)

        if ok and connection then
            run.connection = connection
            return true
        end

        return false
    end

    flyStep = function(dt)
        local run = flyRun
        if not run or destroyed then return end

        local character, root, humanoid = flyGetCharacter()

        if not character or not root or not humanoid or humanoid.Health <= 0 then
            flyAutoDisable("character")
            return
        end

        local seated = false
        pcall(function() seated = humanoid.SeatPart ~= nil end)

        if seated then
            flyAutoDisable("seat")
            return
        end

        if run.character ~= character or run.root ~= root or run.humanoid ~= humanoid then
            run.character, run.root, run.humanoid = character, root, humanoid
            run.pos = root.Position
            run.lastPos = root.Position
            run.vel = Vector3.zero
        end

        local step = math.clamp(tonumber(dt) or 0, 0, 0.05)
        if step <= 0 then return end

        local speed = math.clamp(tonumber(flyState.speed) or 45, 5, 400)

        if flyState.boost and (
            UIS:IsKeyDown(Enum.KeyCode.LeftShift)
            or (LKZ_IS_MOBILE and lkzMobile and lkzMobile.isBoost())
        ) then
            speed = speed * math.clamp(tonumber(flyState.boostMultiplier) or 1.8, 1.2, 4)
        end

        local actual = root.Position

        if (actual - run.lastPos).Magnitude > 3 + speed * step * 3 then
            -- Teleporte externo, respawn ou empurrao forte: reancora o voo.
            run.pos = actual
            run.vel = Vector3.zero
        end

        local paused = UIS:GetFocusedTextBox() ~= nil

        if not paused then
            pcall(function()
                paused = GuiService.MenuIsOpen == true
            end)
        end

        local desired = Vector3.zero

        if not paused then
            local forwardInput = (UIS:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
                - (UIS:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
            local strafeInput = (UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
                - (UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
            local verticalInput = (
                (UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E)) and 1 or 0
            ) - (
                (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.Q)) and 1 or 0
            )

            if LKZ_IS_MOBILE and lkzMobile then
                local touchForward, touchStrafe = lkzMobile.getMove()
                forwardInput = math.clamp(forwardInput + touchForward, -1, 1)
                strafeInput = math.clamp(strafeInput + touchStrafe, -1, 1)
                verticalInput = math.clamp(verticalInput + lkzMobile.getVertical(), -1, 1)
            end

            if forwardInput ~= 0 or strafeInput ~= 0 or verticalInput ~= 0 then
                local camera = Workspace.CurrentCamera
                local forward = nil

                if camera then
                    local look = camera.CFrame.LookVector
                    forward = Vector3.new(look.X, 0, look.Z)
                end

                if not forward or forward.Magnitude < 0.001 then
                    local look = root.CFrame.LookVector
                    forward = Vector3.new(look.X, 0, look.Z)
                end

                if forward.Magnitude < 0.001 then
                    forward = Vector3.new(0, 0, -1)
                else
                    forward = forward.Unit
                end

                local right = Vector3.new(-forward.Z, 0, forward.X)
                local move = forward * forwardInput + right * strafeInput
                    + Vector3.new(0, verticalInput, 0)

                if move.Magnitude > 1 then
                    move = move.Unit
                end

                if move.Magnitude > 0.001 then
                    desired = move * speed
                end
            end
        end

        local smooth = math.clamp(tonumber(flyState.smooth) or 70, 0, 100) / 100
        local alpha = 1 - math.exp(-(6 + smooth * 30) * step)
        run.vel = run.vel + (desired - run.vel) * alpha

        if desired.Magnitude == 0 and run.vel.Magnitude < 0.05 then
            run.vel = Vector3.zero
        end

        local nextPos = run.pos + run.vel * step
        local base = root.CFrame

        root.CFrame = CFrame.new(nextPos) * base.Rotation

        pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            humanoid:Move(Vector3.zero, false)
        end)

        run.character = character
        run.root = root
        run.humanoid = humanoid
        run.pos = nextPos
        run.lastPos = nextPos
    end

    local function flyActivate()
        if destroyed then return false end
        if flyRun then return true end

        local character, root, humanoid = flyGetCharacter()

        if not character or not root or not humanoid or humanoid.Health <= 0 then
            notify("Fly: personagem precisa estar disponivel.")
            return false
        end

        local seated = false
        pcall(function() seated = humanoid.SeatPart ~= nil end)

        if seated then
            notify("Fly: saia do assento antes de ativar.")
            return false
        end

        if ghostRun and ghostStop then
            pcall(ghostStop, "manual")

            if ghostToggle then
                task.defer(function()
                    if ghostToggle and not ghostRun then
                        pcall(function() ghostToggle:Set(false) end)
                    end
                end)
            end
        end

        local run = {
            character = character,
            root = root,
            humanoid = humanoid,
            pos = root.Position,
            lastPos = root.Position,
            vel = Vector3.zero,
            bound = false,
            connection = nil
        }

        flyRun = run

        if not flyBind(run) then
            flyRun = nil
            notify("Fly: nao foi possivel iniciar o loop.")
            return false
        end

        if lkzMobile then
            lkzMobile.setMode("fly")
        end

        pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            humanoid:Move(Vector3.zero, false)
        end)

        if LKZ_IS_MOBILE then
            notify("Fly indetectavel ativado. Joystick move, SUBIR/DESCER mudam a altura e TURBO acelera. Feche o painel pelo botao LKZ para girar a camera.")
        else
            notify("Fly indetectavel ativado. W A S D voa, Espaco/E sobe, Ctrl/Q desce, Shift acelera.")
        end
        return true
    end

    local function flyRequest(enable)
        if enable then
            if flyRun then return true end
            return flyActivate()
        end

        if flyRun then flyStop("manual") end
        return true
    end

    controller.StopFly = function(reason)
        flyStop(reason or "manual")
        flySyncToggleOff()
    end

    Fly:AddSection({Name = "FLY | VOO INDETECTAVEL"})

    Fly:AddParagraph(
        "Como usar",
        LKZ_IS_MOBILE
            and "Ative pelo botao. Feche o painel pelo botao flutuante LKZ para girar a camera com o dedo. Use o joystick virtual para voar na direcao da camera, SUBIR/DESCER para a altura e TURBO para acelerar (com Impulso ativo). Campo de texto e menu do Roblox pausam o voo. Ativar Ghost ou Fly desliga o outro."
            or "Ative pelo botao ou pela tecla F (atalho configuravel). W/A/S/D voa na direcao da camera, Espaco ou E sobe, Ctrl ou Q desce e Shift acelera. Campo de texto e menu do Roblox pausam o voo. Ativar Ghost ou Fly desliga o outro."
    )

    flyToggle = Fly:AddToggle({
        Name = "Fly indetectavel",
        Default = false,
        BindDefault = "F",
        Callback = function(v)
            flyState.enabled = v

            local ok = flyRequest(v)

            if v and not ok and flyToggle then
                task.defer(function()
                    if flyToggle and not flyRun and flyState.enabled then
                        pcall(function() flyToggle:Set(false) end)
                    end
                end)
            end
        end
    })

    task.defer(function()
        if flyState.enabled and not flyRun and flyToggle and not destroyed then
            pcall(function() flyToggle:Set(false) end)
        end
    end)

    Fly:AddSlider({
        Name = "Velocidade do fly",
        Min = 10,
        Max = 400,
        Default = 45,
        Increment = 5,
        ValueName = "studs/s",
        Callback = function(v)
            flyState.speed = v
        end
    })

    Fly:AddSlider({
        Name = "Suavidade do voo",
        Min = 0,
        Max = 100,
        Default = 70,
        Increment = 5,
        ValueName = "%",
        Callback = function(v)
            flyState.smooth = v
        end
    })

    Fly:AddToggle({
        Name = "Impulso com Shift",
        Default = true,
        Callback = function(v)
            flyState.boost = v
        end
    })

    Fly:AddSlider({
        Name = "Multiplicador do impulso",
        Min = 120,
        Max = 400,
        Default = 180,
        Increment = 10,
        ValueName = "%",
        Callback = function(v)
            flyState.boostMultiplier = v / 100
        end
    })

    Fly:AddParagraph(
        "Perfil indetectavel",
        "O corpo se move apenas por CFrame suave, com passo limitado por quadro. Nao usa PlatformStand, ChangeState, BodyVelocity ou LinearVelocity, nao altera WalkSpeed/JumpPower, nao ancora o personagem e nao cria objetos nele. A aceleracao e a parada sao suavizadas. O impulso pode ser ajustado de 1,2x a 4x. Mantenha a velocidade baixa para reduzir a chance de anti-cheats de velocidade: o padrao 45 studs/s e discreto."
    )

    -- ============================================================
    -- ABA OUTROS | MUNICAO INFINITA
    -- ============================================================
    local ammoState = {
        enabled = false,
        keepFull = true,
        infiniteReserve = true,
        autoReload = true,
        simulateKey = true,
        rewriteArgs = true,
        reloadInterval = 0.5
    }
    local ammoAlive = true
    local ammoRegistry = {}
    local ammoRegistryMap = {}
    local ammoRemotes = {}
    local ammoRemoteList = {}
    local ammoRemoteCacheAt = -100
    local ammoNextScanAt = 0
    local ammoLastReloadAt = 0
    local ammoLastReloadIntent = -10
    local ammoLastShotAt = 0
    local ammoLastSimKeyAt = 0
    local ammoLastLog = {}
    local ammoInsideHook = false
    local ammoAutoCalling = false
    local ammoHookInstalled = false
    local ammoHookActive = false
    local ammoFireButtonHits = { MouseButton1 = 0, MouseButton2 = 0 }
    local ammoDetectedFireButton = nil
    local ammoScanSummary = { fields = 0, clips = 0, reserves = 0, reloads = 0, fires = 0, tools = 0 }

    local ammoNoise, ammoWeakTokens, ammoReserveTokens, ammoMaxTokens = {}, {}, {}, {}

    for _, word in ipairs({
        "time","timer","delay","duration","speed","cooldown","rate","sound","som","anim","anims",
        "animation","animations","icon","icone","color","colour","damage","dano","recoil",
        "spread","range","dist","distance","angle","angulo","fov","offset","power","force",
        "gravity","gravidade","height","altura","velocity","velocidade","penetration","pierce",
        "lifetime","interval","intervalo","key","keybind","keycode","tecla","id","type","tipo",
        "name","nome","text","texto","label","rotulo","mode","modo","visible","visivel",
        "enabled","auto","cost","price","preco","buy","purchase","shop","loja","robux",
        "gamepass","pass","ui","hud","gui","display","effect","effects","efeito","particle",
        "particles","trail","beam","muzzle","marker","model","prefab","asset","reloading",
        "update","view","visual","state","status","ping","size","tamanho","temporizador",
        "tempo","countdown","infinite","infinito","unlimited","ilimitado"
    }) do ammoNoise[word] = true end

    -- "size"/"tamanho" e aceito apenas em campos de pente (ex.: ClipSize, MagSize).
    ammoNoise.size, ammoNoise.tamanho = nil, nil

    for _, word in ipairs({
        "clip","clipe","mag","round","rounds","shot","shots","charge","carga","charges",
        "bala","balas","tiro","tiros","disparo","disparos","reserve","reserva","spare",
        "extra","backup","estoque","sobra","total","pool","pouch","bolso","projeteis",
        "projetil","projectile","projectiles","pellets","cartucho","cartuchos"
    }) do ammoWeakTokens[word] = true end

    for _, word in ipairs({"reserve","reserva","spare","extra","backup","estoque","sobra","total","pool","pouch","bolso"}) do
        ammoReserveTokens[word] = true
    end

    for _, word in ipairs({"max","maximum","maximo","maxima","capacity","capacidade","cap","limit","limite","size","tamanho"}) do
        ammoMaxTokens[word] = true
    end

    local function ammoTokens(name)
        local s = tostring(name or "")
        s = s:gsub("(%l)(%u)", "%1_%2")
        s = s:gsub("[^%w]+", "_")

        local tokens = {}

        for word in s:gmatch("[%w]+") do
            tokens[#tokens + 1] = word:lower()
        end

        return tokens
    end

    local function ammoWordSet(tokens)
        local set = {}

        for _, word in ipairs(tokens) do
            set[word] = true
        end

        return set
    end

    local function ammoFieldRole(name)
        local low = tostring(name or ""):lower()
        local plain = low:gsub("[^%w]", "")
        local tokens = ammoTokens(name)
        local words = ammoWordSet(tokens)

        if (words.size or words.tamanho)
            and not (words.mag or words.magazine or words.clip or words.clipe
                or words.ammo or words.muni or words.pente or words.cartucho) then
            return nil
        end

        for word in pairs(ammoNoise) do
            if words[word] then return nil end
        end

        local recognized = plain:find("ammo", 1, true)
            or plain:find("muni", 1, true)
            or plain:find("munic", 1, true)
            or plain:find("bullet", 1, true)
            or plain:find("cartuch", 1, true)
            or plain:find("pente", 1, true)
            or plain:find("clip", 1, true)
            or plain:find("clipe", 1, true)
            or plain:find("magazine", 1, true)
            or plain:find("dispar", 1, true)

        if not recognized then
            for word in pairs(ammoWeakTokens) do
                if words[word] then
                    recognized = true
                    break
                end
            end
        end

        if not recognized then return nil end

        for word in pairs(ammoMaxTokens) do
            if words[word] then return "max" end
        end

        for word in pairs(ammoReserveTokens) do
            if words[word] then return "reserve" end
        end

        return "clip"
    end

    local function ammoParseNumber(raw)
        if type(raw) == "number" then
            local n = raw :: number
            if n == n and math.abs(n) < 1e12 then return n end
            return nil
        end

        if type(raw) ~= "string" then return nil end

        local a, sep, b = raw:match("^%s*([%-]?%d+%.?%d*)%s*([/:])%s*([%-]?%d+%.?%d*)")

        if a and b then
            local n, m = tonumber(a), tonumber(b)

            if n then return n, m, sep end

            return nil
        end

        local n = tonumber(raw:match("^%s*([%-]?%d+%.?%d*)"))

        if n then return n end

        return nil
    end

    local function ammoReadRaw(entry)
        local inst = entry.inst
        if not inst or not inst.Parent then return nil end

        if entry.kind == "value" then
            local ok, value = pcall(function() return inst.Value end)
            if ok then return value end
        else
            local ok, value = pcall(function() return inst:GetAttribute(entry.attr) end)
            if ok then return value end
        end

        return nil
    end

    local function ammoAddEntry(temp, container, inst, kind, attr)
        local name = kind == "attribute" and attr or inst.Name
        local role = ammoFieldRole(name)

        if not role then return end

        local effective = container

        if inst:IsA("Tool") then
            effective = inst
        else
            local node = inst.Parent

            while node and node ~= game do
                if node:IsA("Tool") then
                    effective = node
                    break
                end

                if node == container then break end
                node = node.Parent
            end
        end

        local key = kind == "attribute"
            and (tostring(inst) .. "|attr|" .. tostring(attr))
            or tostring(inst)

        if temp[key] then return end

        local old = ammoRegistryMap[key]
        local entry = old or {}

        entry.key = key
        entry.kind = kind
        entry.inst = inst
        entry.attr = attr
        entry.name = name
        entry.role = role
        entry.container = effective
        entry.best = old and old.best or 0
        entry.prev = old and old.prev or nil
        entry.pairCap = old and old.pairCap or nil
        entry.pairSep = old and old.pairSep or nil
        entry.wroteValue = old and old.wroteValue or nil
        entry.cur = old and old.cur or nil
        entry.numType = old and old.numType or nil

        temp[key] = entry
    end

    local function ammoScanAttributes(temp, container, inst)
        local ok, attrs = pcall(function() return inst:GetAttributes() end)

        if ok and type(attrs) == "table" then
            for attrName in pairs(attrs) do
                ammoAddEntry(temp, container, inst, "attribute", attrName)
            end
        end
    end

    local function ammoScanTree(temp, container, root)
        if not root or not root.Parent then return end

        ammoScanAttributes(temp, container, root)

        local ok, desc = pcall(function() return root:GetDescendants() end)
        if not ok or not desc then return end

        for _, item in ipairs(desc) do
            if item:IsA("IntValue") or item:IsA("NumberValue") or item:IsA("StringValue") then
                ammoAddEntry(temp, container, item, "value")
            elseif item.Name == "Handle" or item.Name == "HumanoidRootPart" then
                ammoScanAttributes(temp, container, item)
            end
        end
    end

    local function ammoScanRegistry()
        local temp = {}
        local character = me.Character

        if character then
            ammoScanTree(temp, character, character)
        end

        ammoScanAttributes(temp, me, me)

        local tools = {}

        if character then
            for _, child in ipairs(character:GetChildren()) do
                if child:IsA("Tool") then
                    tools[#tools + 1] = child
                end
            end
        end

        local backpack = me:FindFirstChildOfClass("Backpack")

        if backpack then
            for _, child in ipairs(backpack:GetChildren()) do
                if child:IsA("Tool") then
                    tools[#tools + 1] = child
                end
            end
        end

        for _, tool in ipairs(tools) do
            ammoScanTree(temp, tool, tool)
        end

        local camera = Workspace.CurrentCamera

        if camera then
            ammoScanTree(temp, camera, camera)
        end

        local list = {}
        local summary = { fields = 0, clips = 0, reserves = 0, reloads = 0, fires = 0, tools = #tools }

        for _, entry in pairs(temp) do
            local raw = ammoReadRaw(entry)
            local cur, pairCap, sep = ammoParseNumber(raw)

            if cur then
                entry.cur = cur

                if not entry.prev then
                    entry.prev = cur
                end

                if pairCap and pairCap > 0 then
                    entry.pairCap, entry.pairSep = pairCap, sep or "/"
                end

                if type(raw) == "string" then
                    entry.numType = "string"
                else
                    entry.numType = type(raw)
                end

                local fromWrite = entry.wroteValue ~= nil
                    and math.abs(cur - entry.wroteValue) < 0.0001

                if entry.role == "max" then
                    entry.best = cur
                elseif not fromWrite and cur > (entry.best or 0) then
                    entry.best = cur
                end

                if entry.role == "max" then
                    -- campos de limite so alimentam o calculo de capacidade
                elseif entry.role == "reserve" then
                    summary.reserves = summary.reserves + 1
                else
                    summary.clips = summary.clips + 1
                end

                summary.fields = summary.fields + 1
                list[#list + 1] = entry
            end
        end

        for _, info in ipairs(ammoRemoteList) do
            if info.inst and info.inst.Parent then
                if info.reloadSeen or info.kind == "reload" then
                    summary.reloads = summary.reloads + 1
                elseif info.fireSeen or info.kind == "fire" then
                    summary.fires = summary.fires + 1
                end
            end
        end

        local map = {}

        for _, entry in ipairs(list) do
            map[entry.key] = entry
        end

        ammoRegistry = list
        ammoRegistryMap = map
        ammoScanSummary = summary
        return summary
    end

    local ammoReloadStems = {"reload","recarreg","refill","resupply","reabastec","recharge"}
    local ammoFireStems = {"shoot","fire","atir","dispar","trigger","attack","ataque","bullet","projetil","projectile"}

    local function ammoClassifyRemote(inst)
        local name = tostring(inst and inst.Name or "")
        local plain = name:lower():gsub("[^%w]", "")
        local words = ammoWordSet(ammoTokens(name))

        if plain:find("buy", 1, true) or plain:find("purchase", 1, true)
            or plain:find("shop", 1, true) or plain:find("robux", 1, true)
            or plain:find("gamepass", 1, true) then
            return nil
        end

        for _, word in ipairs({
            "equip","unequip","holster","inspect","sound","animation","anim","effect",
            "effects","visual","camera","music","emote","trail","beam","particle","particles",
            "display","icon","ui","hud","gui","view","render","theme","layout"
        }) do
            if words[word] or (#word >= 5 and plain:find(word, 1, true)) then
                return nil
            end
        end

        for _, stem in ipairs(ammoReloadStems) do
            if plain:find(stem, 1, true) then return "reload", 2 end
        end

        if plain:find("ammo", 1, true) or plain:find("muni", 1, true)
            or plain:find("munic", 1, true) then
            return "ammo", 1
        end

        for _, stem in ipairs(ammoFireStems) do
            if plain:find(stem, 1, true) then
                if stem == "fire" and (plain:find("firework", 1, true)
                    or plain:find("fireplace", 1, true)
                    or plain:find("fireeffect", 1, true)) then
                    -- nome decorativo, nao e disparo
                else
                    return "fire", 1
                end
            end
        end

        local tokens = ammoWordSet(ammoTokens(inst and inst.Name))

        if tokens.mag or tokens.clip or tokens.magazine or tokens.clipe
            or tokens.bala or tokens.balas or tokens.pente or tokens.cartucho
            or tokens.bullets or tokens.bullet then
            return "ammo", 1
        end

        return nil
    end

    local function ammoRememberRemote(inst, kind, confidence, args)
        if not inst or not inst.Parent then return end

        local info = ammoRemotes[inst]

        if not info then
            local guessed, guessConfidence = ammoClassifyRemote(inst)

            info = {
                inst = inst,
                nameKind = guessed,
                kind = guessed or kind or "unknown",
                confidence = guessConfidence or 0,
                reloadSeen = guessed == "reload",
                fireSeen = guessed == "fire",
                learnedReload = false,
                learnedFire = false,
                args = nil,
                calls = 0,
                lastAt = 0
            }

            ammoRemotes[inst] = info
            ammoRemoteList[#ammoRemoteList + 1] = info
        end

        if kind == "reload" then
            info.reloadSeen = true
            if (confidence or 0) >= 2 then info.learnedReload = true end
            info.kind, info.confidence = "reload", math.max(info.confidence or 0, confidence or 0)
        elseif kind == "fire" then
            info.fireSeen = true
            if (confidence or 0) >= 2 then info.learnedFire = true end
            if info.kind ~= "reload" then
                info.kind, info.confidence = "fire", math.max(info.confidence or 0, confidence or 0)
            end
        elseif kind == "ammo" then
            if info.kind == "unknown" then
                info.kind, info.confidence = "ammo", math.max(info.confidence or 0, confidence or 0)
            end
        end

        if args ~= nil then info.args = args end

        return info
    end

    local function ammoScanRemotes(force)
        local now = os.clock()
        if not force and now - ammoRemoteCacheAt < 8 then return end
        ammoRemoteCacheAt = now

        local function look(inst, deep, limit)
            if not inst or not inst.Parent then return end

            local ok, desc = pcall(function()
                return deep and inst:GetDescendants() or inst:GetChildren()
            end)

            if not ok or not desc then return end

            local count = 0

            for _, item in ipairs(desc) do
                count = count + 1
                if count > limit then break end

                if item:IsA("RemoteEvent") or item:IsA("UnreliableRemoteEvent")
                    or item:IsA("RemoteFunction") then
                    local kind, confidence = ammoClassifyRemote(item)

                    if kind then
                        ammoRememberRemote(item, kind, confidence)
                    end
                end
            end
        end

        pcall(function() look(game:GetService("ReplicatedStorage"), true, 9000) end)
        pcall(function() look(game:GetService("ReplicatedFirst"), true, 3000) end)

        local character = me.Character

        if character then
            for _, item in ipairs(character:GetChildren()) do
                if item:IsA("Tool") then look(item, true, 500) end
            end
        end

        local backpack = me:FindFirstChildOfClass("Backpack")

        if backpack then
            for _, item in ipairs(backpack:GetChildren()) do
                if item:IsA("Tool") then look(item, true, 500) end
            end
        end
    end

    local ammoCapGeneric = {}

    for _, word in ipairs({
        "current","atual","count","contador","amount","quantidade","valor","value",
        "weapon","arm","arma","gun","player","local","main","primary","secundario",
        "max","maximum","maximo","maxima","capacity","capacidade","cap","limit","limite",
        "size","tamanho","reserve","reserva","total","extra","spare"
    }) do ammoCapGeneric[word] = true end

    local function ammoSharedScore(aTokens, bTokens)
        local a, b, shared = {}, {}, 0

        for _, word in ipairs(aTokens) do
            if not ammoCapGeneric[word] then a[word] = true end
        end

        for _, word in ipairs(bTokens) do
            if not ammoCapGeneric[word] then b[word] = true end
        end

        for word in pairs(a) do
            if b[word] then shared = shared + 1 end
        end

        return shared
    end

    local function ammoCapFor(entry)
        local tokens = ammoTokens(entry.name)
        local best, bestScore, bestHint, bestSmall = nil, -1, -1, nil

        for _, other in ipairs(ammoRegistry) do
            if other.role == "max" and other.container == entry.container then
                local n = other.cur

                if n and n >= 1 and n < 1e6 and n == math.floor(n) then
                    local score = ammoSharedScore(tokens, ammoTokens(other.name))
                    local hint = 0

                    if (entry.best and math.abs(n - entry.best) < 0.001)
                        or (entry.cur and math.abs(n - entry.cur) < 0.001) then
                        hint = 1
                    end

                    if not best or score > bestScore
                        or (score == bestScore and hint > bestHint)
                        or (score == bestScore and hint == bestHint
                            and n < (bestSmall or math.huge)) then
                        best, bestScore, bestHint, bestSmall = n, score, hint, n
                    end
                end
            end
        end

        return best
    end

    local function ammoDesiredFor(entry)
        if entry.role == "reserve" then
            if ammoState.infiniteReserve then
                return math.max(9999, entry.best or 0, entry.cur or 0)
            end

            return math.max(entry.best or 0, entry.cur or 0)
        end

        local cap = ammoCapFor(entry)
        local target = math.max(cap or 0, entry.best or 0, entry.pairCap or 0)

        if target <= 0 then target = entry.cur or 0 end

        return target
    end

    local function ammoWriteEntry(entry, value)
        local inst = entry.inst
        if not inst or not inst.Parent then return false end

        local out = math.floor(value + 0.5)
        if out < 0 then out = 0 end

        local writeValue

        if entry.numType == "string" then
            if entry.pairCap then
                local maxOut = out

                if entry.role == "reserve" and ammoState.infiniteReserve then
                    maxOut = math.max(out, 9999)
                else
                    maxOut = math.max(entry.pairCap, out)
                end

                writeValue = tostring(out) .. (entry.pairSep or "/") .. tostring(math.floor(maxOut + 0.5))
            else
                writeValue = tostring(out)
            end
        else
            writeValue = out
        end

        local ok

        if entry.kind == "value" then
            ok = pcall(function() inst.Value = writeValue end)
        else
            ok = pcall(function() inst:SetAttribute(entry.attr, writeValue) end)
        end

        if ok then
            entry.prev = out
            entry.cur = out
            entry.wroteValue = out
            return true
        end

        return false
    end

    local function ammoCopyArgs(args, count)
        local copy = {}

        for i = 1, count do
            copy[i] = args[i]
        end

        copy.n = count
        return copy
    end

    local function ammoEquippedTool()
        local character = me.Character
        if not character then return nil end
        return character:FindFirstChildOfClass("Tool")
    end

    local function ammoInTool(inst)
        if not inst or not inst.Parent then return false end

        local character = me.Character

        if character then
            for _, child in ipairs(character:GetChildren()) do
                if child:IsA("Tool") and (inst == child or inst:IsDescendantOf(child)) then
                    return true
                end
            end
        end

        local backpack = me:FindFirstChildOfClass("Backpack")

        if backpack then
            for _, child in ipairs(backpack:GetChildren()) do
                if child:IsA("Tool") and (inst == child or inst:IsDescendantOf(child)) then
                    return true
                end
            end
        end

        return false
    end

    local function ammoArgLooksReload(value)
        if type(value) ~= "string" then return false end

        local low = value:lower()

        if low:find("reload", 1, true) then return true end
        if low:find("recarreg", 1, true) then return true end
        if low:find("refill", 1, true) then return true end
        if low:find("reabastec", 1, true) then return true end
        if low:find("resupply", 1, true) then return true end
        if low:find("ammo", 1, true) then return true end
        if low:find("muni", 1, true) then return true end

        return false
    end

    local function ammoArgsLookReload(args)
        local count = args.n or #args

        for i = 1, count do
            if ammoArgLooksReload(args[i]) then return true end
        end

        return false
    end

    local function ammoCallRelevant(inst, args)
        local kind = ammoClassifyRemote(inst)

        if kind == "reload" or kind == "ammo" or kind == "fire" then return true end
        if ammoArgsLookReload(args) then return true end
        if ammoInTool(inst) then return true end

        return false
    end

    local function ammoLearnReloadFromLog(now, window)
        local learned = false

        for i = #ammoLastLog, 1, -1 do
            local item = ammoLastLog[i]
            if now - item.time > window then break end

            if not item.auto and ammoCallRelevant(item.inst, item.args) then
                local info = ammoRemotes[item.inst]
                local argsReload = ammoArgsLookReload(item.args)
                local knownFire = info and info.kind == "fire" and not info.reloadSeen
                    and not argsReload and item.mouse == true

                if not knownFire then
                    local learnedInfo = ammoRememberRemote(item.inst, "reload", 2, item.args)

                    if learnedInfo then
                        learnedInfo.learnedReload = true
                        learned = true
                    end
                end
            end
        end

        return learned
    end

    local function ammoLearnFireFromLog(now, window)
        for i = #ammoLastLog, 1, -1 do
            local item = ammoLastLog[i]
            if now - item.time > window then break end

            if not item.auto and ammoInTool(item.inst) and not ammoArgsLookReload(item.args) then
                ammoRememberRemote(item.inst, "fire", 1, item.args)
            end
        end
    end

    local function ammoOnNaturalDrop(entry, before, after, now)
        if entry.role == "clip" then
            ammoLearnFireFromLog(now, 0.35)
        end
    end

    local function ammoOnNaturalRise(entry, before, after, now)
        if entry.role == "clip" and after > before then
            ammoLearnReloadFromLog(now, 0.45)
        end
    end

    local function ammoRefreshEntry(entry, now)
        local raw = ammoReadRaw(entry)
        if raw == nil then return end

        local cur, pairCap, sep = ammoParseNumber(raw)
        if not cur then return end

        entry.cur = cur

        if pairCap and pairCap > 0 then
            entry.pairCap = entry.pairCap or pairCap
            entry.pairSep = entry.pairSep or sep or "/"
        end

        local previouslyWritten = entry.wroteValue ~= nil
            and math.abs(cur - entry.wroteValue) < 0.0001

        if not previouslyWritten then
            entry.wroteValue = nil

            if entry.role == "max" then
                entry.best = cur
            elseif cur > (entry.best or 0) then
                entry.best = cur
            end

            if entry.prev ~= nil then
                local delta = cur - entry.prev

                if delta < -0.0001 then
                    entry.lastDropAt = now
                    ammoOnNaturalDrop(entry, entry.prev, cur, now)
                elseif delta > 0.0001 then
                    entry.lastRiseAt = now
                    ammoOnNaturalRise(entry, entry.prev, cur, now)
                end
            end

            entry.prev = cur
        end

        if ammoState.keepFull and entry.role ~= "max" then
            local target = ammoDesiredFor(entry)

            if target and target > 0 and cur < target - 0.0001 then
                ammoWriteEntry(entry, target)
            end
        end
    end

    local function ammoRefreshRegistry(now)
        for _, entry in ipairs(ammoRegistry) do
            ammoRefreshEntry(entry, now)
        end
    end

    local function ammoOnOutgoing(self, method, args)
        if not ammoAlive or destroyed or not ammoHookActive or not ammoState.enabled then
            return nil
        end

        local okClass, className = pcall(function() return self.ClassName end)
        if not okClass then return nil end
        if className ~= "RemoteEvent" and className ~= "UnreliableRemoteEvent"
            and className ~= "RemoteFunction" then
            return nil
        end

        local count = args.n or #args
        local copy = ammoCopyArgs(args, count)
        local now = os.clock()
        local auto = ammoAutoCalling == true
        local pressed1 = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
        local pressed2 = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        local touchDown = LKZ_IS_MOBILE and lkzMobile ~= nil and lkzMobile.touchCount > 0
        local mouseDown = pressed1 or pressed2 or touchDown

        ammoLastLog[#ammoLastLog + 1] = {
            inst = self,
            method = method,
            args = copy,
            time = now,
            auto = auto,
            mouse = mouseDown
        }

        if #ammoLastLog > 40 then
            table.remove(ammoLastLog, 1)
        end

        if auto then return nil end

        local info = ammoRemotes[self]
        local inTool = ammoInTool(self)

        if not info then
            local kind, confidence = ammoClassifyRemote(self)

            if kind then
                info = ammoRememberRemote(self, kind, confidence or 1, nil)
            elseif inTool then
                info = ammoRememberRemote(self, "ammo", 1, nil)
            end
        end

        if not info then return nil end

        info.calls = (info.calls or 0) + 1
        info.lastAt = now

        local learnedReloadCall = false

        -- Aprende recarga quando a chamada sai logo apos o botao de recarga.
        if now - ammoLastReloadIntent <= 0.6 and not mouseDown then
            local looksReload = ammoArgsLookReload(copy) or info.kind == "reload"
                or info.reloadSeen

            if looksReload or (inTool and not info.fireSeen) then
                ammoRememberRemote(self, "reload", 2, copy)
                info = ammoRemotes[self]
                info.learnedReload = true
                learnedReloadCall = true
            end
        end

        local isFireCall = info.fireSeen or info.kind == "fire"
            or (inTool and mouseDown and info.nameKind ~= "reload"
                and not ammoArgsLookReload(copy))

        if isFireCall and not learnedReloadCall then
            ammoRememberRemote(self, "fire", 1, nil)
            info = ammoRemotes[self]

            ammoLastShotAt = now

            if touchDown and not pressed1 and not pressed2 then
                ammoDetectedFireButton = "Touch"
            elseif pressed1 and not pressed2 then
                ammoFireButtonHits.MouseButton1 = ammoFireButtonHits.MouseButton1 + 1
            elseif pressed2 and not pressed1 then
                ammoFireButtonHits.MouseButton2 = ammoFireButtonHits.MouseButton2 + 1
            end

            if ammoFireButtonHits.MouseButton1 >= ammoFireButtonHits.MouseButton2 + 3 then
                ammoDetectedFireButton = "MouseButton1"
            elseif ammoFireButtonHits.MouseButton2 >= ammoFireButtonHits.MouseButton1 + 3 then
                ammoDetectedFireButton = "MouseButton2"
            end

            if ammoState.rewriteArgs then
                local clips = {}

                for _, entry in ipairs(ammoRegistry) do
                    if entry.role == "clip" then
                        local live = ammoParseNumber(ammoReadRaw(entry))

                        if live then
                            entry.cur = live

                            local target = ammoDesiredFor(entry)

                            if target and target > live then
                                clips[#clips + 1] = {
                                    cur = math.floor(live + 0.5),
                                    target = math.floor(target + 0.5)
                                }
                            end
                        end
                    end
                end

                if #clips > 0 then
                    local rewritten = nil

                    for i = 1, count do
                        local value = args[i]

                        if type(value) == "number" and value == math.floor(value)
                            and value >= 0 then
                            for _, clip in ipairs(clips) do
                                if value == clip.cur or value == clip.cur - 1
                                    or value == clip.cur + 1 then
                                    if not rewritten then
                                        rewritten = ammoCopyArgs(args, count)
                                    end

                                    rewritten[i] = clip.target
                                    break
                                end
                            end
                        end
                    end

                    if rewritten then
                        return rewritten
                    end
                end
            end
        end

        return nil
    end

    local ammoGetNamecallMethod = type(getnamecallmethod) == "function" and getnamecallmethod
        or (type(env.getnamecallmethod) == "function" and env.getnamecallmethod or nil)

    local ammoOldNamecall, ammoHookWrapper

    local function ammoInstallHook()
        if ammoHookInstalled then
            ammoHookActive = true
            return true
        end

        local mm = type(hookmetamethod) == "function" and hookmetamethod
            or (type(env.hookmetamethod) == "function" and env.hookmetamethod or nil)
        local rawmeta = type(getrawmetatable) == "function" and getrawmetatable
            or (type(env.getrawmetatable) == "function" and env.getrawmetatable or nil)
        local makeClosure = type(newcclosure) == "function" and newcclosure
            or (type(env.newcclosure) == "function" and env.newcclosure or nil)
        local toggleReadonly = type(setreadonly) == "function" and setreadonly
            or (type(env.setreadonly) == "function" and env.setreadonly or nil)

        if not ammoGetNamecallMethod then
            ammoGetNamecallMethod = type(env.getnamecallmethod) == "function"
                and env.getnamecallmethod or nil
        end

        local function wrapper(self, ...)
            local method = nil

            if ammoGetNamecallMethod then
                local ok, value = pcall(ammoGetNamecallMethod)
                if ok then method = value end
            end

            if ammoHookActive and ammoAlive and not ammoInsideHook and ammoOldNamecall
                and (method == "FireServer" or method == "InvokeServer") then
                local args = table.pack(...)
                local newArgs = nil

                ammoInsideHook = true
                local ok, result = pcall(ammoOnOutgoing, self, method, args)
                ammoInsideHook = false

                if ok and type(result) == "table" then
                    newArgs = result
                end

                if newArgs then
                    return ammoOldNamecall(self, table.unpack(newArgs, 1, newArgs.n or #newArgs))
                end
            end

            if not ammoOldNamecall then
                return nil
            end

            return ammoOldNamecall(self, ...)
        end

        ammoHookWrapper = makeClosure and makeClosure(wrapper) or wrapper

        if mm and ammoGetNamecallMethod then
            local ok, original = pcall(function()
                return mm(game, "__namecall", ammoHookWrapper)
            end)

            if ok and type(original) == "function" then
                ammoOldNamecall = original
                ammoHookInstalled = true
                ammoHookActive = true
                return true
            end
        end

        if rawmeta then
            local ok, mt = pcall(rawmeta, game)

            if ok and type(mt) == "table" and type(mt.__namecall) == "function" then
                local original = mt.__namecall
                local assignOK = pcall(function()
                    if toggleReadonly then pcall(toggleReadonly, mt, false) end
                    mt.__namecall = ammoHookWrapper
                    if toggleReadonly then pcall(toggleReadonly, mt, true) end
                end)

                if assignOK then
                    ammoOldNamecall = original
                    ammoHookInstalled = true
                    ammoHookActive = true
                    return true
                end
            end
        end

        ammoHookActive = false
        issue("municao", "hook de remotos indisponivel neste executor")
        return false
    end

    local function ammoIsReloadCandidate(info)
        local inst = info and info.inst
        if not inst or not inst.Parent then return false end
        if info.kind == "fire" and not info.reloadSeen then return false end
        if info.learnedReload then return true end
        if info.kind == "reload" then return true end
        if info.reloadSeen and (info.confidence or 0) >= 2 then return true end
        if info.kind == "ammo" and ammoInTool(inst) then return true end
        return false
    end

    local function ammoInvokeRemote(info)
        local inst = info and info.inst
        if not inst or not inst.Parent then return false end

        local args = info.args
        local count = args and (args.n or #args) or 0

        ammoAutoCalling = true
        local ok = pcall(function()
            if inst:IsA("RemoteFunction") then
                inst:InvokeServer(table.unpack(args or {}, 1, count))
            else
                inst:FireServer(table.unpack(args or {}, 1, count))
            end
        end)
        ammoAutoCalling = false

        return ok
    end

    local function ammoDoReload(manual)
        if destroyed or not ammoAlive then return false end

        local now = os.clock()

        if not manual and now - ammoLastReloadAt < math.max(0.1, ammoState.reloadInterval) then
            return false
        end

        local called = 0

        for _, info in ipairs(ammoRemoteList) do
            if ammoIsReloadCandidate(info) and ammoInvokeRemote(info) then
                called = called + 1
            end
        end

        if called > 0 then
            ammoLastReloadAt = now
        end

        return called > 0
    end

    local function ammoBindName()
        local value = preferences["Outros:bind:Tecla de recarga"]

        if type(value) == "string" and value ~= "" then return value end

        return "R"
    end

    local function ammoSimulateReloadKey()
        if not ammoState.simulateKey then return false end
        if LKZ_IS_MOBILE then return false end

        local name = ammoBindName()

        if name == "None" or name == "MouseButton1" or name == "MouseButton2"
            or name == "MouseButton3" then
            return false
        end

        if UIS:GetFocusedTextBox() then return false end

        -- Nao simula teclas enquanto o painel esta aberto para nao atrapalhar os controles.
        local okPanel, panelRoot = pcall(function() return OrionLib.Root end)
        if okPanel and panelRoot then
            local shell = panelRoot:FindFirstChild("Shell")
            if shell and shell.Visible then return false end
        end

        local okMenu, menuOpen = pcall(function() return GuiService.MenuIsOpen end)
        if okMenu and menuOpen then return false end

        local now = os.clock()

        if now - ammoLastSimKeyAt < 0.12 then return false end

        local okEnum, keyCode = pcall(function() return Enum.KeyCode[name] end)
        if not okEnum or not keyCode then return false end

        local ok = pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, keyCode, false, game)
            task.delay(0.05, function()
                pcall(function()
                    game:GetService("VirtualInputManager"):SendKeyEvent(false, keyCode, false, game)
                end)
            end)
        end)

        if ok then
            ammoLastSimKeyAt = now
        end

        return ok
    end

    local ammoLastRestoreAt = 0

    local function ammoStep(dt)
        if destroyed or not ammoAlive or not ammoState.enabled then return end

        local now = os.clock()

        if now >= ammoNextScanAt then
            ammoNextScanAt = now + 1.5
            ammoScanRemotes(false)
            ammoScanRegistry()
        end

        if now - ammoLastRestoreAt >= 0.02 then
            ammoLastRestoreAt = now
            ammoRefreshRegistry(now)
        end

        if not ammoState.autoReload then return end
        if now - ammoLastReloadAt < math.max(0.1, ammoState.reloadInterval) then return end

        local hasClip = false
        local newDrop = false
        local newShot = ammoLastShotAt > ammoLastReloadAt

        for _, entry in ipairs(ammoRegistry) do
            if entry.role == "clip" then
                hasClip = true

                if entry.lastDropAt and entry.lastDropAt > ammoLastReloadAt then
                    newDrop = true
                end
            end
        end

        local tool = ammoEquippedTool()

        if newDrop or newShot then
            ammoDoReload(false)
            ammoSimulateReloadKey()
            ammoLastReloadAt = now
        elseif not hasClip and tool then
            -- Sem contador de municao rastreado: alterna a tecla de recarga.
            ammoSimulateReloadKey()
            ammoLastReloadAt = now
        end
    end

    local function ammoForceFill()
        ammoScanRemotes(true)
        ammoScanRegistry()

        local now = os.clock()
        local filled, checked = 0, 0

        for _, entry in ipairs(ammoRegistry) do
            if entry.role ~= "max" then
                checked = checked + 1
                ammoRefreshEntry(entry, now)

                local target = ammoDesiredFor(entry)
                if target and target > 0 and entry.cur and entry.cur < target - 0.0001 then
                    if ammoWriteEntry(entry, target) then
                        filled = filled + 1
                    end
                end
            end
        end

        return filled, checked
    end

    local function ammoSummaryLine()
        local s = ammoScanSummary or {}
        local parts = {
            string.format("%d campo(s) de municao", s.fields or 0),
            string.format("%d recarga(s)", s.reloads or 0),
            string.format("%d disparo(s)", s.fires or 0)
        }

        if ammoDetectedFireButton then
            parts[#parts + 1] = "botao de tiro: " .. ammoDetectedFireButton
        end

        parts[#parts + 1] = ammoHookInstalled and "hook ativo" or "hook indisponivel"

        return table.concat(parts, " | ")
    end

    local function ammoWatchContainer(container)
        if not container then return end

        connect(container.ChildAdded, function(child)
            if child:IsA("Tool") then
                ammoNextScanAt = 0
                ammoRemoteCacheAt = -100
            end
        end)

        connect(container.ChildRemoved, function(child)
            if child:IsA("Tool") then
                ammoNextScanAt = 0
                ammoRemoteCacheAt = -100
            end
        end)
    end

    local function ammoWatchBackpack()
        local backpack = me:FindFirstChildOfClass("Backpack")
        if backpack then ammoWatchContainer(backpack) end
    end

    ammoWatchContainer(me.Character)
    ammoWatchBackpack()

    connect(me.ChildAdded, function(child)
        if child:IsA("Backpack") then ammoWatchContainer(child) end
    end)

    connect(me.CharacterAdded, function(character)
        ammoWatchContainer(character)
        ammoNextScanAt = 0
        ammoRemoteCacheAt = -100
    end)

    connect(RunService.Heartbeat, function(dt)
        if destroyed or not ammoAlive or not ammoState.enabled then return end

        local ok, err = pcall(ammoStep, dt)
        if not ok then issue("municao", err) end
    end)

    controller.StopAmmo = function()
        ammoAlive = false
        ammoState.enabled = false
        ammoHookActive = false
    end

    Outros:AddSection({Name = "MUNICAO INFINITA"})

    Outros:AddParagraph(
        "Como funciona",
        "Ao ativar, o painel explora a arma equipada, a mochila e os eventos do jogo em busca de contadores de municao (valores e atributos) e de eventos de recarga e disparo. Ele mantem o pente e a reserva cheios, aprende o evento de recarga quando voce recarrega ou quando a municao sobe, dispara esse evento automaticamente, simula a tecla de recarga e reescreve argumentos de municao nos disparos. O botao Preencher municao agora forca o pente e a reserva aos valores calculados na hora. Use o botao de scan para ver o que foi encontrado."
    )

    Outros:AddToggle({
        Name = "Municao infinita",
        Default = false,
        Callback = function(v)
            ammoState.enabled = v

            if v then
                if not ammoAlive then return end

                ammoInstallHook()
                ammoScanRemotes(true)
                ammoScanRegistry()
                ammoNextScanAt = os.clock() + 0.5

                if ready then notify(ammoSummaryLine()) end
            else
                ammoHookActive = false
            end
        end
    })

    Outros:AddToggle({
        Name = "Manter municao cheia",
        Default = true,
        Callback = function(v)
            ammoState.keepFull = v
        end
    })

    Outros:AddToggle({
        Name = "Reserva infinita",
        Default = true,
        Callback = function(v)
            ammoState.infiniteReserve = v
        end
    })

    Outros:AddToggle({
        Name = "Auto recarregar",
        Default = true,
        Callback = function(v)
            ammoState.autoReload = v
        end
    })

    Outros:AddToggle({
        Name = "Simular tecla de recarga",
        Default = true,
        Callback = function(v)
            ammoState.simulateKey = v
        end
    })

    Outros:AddToggle({
        Name = "Reescrever argumentos de tiro",
        Default = true,
        Callback = function(v)
            ammoState.rewriteArgs = v
        end
    })

    Outros:AddSlider({
        Name = "Intervalo do auto reload",
        Min = 100,
        Max = 3000,
        Default = 500,
        Increment = 100,
        ValueName = "ms",
        Callback = function(v)
            ammoState.reloadInterval = v / 1000
        end
    })

    Outros:AddBind({
        Name = "Tecla de recarga",
        Default = "R",
        Callback = function()
            if destroyed or not ammoAlive or not ammoState.enabled then return end

            ammoLastReloadIntent = os.clock()
            ammoLearnReloadFromLog(ammoLastReloadIntent, 0.45)
            ammoDoReload(true)
        end
    })

    if LKZ_IS_MOBILE then
        Outros:AddButton({
            Name = "Recarregar arma agora (mobile)",
            Callback = function()
                if destroyed or not ammoAlive or not ammoState.enabled then return end

                ammoLastReloadIntent = os.clock()
                ammoLearnReloadFromLog(ammoLastReloadIntent, 0.45)
                ammoDoReload(true)
            end
        })
    end

    Outros:AddButton({
        Name = "Preencher municao agora",
        Callback = function()
            if destroyed or not ammoAlive then return end

            if not ammoState.enabled then
                notify("Ative a Municao infinita antes de preencher.")
                return
            end

            local filled, checked = ammoForceFill()
            ammoNextScanAt = os.clock() + 1.5
            notify("Preenchimento forcado: " .. tostring(filled) .. " de " .. tostring(checked) .. " campo(s) ajustado(s). " .. ammoSummaryLine())
        end
    })

    Outros:AddButton({
        Name = "Escanear arma equipada",
        Callback = function()
            if destroyed or not ammoAlive then return end

            ammoScanRemotes(true)
            ammoScanRegistry()
            ammoNextScanAt = os.clock() + 1.5
            notify(ammoSummaryLine())
        end
    })

    local Settings = Window:MakeTab({
        Name = "Configuracoes",
        Icon = "rbxassetid://4483345998",
        PremiumOnly = false
    })

    Settings:AddParagraph(
        "Plataforma detectada: " .. LKZ_DEVICE_LABEL,
        LKZ_IS_MOBILE
            and "Toque detectado: o painel adaptou a interface e os controles para celular/tablet. Use o orbe LKZ animado para abrir ou ocultar o painel; o X apenas oculta a janela e mantem tudo ativo. Aimbot: atire e a mira gruda no alvo sozinha, sem botao de mira. Fly e Ghost: joystick virtual, SUBIR/DESCER, TURBO e arraste a tela para girar a camera no Ghost. Para encerrar tudo, use Encerrar painel."
            or "Mouse e teclado detectados: o painel usa o perfil PC. O atalho da janela pode ser alterado em Aparencia (padrao: Insert). Clique no atalho e pressione uma tecla ou botao do mouse. Esc limpa. Para o botao esquerdo, clique outra vez no mesmo atalho. O X apenas oculta a janela; use Insert para reabrir."
    )

    if LKZ_IS_MOBILE then
        Settings:AddParagraph(
            "Atalhos de teclado",
            "As linhas de atalho mostram apenas o equivalente de toque. Teclas continuam funcionando se voce conectar um teclado fisico, mas nao sao necessarias no celular. Arraste listas e paginas com o dedo; botoes e barras aceitam toque."
        )
    end

    Settings:AddParagraph(
        "Busca e histórico",
        "Busque uma opção no topo e clique no resultado para ir até ela. Desfazer recupera os últimos 30 ajustes desta sessão. Arrastar uma barra conta como um ajuste."
    )

    Settings:AddSection({Name = "ATUALIZACAO DO PAINEL"})

    Settings:AddParagraph(
        "Versao instalada: " .. LKZ_BUILD_VERSION,
        "Use Atualizar painel agora para consultar a versao mais recente no GitHub. O painel valida o numero da versao e o codigo antes de reiniciar. Se ja estiver atualizado, nenhuma funcao sera reiniciada."
    )

    Settings:AddButton({
        Name = "Atualizar painel agora",
        Callback = function()
            if type(lkzManualUpdate) == "function" then
                lkzManualUpdate()
            else
                notify("O atualizador ainda esta inicializando. Tente novamente em instantes.")
            end
        end
    })

    Settings:AddSection({Name = "PERFIL DE CONTROLE (SOMENTE PAINEL)"})

    local controlProfile = LKZ_IS_MOBILE and "Celular" or "PC"

    local function chooseControlProfile(value)
        controlProfile = value

        notify(
            "Perfil de controle do painel: " .. value ..
            ". Isso nao altera nem oculta a plataforma informada pelo Roblox ao jogo."
        )
    end

    Settings:AddParagraph(
        "Simular dispositivo",
        "Escolha um perfil de referência para organizar seus controles. PC, Console, Celular e Secreto são apenas perfis locais do painel; não falsificam o tipo de dispositivo, não mudam a telemetria do Roblox e não garantem compatibilidade de entrada."
    )

    Settings:AddButton({
        Name = "Perfil: PC",
        Callback = function()
            chooseControlProfile("PC")
        end
    })

    Settings:AddButton({
        Name = "Perfil: Console",
        Callback = function()
            chooseControlProfile("Console")
        end
    })

    Settings:AddButton({
        Name = "Perfil: Celular",
        Callback = function()
            chooseControlProfile("Celular")
        end
    })

    Settings:AddButton({
        Name = "Perfil: Secreto (somente local)",
        Callback = function()
            chooseControlProfile("Secreto")
        end
    })

    Settings:AddButton({
        Name = "Encerrar painel",
        Callback = controller.Destroy
    })

    connect(Players.PlayerAdded, track)
    connect(Players.PlayerRemoving, untrack)

    connect(RunService.RenderStepped, function(dt)
        if destroyed or not ready then return end

        local camera = Workspace.CurrentCamera

        sampleFrame(dt)

        if EspEnabled then
            local ok, err = pcall(updateUniversalESP)
            if not ok then issue("ESP universal", err) end
        end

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
        if aimInput:Matches(input) then
            resetAim()
        end
    end)

    connect(UIS.WindowFocusReleased, function()
        if not LKZ_IS_MOBILE then
            hasFocus = false
        end
        resetAim()
    end)

    connect(UIS.WindowFocused, function()
        hasFocus = true
    end)

    connect(me.CharacterRemoving, function()
        resetAim()

        lock.character, lock.camera = nil, nil
        sight.FilterDescendantsInstances = {}
    end)

    OrionLib:Init()
    ready = true

    lightControl.refresh()
end

local initialized, initError = pcall(startPanel)

if not initialized then
    controller.Destroy()
    error("[LKZ 4.0][inicializacao] " .. tostring(initError),0)
end

-- Uma falha de registro da camera nao pode interromper a criacao das abas ou dos atalhos.
local function cameraStep(dt)
    if destroyed or not ready then return end

    local ok, err = pcall(aimFrame,dt,aimInput)

    if not ok then
        resetAim()
        issue("camera",err)
    end
end

local bound, reason = pcall(function()
    RunService:BindToRenderStep(
        aimStepName,
        Enum.RenderPriority.Camera.Value + 1,
        cameraStep
    )
end)

aimBound = bound

if not bound then
    issue("camera", "Usando RenderStepped. " .. tostring(reason))
    connect(RunService.RenderStepped,cameraStep)
end

if OrionLib.StartOpening then
    local ok,err=pcall(OrionLib.StartOpening)
    if not ok then issue("abertura",err) end
end

print("[LKZ 4.0] Painel pronto.")

if dirty then
    saveNow()
end

task.delay(1, retryProfile)

-- Tenta novamente quando uma gravacao anterior falhou ou ficou pendente.
task.spawn(function()
    while not closed do
        task.wait(.5)
        if dirty and ready then
            local ok,result=pcall(saveNow,true)
            if not ok then
                issue("autosave",result)
                updateCache()
            end
        else
            retryProfile()
        end
    end
end)


-- ============================================================
-- LKZ AUTO UPDATER V2
-- Consulta version.txt com cache-buster único a cada 0,75 segundo.
-- O pn.lua só é baixado quando há uma versão semântica mais nova.
-- ============================================================

local lkzUpdateBusy = false
local lkzManualUpdateQueued = false
local lkzLastMirrorCheck = 0

local function lkzTrim(value)
    return tostring(value or ""):gsub("^%s+",""):gsub("%s+$","")
end

local function lkzValidVersion(value)
    return type(value)=="string"
        and #value<=32
        and value:match("^%d+%.%d+%.%d+$")~=nil
end

local function lkzHttpGet(url)
    -- GUID novo em cada leitura impede que o executor reutilize version.txt antigo.
    local nonce=HttpService:GenerateGUID(false)
    local separator=url:find("?",1,true) and "&" or "?"
    local requestUrl=url..separator.."lkz_nocache="..nonce.."&lkz_time="..tostring(os.time())

    local requestFunction=nil
    if type(env.request)=="function" then
        requestFunction=env.request
    elseif type(env.http_request)=="function" then
        requestFunction=env.http_request
    elseif type(env.syn)=="table" and type(env.syn.request)=="function" then
        requestFunction=env.syn.request
    elseif type(env.fluxus)=="table" and type(env.fluxus.request)=="function" then
        requestFunction=env.fluxus.request
    end

    if requestFunction then
        local requestOK,response=pcall(requestFunction,{
            Url=requestUrl,
            Method="GET",
            Headers={
                ["Cache-Control"]="no-cache, no-store, max-age=0, must-revalidate",
                ["Pragma"]="no-cache",
                ["Expires"]="0"
            }
        })

        if requestOK then
            if type(response)=="table" and type(response.Body)=="string"
                and response.Body~="" then
                local statusCode=tonumber(response.StatusCode)
                if not statusCode or (statusCode>=200 and statusCode<300) then
                    return response.Body
                end
            elseif type(response)=="string" and response~="" then
                return response
            end
        end
    end

    local ok,result=pcall(function()
        return game:HttpGet(requestUrl)
    end)

    if not ok or type(result)~="string" or result=="" then
        return nil
    end

    return result
end

local function lkzVersionIsNewer(candidate,current)
    local function parts(value)
        local a,b,c=value:match("^(%d+)%.(%d+)%.(%d+)$")
        return {tonumber(a),tonumber(b),tonumber(c)}
    end

    local a,b=parts(candidate),parts(current)
    if not a[1] or not b[1] then return false end

    for i=1,3 do
        if a[i]~=b[i] then
            return a[i]>b[i]
        end
    end

    return false
end

local function lkzSetUpdateStatus(statusName, version)
    LKZ_UPDATE_UI(statusName,version)
end

local function lkzCheckForUpdate(manual)
    if closed or env.LKZ_AutoUpdaterSession~=LKZ_UPDATE_SESSION then
        return
    end

    if lkzUpdateBusy then
        if manual then
            lkzManualUpdateQueued=true
            lkzSetUpdateStatus("VERIFICANDO",LKZ_BUILD_VERSION)
            notify("A verificacao atual termina primeiro; sua solicitacao manual ficou na fila.")
        end
        return
    end

    lkzUpdateBusy=true

    local ok, err=pcall(function()
        local versionRaw=lkzHttpGet(LKZ_VERSION_URL)
        local latestVersion=lkzTrim(versionRaw)
        local scriptURL=LKZ_SCRIPT_URL

        -- Confere a segunda origem periodicamente para contornar cache antigo da primeira.
        if manual or not lkzValidVersion(latestVersion)
            or not lkzVersionIsNewer(latestVersion,LKZ_BUILD_VERSION)
            and os.clock()-lkzLastMirrorCheck>=2 then
            lkzLastMirrorCheck=os.clock()
            local mirrorRaw=lkzHttpGet(LKZ_ALT_VERSION_URL)
            local mirrorVersion=lkzTrim(mirrorRaw)

            if lkzValidVersion(mirrorVersion)
                and (not lkzValidVersion(latestVersion)
                    or lkzVersionIsNewer(mirrorVersion,latestVersion)) then
                latestVersion=mirrorVersion
                scriptURL=LKZ_ALT_SCRIPT_URL
            end
        end

        if not lkzValidVersion(latestVersion) then
            lkzSetUpdateStatus("SEM CONEXÃO",LKZ_BUILD_VERSION)
            issue("atualizador","version.txt vazio ou fora do formato X.Y.Z.")
            return
        end

        if not lkzVersionIsNewer(latestVersion,LKZ_BUILD_VERSION) then
            lkzSetUpdateStatus("ATUALIZADO",LKZ_BUILD_VERSION)
            if manual then
                notify("Seu LKZ ja esta na ultima versao disponivel: "..latestVersion..".")
            end
            return
        end

        -- A versão remota é exibida enquanto a nova publicação é preparada.
        lkzSetUpdateStatus("ATUALIZANDO",latestVersion)

        -- Só baixa o arquivo completo quando o identificador mudou.
        local source=lkzHttpGet(scriptURL)

        if not source or #source>600000 then
            lkzSetUpdateStatus("FALHA NA ATUALIZAÇÃO",latestVersion)
            issue("atualizador","Download do pn.lua falhou ou excedeu o limite de tamanho.")
            return
        end

        if not source:find("-- LKZ Painel PC",1,true) then
            lkzSetUpdateStatus("FALHA NA ATUALIZAÇÃO",latestVersion)
            issue("atualizador","O arquivo baixado não parece ser o pn.lua do LKZ.")
            return
        end

        -- Evita reiniciar com version.txt publicado antes do pn.lua correspondente.
        local candidateVersion=source:match('local%s+LKZ_BUILD_VERSION%s*=%s*"([^"]+)"')

        if candidateVersion~=latestVersion then
            local fallbackScriptURL=scriptURL==LKZ_SCRIPT_URL and LKZ_ALT_SCRIPT_URL or LKZ_SCRIPT_URL
            local fallbackSource=lkzHttpGet(fallbackScriptURL)
            local fallbackVersion=type(fallbackSource)=="string"
                and fallbackSource:match('local%s+LKZ_BUILD_VERSION%s*=%s*"([^"]+)"')
                or nil

            if fallbackVersion==latestVersion then
                source=fallbackSource
                candidateVersion=fallbackVersion
            end
        end

        if candidateVersion~=latestVersion then
            lkzSetUpdateStatus("PUBLICAÇÃO PENDENTE",latestVersion)
            issue("atualizador","version.txt mudou, mas o pn.lua ainda não contém a mesma versão.")
            return
        end

        if type(loadstring)~="function" then
            lkzSetUpdateStatus("FALHA NA ATUALIZAÇÃO",latestVersion)
            issue("atualizador","Este executor não disponibilizou loadstring.")
            return
        end

        local compileOK, compiled=pcall(loadstring,source)

        if not compileOK or type(compiled)~="function" then
            lkzSetUpdateStatus("FALHA NA ATUALIZAÇÃO",latestVersion)
            issue("atualizador","Falha ao compilar a nova versão: "..tostring(compiled))
            return
        end

        local notice=LKZ_SHOW_UPDATE_NOTICE(latestVersion)

        if notice and notice.SetMessage then
            notice:SetMessage("Download validado. Reiniciando o painel...")
        end

        task.wait(.12)

        if closed or env.LKZ_AutoUpdaterSession~=LKZ_UPDATE_SESSION then
            if notice and notice.Destroy then notice:Destroy() end
            return
        end

        -- O novo script assume a sessão e chama Destroy() na instância anterior.
        local runOK, runError=pcall(compiled)

        if not runOK then
            lkzSetUpdateStatus("FALHA NA ATUALIZAÇÃO",latestVersion)
            issue("atualizador","A nova versão não iniciou: "..tostring(runError))

            if notice and notice.SetMessage then
                notice:SetMessage("Falha ao iniciar. O painel antigo pode precisar ser executado novamente.")
            end

            return
        end

        -- Se o script compilado não assumiu a sessão, não escondemos a falha.
        if env.LKZ_AutoUpdaterSession==LKZ_UPDATE_SESSION and not closed then
            lkzSetUpdateStatus("FALHA NA ATUALIZAÇÃO",latestVersion)

            if notice and notice.SetMessage then
                notice:SetMessage("A nova versão não assumiu o painel. Execute novamente o LKZ.")
            end
        end
    end)

    lkzUpdateBusy=false

    if not ok then
        lkzSetUpdateStatus("SEM CONEXÃO",LKZ_BUILD_VERSION)
        issue("atualizador",err)
        if manual then
            notify("Nao foi possivel consultar o GitHub. Confira sua conexao e tente novamente.")
        end
    end

    local runQueuedManual=lkzManualUpdateQueued
    lkzManualUpdateQueued=false
    if runQueuedManual and not closed and env.LKZ_AutoUpdaterSession==LKZ_UPDATE_SESSION then
        task.defer(function()
            lkzCheckForUpdate(true)
        end)
    end
end

lkzManualUpdate=function()
    if closed then return end
    if lkzUpdateBusy then
        lkzManualUpdateQueued=true
        notify("Atualizacao solicitada. Vou iniciar assim que a verificacao atual terminar.")
        return
    end

    notify("Consultando a ultima versao do LKZ...")
    lkzCheckForUpdate(true)
end

-- A primeira checagem ocorre logo que o painel termina de montar; depois monitora a cada 0,5 s.
local LKZ_UPDATE_INTERVAL = .5
task.spawn(function()
    task.wait(.01)

    while not closed and env.LKZ_AutoUpdaterSession==LKZ_UPDATE_SESSION do
        local started=os.clock()

        if not lkzUpdateBusy then
            lkzCheckForUpdate()
        end

        local remaining=math.max(.25,LKZ_UPDATE_INTERVAL-(os.clock()-started))
        task.wait(remaining)
    end
end)
