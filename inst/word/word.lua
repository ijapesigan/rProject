-- rProject: the Word copy of a manuscript (LatexWord()).
-- The environments wordplain and wordcenter become Word paragraph styles, and
-- the paragraph WORDREFERENCES becomes the place of the reference list.

local styles = {
  wordplain = "Word Plain",
  wordcenter = "Word Center"
}

function Div(div)
  for class, style in pairs(styles) do
    if div.classes:includes(class) then
      div.attributes["custom-style"] = style
      return div
    end
  end
end

function Para(para)
  if pandoc.utils.stringify(para) == "WORDREFERENCES" then
    return pandoc.Div({}, pandoc.Attr("refs"))
  end
end
