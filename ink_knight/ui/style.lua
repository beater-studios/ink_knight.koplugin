-- The look of the plugin in one place (the redesign, direction B in docs/mockups/ink_knight_redesign/ of the kindle project): the grays, the strokes, the corners, the shadow of the cards and the sizes of the text, in units of a screen 600 wide, which every screen scales. Only the 16 grays the Kindle shows, far enough apart to tell on e-ink.
local Blitbuffer = require("ffi/blitbuffer")

local Style = {}

Style.BLACK = Blitbuffer.COLOR_BLACK
Style.WHITE = Blitbuffer.COLOR_WHITE
Style.DARK = Blitbuffer.Color8(0x44)
Style.MID = Blitbuffer.Color8(0x88)
Style.LIGHT = Blitbuffer.Color8(0xBB)
-- What cannot be used for now: a row of a page, a button of the board.
Style.DISABLED = Blitbuffer.Color8(0x99)
Style.PALE = Blitbuffer.Color8(0xDD)
-- The ground of the pages, under the cards; white where the test on the Kindle says the gray is not clean enough.
Style.PAPER = Blitbuffer.Color8(0xEE)

-- The marks in color, drawn only on a screen that shows color (BoardScreen.color_marks), in place of the black and the grays. Like the boards in color, of a stronger hue than on Lichess, since color e-ink washes colors out. Each keeps a shape of its own, so none is told by its color alone.
local function rgb(r, g, b)
    return Blitbuffer.ColorRGB32(r, g, b, 0xFF)
end
Style.MARKS = {
    -- The arrows and circles, by the names of the brushes of Lichess.
    brushes = { green = rgb(0x16, 0x96, 0x2C), pale_green = rgb(0x16, 0x96, 0x2C), red = rgb(0xD8, 0x1E, 0x1E), blue = rgb(0x1C, 0x5C, 0xD6), yellow = rgb(0xF0, 0x98, 0x00) },
    check = rgb(0xD8, 0x1E, 0x1E),
    -- The piece picked and the squares it can go to.
    picked = rgb(0x0E, 0x7A, 0x34),
    -- The two squares of the last move, light and dark, and the line around them.
    last_light = rgb(0xFA, 0xEE, 0x6E),
    last_dark = rgb(0xE8, 0xCC, 0x20),
    last_edge = rgb(0x8C, 0x6E, 0x00),
    star = rgb(0xFF, 0xC4, 0x00),
    judgments = { Inaccuracy = rgb(0xFF, 0xD0, 0x20), Mistake = rgb(0xF0, 0x80, 0x00), Blunder = rgb(0xD8, 0x1E, 0x1E) },
    -- The judgments light enough to need black letters.
    dark_text = { Inaccuracy = true, Mistake = true },
}

Style.BOLD = "noto/NotoSans-Bold.ttf"
Style.REGULAR = "noto/NotoSans-Regular.ttf"

-- Strokes and corners.
Style.CARD_BORDER = 2.5
Style.CARD_RADIUS = 10
Style.CARD_SHADOW = 5
Style.BUTTON_BORDER = 2.5
Style.LINE = 1

-- Heights.
Style.BAND = 64
Style.ROW = 64
Style.ROW_DETAIL = 68
Style.SECTION = 30
Style.BUTTON = 56
Style.PLATE = 52
Style.BAR = 62

-- Sizes of text.
Style.TITLE = 24
Style.ROW_TEXT = 17
Style.ROW_DETAIL_TEXT = 13
Style.SECTION_TEXT = 13
Style.BUTTON_TEXT = 18
Style.BAR_TEXT = 13

return Style
