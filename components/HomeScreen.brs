sub init()
    m.rows = m.top.findNode("rows")
    m.loading = m.top.findNode("loading")
    m.searchBtn = m.top.findNode("searchBtn")
    m.hint = m.top.findNode("hint")
    m.tasks = []
    m.heroTasks = []
    m.metaCache = {}
    m.heroId = ""
    m.reqId = 0
    m.popular = invalid
    m.searching = false
    m.query = ""
    m.kinds = []

    sc = CreateObject("roSGNode", "ContentNode")
    n = sc.createChild("ContentNode")
    n.title = "Buscar filme ou serie..."
    m.searchBtn.content = sc

    m.heroBg = m.top.findNode("heroBg")
    m.heroTitle = m.top.findNode("heroTitle")
    m.heroMeta = m.top.findNode("heroMeta")
    m.heroDesc = m.top.findNode("heroDesc")
    m.rows.observeField("rowItemFocused", "onRowFocus")
    m.rows.observeField("rowItemSelected", "onItemSelected")
    m.searchBtn.observeField("itemSelected", "onSearchPressed")
    m.top.observeField("focusedChild", "onFocusChange")

    loadCatalogs("", "popular")
end sub

sub onUser()
    m.top.findNode("user").text = m.top.userLabel
end sub

sub onFocusChange()
    if m.top.hasFocus() and m.rows.visible then m.rows.setFocus(true)
end sub

' Depois de assistir algo, recarrega pra "Continuar assistindo" mostrar o novo progresso.
sub onRefresh()
    if not m.searching then loadCatalogs("", "popular")
end sub

' ---- catalogos (continuar assistindo, populares ou busca) ----
sub loadCatalogs(query as string, mode as string)
    m.results = {}
    m.mode = mode
    m.kinds = [
        { kind: "movie", title: "Filmes" },
        { kind: "series", title: "Series" }
    ]
    authKey = regRead("authKey")
    if mode = "popular" and authKey <> ""
        m.kinds.unshift({ kind: "library", title: "Continuar assistindo" })
    end if

    ' numero do pedido: respostas de pedidos antigos sao descartadas
    m.reqId = m.reqId + 1
    for each k in m.kinds
        t = CreateObject("roSGNode", "HttpTask")
        t.id = m.reqId.toStr() + ":" + k.kind
        if k.kind = "library"
            t.url = "https://api.strem.io/api/datastoreGet"
            t.body = FormatJson({ authKey: authKey, collection: "libraryItem", ids: [], all: true })
        else if mode = "search"
            ' roUrlTransfer nao existe na thread de UI; a propria string sabe se codificar
            t.url = "https://v3-cinemeta.strem.io/catalog/" + k.kind + "/top/search=" + query.EncodeUriComponent() + ".json"
        else
            t.url = "https://v3-cinemeta.strem.io/catalog/" + k.kind + "/top.json"
        end if
        t.observeField("result", "onCatalog")
        m.tasks.push(t)
        t.control = "RUN"
    end for
end sub

sub onCatalog(event as object)
    parts = event.getRoSGNode().id.Split(":")
    if parts[0] <> m.reqId.toStr() then return
    kind = parts[1]
    m.results[kind] = event.getData()
    if m.results.count() < m.kinds.count() then return
    buildRows()
end sub

' Itens da biblioteca com progresso (timeOffset > 0), do mais recente pro mais antigo.
function libraryItems(data as object) as object
    found = []
    if data.result = invalid or type(data.result) <> "roArray" then return found
    for each it in data.result
        if it.state <> invalid and it.removed <> true and it.temp <> true
            isShow = (it.type = "movie" or it.type = "series")
            watched = it.state.timeOffset
            if isShow and watched <> invalid and watched > 0
                stamp = ""
                if it.state.lastWatched <> invalid then stamp = it.state.lastWatched
                ' ponto de retomada: episodio (video_id) e tempo, salvo se ainda nao passou de 90%
                videoId = ""
                if it.state.video_id <> invalid then videoId = it.state.video_id
                offMs = 0
                total = it.state.duration
                if total <> invalid and total > 0 and watched < total * 0.9 then offMs = Int(watched)
                found.push({ t: stamp, id: it.type + "/" + it["_id"], name: it.name, poster: it.poster, bg: it.background, vid: videoId, offMs: offMs })
            end if
        end if
    end for
    found.SortBy("t", "r")
    return found
