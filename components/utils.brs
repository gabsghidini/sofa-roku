function regRead(key as string) as string
    sec = CreateObject("roRegistrySection", "stremio")
    if sec.Exists(key) then return sec.Read(key)
    return ""
end function

sub regWrite(key as string, value as string)
    sec = CreateObject("roRegistrySection", "stremio")
    sec.Write(key, value)
    sec.Flush()
end sub

' URL base de um addon (com "/" no fim). Addons locais apontam pra 127.0.0.1,
' que no Roku e ele mesmo, entao troca pelo Mac. "|" precisa ir codificado.
function addonBase(addon as object) as string
    base = addon.transportUrl
    if serverBase() <> "" then base = base.Replace("http://127.0.0.1:11470", serverBase())
    if Right(base, 13) = "manifest.json"
        base = Left(base, Len(base) - 13)
    else if Right(base, 1) <> "/"
        base = base + "/"
    end if
    return base.Replace("|", "%7C")
end function

' O addon atende esse recurso ("stream", "subtitles"...) para esse tipo e id?
function addonSupports(manifest as object, resource as string, kind as string, id as string) as boolean
    if manifest.resources = invalid then return false
    for each r in manifest.resources
        name = invalid
        types = manifest.types
        prefixes = manifest.idPrefixes
        if type(r) = "roString"
            name = r
        else if type(r) = "roAssociativeArray"
            name = r.name
            if r.types <> invalid then types = r.types
            if r.idPrefixes <> invalid then prefixes = r.idPrefixes
        end if
        if name = resource
            if listHas(types, kind) and prefixOk(prefixes, id) then return true
        end if
    end for
    return false
end function

function listHas(arr as dynamic, value as string) as boolean
    if arr = invalid then return true
    for each x in arr
        if x = value then return true
    end for
    return false
end function

function prefixOk(arr as dynamic, id as string) as boolean
    if arr = invalid then return true
    for each p in arr
        if Left(id, Len(p)) = p then return true
    end for
    return false
end function

' Codigo de idioma (por, pt, eng...) vira nome legivel.
function langName(code as dynamic) as string
    if code = invalid then return "Desconhecido"
    names = {
        por: "Portugues", pob: "Portugues (BR)", pt: "Portugues", ptbr: "Portugues (BR)",
        eng: "English", en: "English", spa: "Espanol", es: "Espanol",
        fre: "Francais", fra: "Francais", fr: "Francais", ger: "Deutsch", deu: "Deutsch", de: "Deutsch",
        ita: "Italiano", it: "Italiano", jpn: "Japanese", ja: "Japanese", kor: "Korean", ko: "Korean",
        hin: "Hindi", hi: "Hindi", tel: "Telugu", te: "Telugu", tam: "Tamil", ta: "Tamil",
        rus: "Russian", ru: "Russian", chi: "Chinese", zho: "Chinese", zh: "Chinese",
        ara: "Arabic", ar: "Arabic", tur: "Turkish", tr: "Turkish", pol: "Polish", pl: "Polish",
        dut: "Nederlands", nld: "Nederlands", nl: "Nederlands", und: "Desconhecido"
    }
    lc = LCase(code)
    if names.DoesExist(lc) then return names[lc]
    return UCase(code)
end function

' Sinopses do catalogo vem com entidades HTML ("B&amp;B"); troca pelos caracteres.
function cleanText(s as dynamic) as string
    if s = invalid then return ""
    return s.Replace("&amp;", "&").Replace("&quot;", chr(34)).Replace("&#39;", "'").Replace("&lt;", "<").Replace("&gt;", ">").Replace("&nbsp;", " ")
end function

' ---- versao, diagnostico e preferencias ----
function appVersion() as string
    ai = CreateObject("roAppInfo")
    return ai.GetValue("major_version") + "." + ai.GetValue("minor_version") + "." + ai.GetValue("build_version")
end function

' Guarda o ultimo erro (aparece em Configuracoes, Diagnostico).
sub logError(msg as string)
    stamp = CreateObject("roDateTime").ToISOString()
    regWrite("lasterror", Left(stamp, 16) + "Z  " + Left(msg, 160))
end sub

function deviceSummary() as string
    di = CreateObject("roDeviceInfo")
    v = di.GetOSVersion()
    return di.GetModelDisplayName() + " (" + di.GetModel() + "), Roku OS " + v.major + "." + v.minor
end function

' Idiomas oferecidos nas preferencias: [codigo, nome]. "" = padrao do arquivo / desligado.
function prefLanguages() as object
    return [
        { code: "", name: "Padrao" },
        { code: "por", name: "Portugues" },
        { code: "eng", name: "English" },
        { code: "spa", name: "Espanol" },
        { code: "jpn", name: "Japanese" }
    ]
end function

function prefName(code as string) as string
    for each l in prefLanguages()
        if l.code = code then return l.name
    end for
    return "Padrao"
end function

' Proximo idioma da lista (para alternar com OK nas configuracoes).
function nextPref(code as string) as string
    langs = prefLanguages()
    for i = 0 to langs.count() - 1
        if langs[i].code = code then return langs[(i + 1) mod langs.count()].code
    next
    return ""
end function

' Faixa marcada como portugues do Brasil?
function isBrazilian(lang as dynamic) as boolean
    if lang = invalid then return false
    t = LCase(lang)
    return t = "pob" or t = "ptbr" or t = "pt-br" or t = "pt_br"
end function

' A faixa (por, pt, pob, pt-br...) corresponde ao idioma preferido?
function langMatches(trackLang as dynamic, pref as string) as boolean
    if trackLang = invalid or pref = "" then return false
    t = LCase(trackLang)
    if pref = "por" then return t = "por" or t = "pt" or t = "pob" or t = "ptbr" or t = "pt-br"
    if pref = "eng" then return t = "eng" or t = "en"
    if pref = "spa" then return t = "spa" or t = "es"
    if pref = "jpn" then return t = "jpn" or t = "ja"
    return t = pref
end function

' Le um numero inteiro grande ("downloaded":123) direto do texto JSON. 0 se nao achar.
function rawNumber(raw as dynamic, key as string) as double
    if raw = invalid then return 0#
    r = CreateObject("roRegex", chr(34) + key + chr(34) + ":(\d+)", "").Match(raw)
    if r.count() > 1 then return CDbl(Val(r[1]))
    return 0#
end function

' Endereco do stremio-service (Mac na rede local). Pode ser trocado via registro "server".
function serverBase() as string
    return regRead("server")
end function

' "192.168.0.20" vira "http://192.168.0.20:11470". Aceita http:// e porta se o usuario digitar.
function normalizeServer(text as string) as string
    s = text.Trim()
    if s = "" then return ""
    if LCase(Left(s, 7)) <> "http://" and LCase(Left(s, 8)) <> "https://" then s = "http://" + s
    while Right(s, 1) = "/"
        s = Left(s, Len(s) - 1)
    end while
    rest = s.Replace("http://", "").Replace("https://", "")
    if rest.Instr(":") < 0 then s = s + ":11470"
    return s
end function

sub regDelete(key as string)
    sec = CreateObject("roRegistrySection", "stremio")
    sec.Delete(key)
    sec.Flush()
end sub
