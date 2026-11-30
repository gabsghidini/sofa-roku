sub init()
    m.name = m.top.findNode("name")
    m.meta = m.top.findNode("meta")
end sub

sub onContent()
    c = m.top.itemContent
    if c = invalid then return
    m.name.text = c.title
    m.meta.text = c.description
end sub

sub onFocus()
    if m.top.itemHasFocus
        m.name.color = "0x111111FF"
        m.meta.color = "0x444444FF"
    else
        m.name.color = "0xFFFFFFFF"
        m.meta.color = "0xAAAAAAFF"
    end if
end sub