end function

sub buildRows()
    root = CreateObject("roSGNode", "ContentNode")
    errMsg = ""
    for each k in m.kinds
        data = m.results[k.kind]
        if k.kind = "library"
            items = libraryItems(data)
            if items.count() > 0
                row = root.createChild("ContentNode")
                row.title = k.title
                count = 0
                for each li in items
                    item = row.createChild("ContentNode")
                    ' id carrega o ponto de retomada: "tipo/imdb|episodio|milissegundos"
                    item.id = li.id
                    if li.vid <> "" then item.id = li.id + "|" + li.vid + "|" + li.offMs.toStr()
                    item.title = li.name
                    if li.poster <> invalid then item.HDPosterUrl = li.poster
                    if li.bg <> invalid and li.bg <> "" then item.HDBackgroundImageUrl = li.bg
                    item.shortDescriptionLine1 = "Continuar assistindo"
                    count = count + 1
                    if count >= 20 then exit for
                end for
            end if
        else if data.metas = invalid
            if data.error <> invalid then errMsg = data.error
        else if data.metas.count() > 0
            row = root.createChild("ContentNode")
            if m.mode = "search"
                row.title = k.title + " para """ + m.query + """"
            else
                row.title = k.title + " populares"
            end if
            count = 0
            for each meta in data.metas
                item = row.createChild("ContentNode")
                item.id = k.kind + "/" + meta.id
                item.title = meta.name
                if meta.poster <> invalid then item.HDPosterUrl = meta.poster
                if meta.background <> invalid then item.HDBackgroundImageUrl = meta.background
                if meta.description <> invalid then item.description = cleanText(meta.description)
                item.shortDescriptionLine1 = heroMeta(meta.releaseInfo, meta.imdbRating, k.kind)
                count = count + 1
                if count >= 30 then exit for
            end for
        end if
    end for

    if root.getChildCount() = 0
        m.rows.visible = false
        m.loading.visible = true
        if m.mode = "search"
            m.loading.text = "Nada encontrado para """ + m.query + """. Aperte Voltar para limpar a busca."
        else
            m.loading.text = "Erro ao carregar catalogos: " + errMsg
            logError("catalogo: " + errMsg)
        end if
        if m.top.isInFocusChain() then m.searchBtn.setFocus(true)
        return
    end if

    if m.mode = "popular" then m.popular = root
    showContent(root)
end sub

sub showContent(root as object)
    m.rows.content = root
    m.rows.jumpToRowItem = [0, 0]
    m.loading.visible = false
    m.rows.visible = true
    updateHero(0, 0)
    if m.top.isInFocusChain() then m.rows.setFocus(true)
end sub

' ---- destaque (estilo Apple TV): fundo, titulo, ano e sinopse do item em foco ----
function heroMeta(year as dynamic, rating as dynamic, kind as string) as string
    parts = []
    if kind = "series" then parts.push("Serie") else parts.push("Filme")
    if year <> invalid then parts.push(year)
    if rating <> invalid then parts.push("IMDb " + rating)
    s = ""
    for each p in parts
        if s <> "" then s = s + "   |   "
        s = s + p
    end for
    return s
end function

sub onRowFocus()
    idx = m.rows.rowItemFocused
    if idx <> invalid and idx.count() = 2 then updateHero(idx[0], idx[1])
end sub

sub updateHero(rowIdx as integer, colIdx as integer)
    if m.rows.content = invalid then return
    row = m.rows.content.getChild(rowIdx)
    if row = invalid then return
    item = row.getChild(colIdx)
    if item = invalid then return
    m.heroId = baseId(item.id)
    m.heroTitle.text = item.title
    m.heroMeta.text = item.shortDescriptionLine1
    m.heroDesc.text = item.description
    bg = item.HDBackgroundImageUrl
    if bg <> invalid and bg <> ""
        m.heroBg.uri = bg
        return
    end if
    m.heroBg.uri = ""
    ' sem fundo no item (ex: Continuar assistindo): busca no catalogo, com cache
    if item.id <> invalid and item.id <> "" then loadHeroMeta(baseId(item.id))
end sub

' "series/tt123|tt123:1:5|90000" vira "series/tt123" (sem o ponto de retomada).
function baseId(id as dynamic) as string
    if id = invalid then return ""
    return id.Split("|")[0]
end function

sub loadHeroMeta(id as string)
    if m.metaCache.DoesExist(id)
        applyHeroMeta(id, m.metaCache[id])
        return
    end if
    t = CreateObject("roSGNode", "HttpTask")
    t.id = "hero:" + id
    t.url = "https://v3-cinemeta.strem.io/meta/" + id + ".json"
    t.observeField("result", "onHeroMeta")
    m.heroTasks = [t]
    t.control = "RUN"
end sub

sub onHeroMeta(event as object)
    d = event.getData()
    if d.meta = invalid then return
    id = event.getRoSGNode().id.Replace("hero:", "")
    info = { bg: "", desc: "", line: "" }
    if d.meta.background <> invalid then info.bg = d.meta.background
    info.desc = cleanText(d.meta.description)
    info.line = heroMeta(d.meta.releaseInfo, d.meta.imdbRating, d.meta.type)
    m.metaCache[id] = info
    applyHeroMeta(id, info)
end sub

' So aplica se esse item ainda e o que esta em foco (o usuario pode ter andado).
sub applyHeroMeta(id as string, info as object)
    if m.heroId <> id then return
    m.heroBg.uri = info.bg
    if info.desc <> "" then m.heroDesc.text = info.desc
    if info.line <> "" then m.heroMeta.text = info.line
end sub

sub onItemSelected()
    idx = m.rows.rowItemSelected
    row = m.rows.content.getChild(idx[0])
    item = row.getChild(idx[1])
    m.top.selected = item.id
end sub

' ---- busca ----
sub onSearchPressed()
    d = CreateObject("roSGNode", "StandardKeyboardDialog")
    d.title = "Buscar filme ou serie"
    d.text = m.query
    d.buttons = ["Buscar", "Cancelar"]
    d.observeFieldScoped("buttonSelected", "onSearchDialog")
    m.dlg = d
    m.top.getScene().dialog = d
end sub

sub onSearchDialog()
    pressed = m.dlg.buttonSelected
    q = m.dlg.text.Trim()
    m.dlg.close = true
    if pressed <> 0 or q = "" then return
    runSearch(q)
end sub

sub runSearch(q as string)
    m.query = q
    m.searching = true
    m.rows.visible = false
    m.loading.visible = true
    m.loading.text = "Buscando """ + q + """..."
    m.hint.text = "OK: abrir     Cima: nova busca     Voltar: limpar busca"
    loadCatalogs(q, "search")
end sub

sub clearSearch()
    m.searching = false
    m.query = ""
    m.hint.text = "OK: abrir     Cima: buscar     *: configuracoes     Voltar: sair"
    if m.popular <> invalid
        m.mode = "popular"
        showContent(m.popular)
    else
        loadCatalogs("", "popular")
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "up" and m.rows.hasFocus()
        m.searchBtn.setFocus(true)
        return true
    end if
    if key = "down" and m.searchBtn.hasFocus() and m.rows.visible
        m.rows.setFocus(true)
        return true
    end if
    if key = "back" and m.searching
        clearSearch()
        return true
    end if
    return false
end function
