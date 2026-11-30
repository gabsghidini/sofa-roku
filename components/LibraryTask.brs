' Grava o ponto onde o usuario parou na biblioteca da conta Stremio (collection "libraryItem").
'
' O JSON e montado e alterado como TEXTO: FormatJson do BrightScript minusculiza chaves
' (timeOffset viraria timeoffset) e quebraria a biblioteca nos outros aparelhos.
' Item que ja existe: le o texto original e troca so os campos de progresso.
' Item novo: monta o texto completo no formato do Stremio.
sub init()
    m.top.functionName = "run"
end sub

sub run()
    i = m.top.input
    q = chr(34)
    api = "https://api.strem.io/api/"
    now = CreateObject("roDateTime").ToISOString()
    auth = q + "authKey" + q + ":" + FormatJson(i.authKey) + "," + q + "collection" + q + ":" + q + "libraryItem" + q

    getBody = "{" + auth + "," + q + "ids" + q + ":[" + FormatJson(i.id) + "]," + q + "all" + q + ":false}"
    resp = httpJson(api + "datastoreGet", getBody, 20000)
    if resp.error <> invalid
        m.top.result = { error: "ler biblioteca: " + resp.error }
        return
    end if

    item = existingItem(resp._raw)
    if item <> ""
        if i.remove = true
            item = patch(item, "removed", "true", "bool")
        else
            item = patchProgress(item, i, now)
        end if
    else
        if i.remove = true
            m.top.result = { ok: true, note: "item nao existe, nada a remover" }
            return
        end if
        item = newItem(i, now)
    end if

    putBody = "{" + auth + "," + q + "changes" + q + ":[" + item + "]}"
    r = httpJson(api + "datastorePut", putBody, 20000)
    if r.error <> invalid
        m.top.result = { error: "gravar biblioteca: " + r.error, item: item }
        return
    end if
    m.top.result = { ok: true, item: item, response: Left(r._raw, 200) }
end sub

' Extrai o primeiro objeto de "result":[ {...} ] como texto, ou "" se a lista vier vazia.
function existingItem(raw as dynamic) as string
    if raw = invalid then return ""
    r = CreateObject("roRegex", chr(34) + "result" + chr(34) + ":\s*\[\s*(\{.*\})\s*\]", "s").Match(raw)
    if r.count() > 1 then return r[1]
    return ""
end function

' Troca o valor de uma chave ja existente no texto JSON (numero, string, booleano ou null).
function patch(json as string, key as string, value as string, kind as string) as string
    q = chr(34)
    valuePattern = "(null|-?[0-9.eE+]+)"
    replacement = value
    if kind = "str"
        valuePattern = "(null|" + q + "[^" + q + "]*" + q + ")"
        replacement = FormatJson(value)
    else if kind = "bool"
        valuePattern = "(null|true|false)"
    end if
    rx = CreateObject("roRegex", q + key + q + ":" + valuePattern, "")
    if not rx.IsMatch(json) then return json
    return rx.Replace(json, q + key + q + ":" + replacement)
end function

function patchProgress(item as string, i as object, now as string) as string
    item = patch(item, "removed", "false", "bool")
    item = patch(item, "temp", "false", "bool")
    item = patch(item, "_mtime", now, "str")
    item = patch(item, "lastWatched", now, "str")
    item = patch(item, "timeOffset", i.offsetMs.toStr(), "num")
    item = patch(item, "duration", i.durationMs.toStr(), "num")
    if i.videoId <> invalid and i.videoId <> "" then item = patch(item, "video_id", i.videoId, "str")
    if i.durationMs > 0 and i.offsetMs * 10 >= i.durationMs * 9 then item = patch(item, "flaggedWatched", "1", "num")
    return item
end function

function newItem(i as object, now as string) as string
    q = chr(34)
    poster = "null"
    if i.poster <> invalid and i.poster <> "" then poster = FormatJson(i.poster)
    videoId = FormatJson(i.id)
    if i.videoId <> invalid and i.videoId <> "" then videoId = FormatJson(i.videoId)
    flagged = "0"
    if i.durationMs > 0 and i.offsetMs * 10 >= i.durationMs * 9 then flagged = "1"

    s = "{" + q + "_id" + q + ":" + FormatJson(i.id)
    s = s + "," + q + "name" + q + ":" + FormatJson(i.name)
    s = s + "," + q + "type" + q + ":" + FormatJson(i.type)
    s = s + "," + q + "poster" + q + ":" + poster
    s = s + "," + q + "posterShape" + q + ":" + q + "poster" + q
    s = s + "," + q + "removed" + q + ":false," + q + "temp" + q + ":false"
    s = s + "," + q + "_ctime" + q + ":" + q + now + q + "," + q + "_mtime" + q + ":" + q + now + q
    s = s + "," + q + "state" + q + ":{"
    s = s + q + "lastWatched" + q + ":" + q + now + q
    s = s + "," + q + "timeWatched" + q + ":" + i.offsetMs.toStr()
    s = s + "," + q + "timeOffset" + q + ":" + i.offsetMs.toStr()
    s = s + "," + q + "overallTimeWatched" + q + ":" + i.offsetMs.toStr()
    s = s + "," + q + "timesWatched" + q + ":0"
    s = s + "," + q + "flaggedWatched" + q + ":" + flagged
    s = s + "," + q + "duration" + q + ":" + i.durationMs.toStr()
    s = s + "," + q + "video_id" + q + ":" + videoId
    s = s + "," + q + "watched" + q + ":null," + q + "noNotif" + q + ":false}"
    s = s + "," + q + "behaviorHints" + q + ":{" + q + "defaultVideoId" + q + ":null," + q + "featuredVideoId" + q + ":null," + q + "hasScheduledVideos" + q + ":false}}"
    return s
end function
