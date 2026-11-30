' Pede os primeiros bytes de uma URL. Devolve o codigo HTTP (200/206 = dados chegando)
' ou 0 se estourar o tempo. O pedido tambem faz o stremio-service comecar a baixar o arquivo.
function httpProbe(url as string, timeoutMs as integer) as integer
    http = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    http.SetMessagePort(port)
    http.SetUrl(url)
    http.AddHeader("Range", "bytes=0-262143")
    if not http.AsyncGetToString() then return 0
    msg = wait(timeoutMs, port)
    if type(msg) <> "roUrlEvent"
        http.AsyncCancel()
        return 0
    end if
    return msg.GetResponseCode()
end function

' Requisicao HTTP sincrona (usar so dentro de Task). Devolve JSON como assoc.
' Arrays viram { list: [...] }. Falhas viram { error: "..." }.
function httpJson(url as string, body as string, timeoutMs as integer) as object
    http = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    http.SetMessagePort(port)
    http.SetCertificatesFile("common:/certs/ca-bundle.crt")
    http.InitClientCertificates()
    http.EnableEncodings(true)
    http.RetainBodyOnError(true)
    http.SetUrl(url)

    if body <> ""
        http.AddHeader("Content-Type", "application/json")
        sent = http.AsyncPostFromString(body)
    else
        sent = http.AsyncGetToString()
    end if
    if not sent then return { error: "falha ao enviar requisicao" }

    msg = wait(timeoutMs, port)
    if type(msg) <> "roUrlEvent"
        http.AsyncCancel()
        return { error: "tempo esgotado" }
    end if

    code = msg.GetResponseCode()
    json = ParseJson(msg.GetString())
    if json = invalid
        raw = msg.GetString()
        print "[http] HTTP "; code; " em "; url; " resposta: "; Left(raw, 300)
        return { error: "resposta invalida (HTTP " + code.toStr() + ")", raw: Left(raw, 300) }
    end if
    if type(json) = "roArray" then return { list: json }
    ' ParseJson estoura inteiros acima de 2^31; guarda o texto pra ler numeros grandes por regex
    json._raw = msg.GetString()
    return json
end function
