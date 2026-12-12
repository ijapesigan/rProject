-- rProject: the Word copy of a manuscript (LatexWord()).
-- The environments wordplain and wordcenter become Word paragraph styles, and
-- the paragraph WORDREFERENCES becomes the place of the reference list, and
-- each div rprojectnote (a note for the co-authors: its author, then its
-- text) becomes a Word comment on the next paragraph.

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

local note_id = 0
local note_date = os.date("!%Y-%m-%dT%H:%M:%SZ")

local function comment(inlines, notes)
  local starts = pandoc.List()
  local ends = pandoc.List()
  for _, note in ipairs(notes) do
    note_id = note_id + 1
    local id = tostring(note_id)
    starts:insert(pandoc.Span(
      pandoc.Inlines(note.text),
      pandoc.Attr("", {"comment-start"},
        {{"id", id}, {"author", note.author}, {"date", note_date}})
    ))
    ends:insert(pandoc.Span({}, pandoc.Attr("", {"comment-end"}, {{"id", id}})))
  end
  local out = pandoc.Inlines({})
  out:extend(starts)
  out:extend(inlines)
  out:extend(ends)
  return out
end

local function notes_in(blocks, pending)
  local out = pandoc.List()
  for _, block in ipairs(blocks) do
    if block.t == "Div" and block.classes:includes("rprojectnote") then
      local author = "Note"
      local text = pandoc.List()
      for i, part in ipairs(block.content) do
        if i == 1 then
          author = pandoc.utils.stringify(part)
        else
          text:insert(pandoc.utils.stringify(part))
        end
      end
      pending:insert({author = author, text = table.concat(text, " ")})
    else
      if #pending > 0 and
        (block.t == "Para" or block.t == "Plain" or block.t == "Header") then
        block.content = comment(block.content, pending)
        pending = pandoc.List()
      elseif block.t == "Div" or block.t == "BlockQuote" then
        block.content, pending = notes_in(block.content, pending)
      elseif block.t == "BulletList" or block.t == "OrderedList" then
        for i, item in ipairs(block.content) do
          block.content[i], pending = notes_in(item, pending)
        end
      end
      out:insert(block)
    end
  end
  return out, pending
end

function Pandoc(doc)
  local blocks, pending = notes_in(doc.blocks, pandoc.List())
  if #pending > 0 then
    blocks:insert(pandoc.Para(comment(pandoc.Inlines({}), pending)))
  end
  doc.blocks = blocks
  return doc
end
