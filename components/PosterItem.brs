sub init()
    m.poster = m.top.findNode("poster")
    m.name = m.top.findNode("name")
end sub

sub onContent()
    c = m.top.itemContent
    if c = invalid then return
    m.poster.uri = c.HDPosterUrl
    m.name.text = c.title
end sub
