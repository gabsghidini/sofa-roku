sub init()
    m.name = m.top.findNode("name")
    m.meta = m.top.findNode("meta")
    m.soft = m.top.findNode("soft")
    m.hot = m.top.findNode("hot")
end sub

sub onContent()
    c = m.top.itemContent
    if c = invalid then return
    m.name.text = c.title
    m.meta.text = c.description
end sub

sub onFocus()
    if m.top.itemHasFocus
        m.hot.visible = true
        m.soft.visible = false
        m.name.color = "0x1A1830FF"
        m.meta.color = "0x55526EFF"
    else
        m.hot.visible = false
        m.soft.visible = true
        m.name.color = "0xFFFFFFFF"
        m.meta.color = "0xAAAAAAFF"
    end if
end sub
