// Prefer the direct glyph only when it matches the installed font's Rex ligature.
ObjC.import('AppKit');
ObjC.import('CoreText');

function metrics(font, value) {
  const text = $.NSMutableAttributedString.alloc.init;
  const range = $.NSMakeRange(0, value.length);
  text.replaceCharactersInRangeWithString($.NSMakeRange(0, 0), value);
  text.addAttributeValueRange($.NSFontAttributeName, font, range);
  text.addAttributeValueRange($.NSLigatureAttributeName, $(1), range);
  const line = $.CTLineCreateWithAttributedString(text);
  if (Number($.CTLineGetGlyphCount(line)) !== 1) return null;

  const { origin, size } = $.CTLineGetBoundsWithOptions(line, $.kCTLineBoundsUseGlyphPathBounds);
  if (size.width <= 0 || origin.x + size.width > 13) return null;
  return JSON.stringify([origin.x, origin.y, size.width, size.height]);
}

function compactGlyph() {
  const font = $.NSFont.fontWithNameSize('sketchybar-app-font', 13);
  if (!font || font.isNil()) return '';
  const ligature = metrics(font, ':rex:');
  const candidate = '\uec4b';
  return ligature && ligature === metrics(font, candidate) ? candidate : '';
}

compactGlyph();
