require "./spec_helper"

TEXT_CONTENT_LIST = "57 Precepts of narcissistic comedy character Zote from an awesome \"Hollow knight\" game (https://store.steampowered.com/app/367520/Hollow_Knight/).
Precept One: 'Always Win Your Battles'. Losing a battle earns you nothing and teaches you nothing. Win your battles, or don't engage in them at all!

Precept Two: 'Never Let Them Laugh at You'. Fools laugh at everything, even at their superiors. But beware, laughter isn't harmless! Laughter spreads like a disease, and soon everyone is laughing at you. You need to strike at the source of this perverse merriment quickly to stop it from spreading.
Precept Three: 'Always Be Rested'. Fighting and adventuring take their toll on your body. When you rest, your body strengthens and repairs itself. The longer you rest, the stronger you become.
Precept Four: 'Forget Your Past'. The past is painful, and thinking about your past can only bring you misery. Think about something else instead, such as the future, or some food.
Precept Five: 'Strength Beats Strength'. Is your opponent strong? No matter! Simply overcome their strength with even more strength, and they'll soon be defeated.
Precept Six: 'Choose Your Own Fate'. Our elders teach that our fate is chosen for us before we are even born. I disagree.
Precept Seven: 'Mourn Not the Dead'. When we die, do things get better for us or worse? There's no way to tell, so we shouldn't bother mourning. Or celebrating for that matter.
Precept Eight: 'Travel Alone'. You can rely on nobody, and nobody will always be loyal. Therefore, nobody should be your constant companion.
Precept Nine: 'Keep Your Home Tidy'. Your home is where you keep your most prized possession - yourself. Therefore, you should make an effort to keep it nice and clean.
Precept Ten: 'Keep Your Weapon Sharp'. I make sure that my weapon, 'Life Ender', is kept well-sharpened at all times. This makes it much easier to cut things.
Precept Eleven: 'Mothers Will Always Betray You'. This Precept explains itself.
Precept Twelve: 'Keep Your Cloak Dry'. If your cloak gets wet, dry it as soon as you can. Wearing wet cloaks is unpleasant, and can lead to illness.
Precept Thirteen: 'Never Be Afraid'. Fear can only hold you back. Facing your fears can be a tremendous effort. Therefore, you should just not be afraid in the first place.
Precept Fourteen: 'Respect Your Superiors'. If someone is your superior in strength or intellect or both, you need to show them your respect. Don't ignore them or laugh at them.
Precept Fifteen: 'One Foe, One Blow'. You should only use a single blow to defeat an enemy. Any more is a waste. Also, by counting your blows as you fight, you'll know how many foes you've defeated."

# Go's viewport tests live in the same package and read unexported state
# (`visibleLines`, `lines`, `longestLineWidth`, `xOffset`, `initialized`).
# Crystal specs are external, so these accessors mirror those reads instead of
# widening the model's public API.
class Bubbles::Viewport::Model
  def parity_visible_lines : Array(String)
    visible_lines
  end

  def parity_lines=(lines : Array(String))
    @lines = lines
  end

  def parity_longest_line_width=(width : Int32)
    @longest_line_width = width
  end

  def parity_x_offset=(x : Int32)
    @x_offset = x
  end

  def parity_initialized? : Bool
    @initialized
  end
end

# Mirrors Go's `regexp.Regexp.FindAllStringIndex`, which reports byte offsets.
private def byte_matches(content : String, pattern : Regex) : Array(Array(Int32))
  matches = [] of Array(Int32)
  content.scan(pattern) do |md|
    matches << [content[0...md.begin(0)].bytesize, content[0...md.end(0)].bytesize]
  end
  matches
end

# Mirrors Go's `testHighlights`: the parsed highlights must match exactly, and
# for single-line patterns the text under each range must still match.
private def test_highlights(content : String, pattern : Regex, expected : Array(Bubbles::Viewport::HighlightInfo))
  vt = Bubbles::Viewport.new(Bubbles::Viewport.with_height(100), Bubbles::Viewport.with_width(100))
  vt.set_content(content)
  vt.set_highlights(byte_matches(content, pattern))
  vt.highlights.should eq(expected)

  return if pattern.source.includes?('\n')

  expected.each do |hi|
    hi.lines.each do |line, hl|
      Ansi.cut(vt.content.lines[line], hl[0], hl[1]).should match(pattern)
    end
  end
end

private def viewport_golden(name : String) : String
  File.read(File.expand_path("../vendor/bubbles/viewport/testdata/TestSizing/#{name}.golden", __DIR__))
end

describe Bubbles::Viewport do
  # Go: TestNew/default values on create by New
  it "TestNew" do
    m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(10), Bubbles::Viewport.with_width(10))
    m.parity_initialized?.should be_true
    m.horizontal_step.should eq(Bubbles::Viewport::DEFAULT_HORIZONTAL_STEP)
    m.mouse_wheel_delta.should eq(3)
    m.mouse_wheel_enabled?.should be_true
  end

  # Go: TestSetInitialValues/default horizontalStep
  it "TestSetInitialValues" do
    # Go starts from a zero `Model{}` and calls `setInitialValues`; `New` runs
    # that same initialization, so a fresh model is the equivalent here.
    Bubbles::Viewport::Model.new.horizontal_step.should eq(Bubbles::Viewport::DEFAULT_HORIZONTAL_STEP)
  end

  # Go: TestSetHorizontalStep
  describe "TestSetHorizontalStep" do
    it "change default" do
      m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(10), Bubbles::Viewport.with_width(10))
      m.horizontal_step.should eq(Bubbles::Viewport::DEFAULT_HORIZONTAL_STEP)
      m.set_horizontal_step(8)
      m.horizontal_step.should eq(8)
    end

    it "no negative" do
      m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(10), Bubbles::Viewport.with_width(10))
      m.horizontal_step.should eq(Bubbles::Viewport::DEFAULT_HORIZONTAL_STEP)
      m.set_horizontal_step(-1)
      m.horizontal_step.should eq(0)
    end
  end

  # Go: TestMoveLeft
  describe "TestMoveLeft" do
    it "zero position" do
      m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(10), Bubbles::Viewport.with_width(10))
      m.x_offset.should eq(0)
      m.scroll_left(m.horizontal_step)
      m.x_offset.should eq(0)
    end

    it "move" do
      m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(10), Bubbles::Viewport.with_width(10))
      # Go pokes `longestLineWidth` directly so the offset is reachable.
      m.parity_longest_line_width = 100
      m.x_offset.should eq(0)
      m.parity_x_offset = Bubbles::Viewport::DEFAULT_HORIZONTAL_STEP * 2
      m.scroll_left(m.horizontal_step)
      m.x_offset.should eq(Bubbles::Viewport::DEFAULT_HORIZONTAL_STEP)
    end
  end

  # Go: TestMoveRight
  it "TestMoveRight" do
    m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(10), Bubbles::Viewport.with_width(10))
    m.set_content("Some line that is longer than width")
    m.x_offset.should eq(0)
    m.scroll_right(m.horizontal_step)
    m.x_offset.should eq(Bubbles::Viewport::DEFAULT_HORIZONTAL_STEP)
  end

  # Go: TestResetIndent
  it "TestResetIndent" do
    m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(10), Bubbles::Viewport.with_width(10))
    m.parity_x_offset = 500
    m.set_x_offset(0)
    m.x_offset.should eq(0)
  end

  # Go: TestVisibleLines
  describe "TestVisibleLines" do
    default_list = TEXT_CONTENT_LIST.split('\n')

    it "empty list" do
      m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(10), Bubbles::Viewport.with_width(10))
      m.parity_visible_lines.should be_empty
    end

    it "empty list: with indent" do
      m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(10), Bubbles::Viewport.with_width(10))
      list = m.parity_visible_lines
      m.parity_x_offset = 5
      list.should be_empty
    end

    it "list" do
      number_of_lines = 10
      m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(number_of_lines), Bubbles::Viewport.with_width(10))
      m.set_content(default_list.join('\n'))

      list = m.parity_visible_lines
      list.size.should eq(number_of_lines)

      last_item_idx = number_of_lines - 1
      # Lines are trimmed when they do not fit the viewport width.
      list[last_item_idx].should eq(default_list[last_item_idx].byte_slice(0, m.width))
    end

    it "list: with y offset" do
      number_of_lines = 10
      m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(number_of_lines), Bubbles::Viewport.with_width(10))
      m.set_content(default_list.join('\n'))
      m.set_y_offset(5)

      list = m.parity_visible_lines
      list.size.should eq(number_of_lines)
      list[0].should_not eq(default_list[0])

      last_item_idx = number_of_lines - 1
      list[last_item_idx].should eq(default_list[m.y_offset + last_item_idx].byte_slice(0, m.width))
    end

    it "list: with y offset: horizontal scroll" do
      number_of_lines = 10
      m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(number_of_lines), Bubbles::Viewport.with_width(10))
      m.parity_lines = default_list
      m.set_y_offset(7)

      list = m.parity_visible_lines
      list.size.should eq(number_of_lines)
      list[number_of_lines - 1].should eq(default_list.last)
      list[0].starts_with?("Precept").should be_true

      percept_prefix = "Precept"
      m.scroll_right(m.horizontal_step)
      list = m.parity_visible_lines
      list[0].starts_with?(percept_prefix[m.x_offset..]).should be_true
      list[number_of_lines - 1].should eq(default_list.last)

      m.scroll_left(m.horizontal_step)
      list = m.parity_visible_lines
      list[0].starts_with?(percept_prefix).should be_true
      list[number_of_lines - 1].should eq(default_list.last)
    end

    it "list: with 2 cells symbols: horizontal scroll" do
      horizontal_step = 5
      init_list = [
        "あいうえお",
        "Aあいうえお",
        "あいうえお",
        "Aあいうえお",
      ]
      number_of_lines = init_list.size

      m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(number_of_lines), Bubbles::Viewport.with_width(20))
      m.parity_lines = init_list
      # Go's dirty hack: not checking right overscroll for this case.
      m.parity_longest_line_width = 30

      list = m.parity_visible_lines
      list.size.should eq(number_of_lines)
      list[number_of_lines - 1].should eq(init_list.last)

      m.scroll_right(horizontal_step)
      list = m.parity_visible_lines
      list.each { |line| line.should eq("うえお") }

      m.scroll_left(horizontal_step)
      list = m.parity_visible_lines
      list.each_with_index { |line, i| line.should eq(init_list[i]) }

      # Scrolling left again from indent 0 changes nothing.
      m.parity_x_offset = 0
      m.scroll_left(horizontal_step)
      list = m.parity_visible_lines
      list.each_with_index { |line, i| line.should eq(init_list[i]) }
    end
  end

  # Go: TestRightOverscroll/prevent right overscroll
  it "TestRightOverscroll" do
    content = "Content is short"
    m = Bubbles::Viewport.new(Bubbles::Viewport.with_height(5), Bubbles::Viewport.with_width(content.size + 1))
    m.set_content(content)

    10.times { m.scroll_right(m.horizontal_step) }

    m.parity_visible_lines[0].should eq(content)
  end

  # Go: TestMatchesToHighlights
  describe "TestMatchesToHighlights" do
    content = "hello\nworld\n\nwith empty rows\n\nwide chars: あいうえおafter\n\n爱开源 • Charm does open source\n\nCharm热爱开源 • Charm loves open source\n"

    it "first" do
      test_highlights(content, /hello/, [
        Bubbles::Viewport::HighlightInfo.new(0, 0, {0 => {0, 5}}),
      ])
    end

    it "multiple" do
      test_highlights(content, /l/, [
        Bubbles::Viewport::HighlightInfo.new(0, 0, {0 => {2, 3}}),
        Bubbles::Viewport::HighlightInfo.new(0, 0, {0 => {3, 4}}),
        Bubbles::Viewport::HighlightInfo.new(1, 1, {1 => {3, 4}}),
        Bubbles::Viewport::HighlightInfo.new(9, 9, {9 => {22, 23}}),
      ])
    end

    it "span lines" do
      test_highlights(content, Regex.new("lo\nwo"), [
        Bubbles::Viewport::HighlightInfo.new(0, 1, {0 => {3, 6}, 1 => {0, 2}}),
      ])
    end

    it "ends with newline" do
      test_highlights(content, Regex.new("lo\n"), [
        Bubbles::Viewport::HighlightInfo.new(0, 0, {0 => {3, 6}}),
      ])
    end

    it "empty lines in the text" do
      test_highlights(content, /ith/, [
        Bubbles::Viewport::HighlightInfo.new(3, 3, {3 => {1, 4}}),
      ])
    end

    it "empty lines in the text match start of new line" do
      test_highlights(content, /with/, [
        Bubbles::Viewport::HighlightInfo.new(3, 3, {3 => {0, 4}}),
      ])
    end

    it "wide characteres" do
      test_highlights(content, /after/, [
        Bubbles::Viewport::HighlightInfo.new(5, 5, {5 => {22, 27}}),
      ])
    end

    it "wide 2" do
      test_highlights(content, /Charm/, [
        Bubbles::Viewport::HighlightInfo.new(7, 7, {7 => {9, 14}}),
        Bubbles::Viewport::HighlightInfo.new(9, 9, {9 => {0, 5}}),
        Bubbles::Viewport::HighlightInfo.new(9, 9, {9 => {16, 21}}),
      ])
    end
  end

  # Go: TestMatchesToHighlights_ANSI
  describe "TestMatchesToHighlights_ANSI" do
    it "ansi prefix on single line" do
      content = "\e[31mX\e[0m padding needle padding\n"
      test_highlights(content, /needle/, [
        Bubbles::Viewport::HighlightInfo.new(0, 0, {0 => {10, 16}}),
      ])
    end

    it "ansi styled words across lines" do
      content = "\e[1mfirst\e[0m line with \e[32mneedle\e[0m\nsecond \e[34mneedle\e[0m here\n"
      test_highlights(content, /needle/, [
        Bubbles::Viewport::HighlightInfo.new(0, 0, {0 => {16, 22}}),
        Bubbles::Viewport::HighlightInfo.new(1, 1, {1 => {7, 13}}),
      ])
    end

    it "ansi escapes before match on multiline" do
      content = "a\e[32mb\e[0mc\nneed\nle here\n"
      test_highlights(content, Regex.new("need\nle"), [
        Bubbles::Viewport::HighlightInfo.new(1, 2, {1 => {0, 5}, 2 => {0, 2}}),
      ])
    end

    it "reproducer from issue 1049" do
      ["padding padding padding needle padding padding\n",
       "\e[31mX\e[0m padding padding padding needle padding padding\n"].each do |content|
        idx = content.index("needle").not_nil!
        start = content[0...idx].bytesize
        vp = Bubbles::Viewport.new(Bubbles::Viewport.with_width(60), Bubbles::Viewport.with_height(3))
        vp.highlight_style = Lipgloss::Style.new.reverse(true)
        vp.selected_highlight_style = Lipgloss::Style.new.reverse(true)
        vp.set_content(content)
        vp.set_highlights([[start, start + "needle".bytesize]])

        vp.highlights.size.should eq(1)
        hl = vp.highlights[0].lines[0]
        Ansi.strip(Ansi.cut(vp.content.lines[0], hl[0], hl[1])).should eq("needle")
      end
    end
  end

  # Go: TestSizing — every snapshot is compared with the golden upstream ships.
  describe "TestSizing" do
    lines = TEXT_CONTENT_LIST.split('\n')

    it "view-40x100percent" do
      width = 40
      height = lines.size + 2 # +2 for border.
      vt = Bubbles::Viewport.new(Bubbles::Viewport.with_width(width), Bubbles::Viewport.with_height(height))
      vt.style = vt.style.border(Lipgloss.rounded_border)
      vt.set_content(TEXT_CONTENT_LIST)

      view = vt.view
      Lipgloss.size(view).should eq({width, height})
      view.should eq(viewport_golden("view-40x100percent"))
    end

    it "view-50x15-softwrap" do
      width = 50
      height = 15
      vt = Bubbles::Viewport.new(Bubbles::Viewport.with_width(width), Bubbles::Viewport.with_height(height))
      vt.soft_wrap = true
      vt.style = vt.style.border(Lipgloss.rounded_border)
      vt.set_content(TEXT_CONTENT_LIST)

      view = vt.view
      Lipgloss.size(view).should eq({width, height})
      view.should eq(viewport_golden("view-50x15-softwrap-at-top"))

      vt.scroll_down(1)
      vt.view.should eq(viewport_golden("view-50x15-softwrap-scrolled-plus-1"))

      vt.scroll_down(1)
      vt.view.should eq(viewport_golden("view-50x15-softwrap-scrolled-plus-2"))

      vt.goto_bottom
      vt.view.should eq(viewport_golden("view-50x15-softwrap-at-bottom"))
    end

    it "view-50x15-softwrap-gutter" do
      width = 50
      height = 15
      vt = Bubbles::Viewport.new(Bubbles::Viewport.with_width(width), Bubbles::Viewport.with_height(height))
      vt.soft_wrap = true
      vt.style = vt.style.border(Lipgloss.rounded_border)
      vt.left_gutter_func = ->(_ctx : Bubbles::Viewport::GutterContext) { "  " }
      vt.set_content(TEXT_CONTENT_LIST)

      view = vt.view
      Lipgloss.size(view).should eq({width, height})
      view.should eq(viewport_golden("view-50x15-softwrap-gutter-at-top"))

      vt.scroll_down(1)
      view = vt.view
      Lipgloss.size(view).should eq({width, height})
      view.should eq(viewport_golden("view-50x15-softwrap-gutter-scrolled-plus-1"))

      vt.scroll_down(1)
      view = vt.view
      Lipgloss.size(view).should eq({width, height})
      view.should eq(viewport_golden("view-50x15-softwrap-gutter-scrolled-plus-2"))

      vt.goto_bottom
      view = vt.view
      Lipgloss.size(view).should eq({width, height})
      view.should eq(viewport_golden("view-50x15-softwrap-gutter-at-bottom"))
    end

    it "view-40x1-softwrap" do
      width = 40 + 2 # +2 for border.
      height = 1 + 2 # +2 for border.
      vt = Bubbles::Viewport.new(Bubbles::Viewport.with_width(width), Bubbles::Viewport.with_height(height))
      vt.soft_wrap = true
      vt.style = vt.style.border(Lipgloss.rounded_border)
      vt.set_content(TEXT_CONTENT_LIST)

      view = vt.view
      Lipgloss.size(view).should eq({width, height})
      view.should eq(viewport_golden("view-40x1-softwrap"))

      vt.scroll_down(1)
      vt.view.should eq(viewport_golden("view-40x1-softwrap-scrolled-plus-1"))

      vt.scroll_down(1)
      vt.view.should eq(viewport_golden("view-40x1-softwrap-scrolled-plus-2"))

      vt.goto_bottom
      vt.view.should eq(viewport_golden("view-40x1-softwrap-at-bottom"))
    end

    it "view-50x15-content-lines" do
      content = ["57 Precepts of narcissistic comedy character Zote from an\nawesome \"Hollow knight\" game"]
      vt = Bubbles::Viewport.new(Bubbles::Viewport.with_width(50), Bubbles::Viewport.with_height(15))
      vt.set_content_lines(content)
      vt.view.should eq(viewport_golden("view-50x15-content-lines"))
    end

    it "view-0x0" do
      vt = Bubbles::Viewport.new(Bubbles::Viewport.with_width(0), Bubbles::Viewport.with_height(0))
      vt.set_content(TEXT_CONTENT_LIST)
      vt.view.should eq("")
    end

    it "view-1x0" do
      vt = Bubbles::Viewport.new(Bubbles::Viewport.with_width(1), Bubbles::Viewport.with_height(0))
      vt.set_content(TEXT_CONTENT_LIST)
      vt.view.should eq("")
    end

    it "view-0x1" do
      vt = Bubbles::Viewport.new(Bubbles::Viewport.with_width(0), Bubbles::Viewport.with_height(1))
      vt.set_content(TEXT_CONTENT_LIST)
      vt.view.should eq("")
    end
  end

  # Go: TestPageScrollWithFrame
  it "pages by the content height inside a frame" do
    lines = (0...30).map { |i| "line %02d" % i }

    {
      {0, "down"}      => 8,
      {16, "up"}       => 8,
      {0, "half_down"} => 4,
      {16, "half_up"}  => 12,
    }.each do |(start, action), want|
      vp = Bubbles::Viewport.new(
        Bubbles::Viewport.with_width(20),
        Bubbles::Viewport.with_height(10)
      )
      vp.style = Lipgloss::Style.new.border(Lipgloss.normal_border)
      vp.set_content(lines.join("\n"))
      vp.set_y_offset(start)
      case action
      when "down"      then vp.page_down
      when "up"        then vp.page_up
      when "half_down" then vp.half_page_down
      when "half_up"   then vp.half_page_up
      end
      vp.y_offset.should eq(want)
    end
  end

  # Go: TestScrollPercentWithFrame
  it "computes scroll percent against the framed maximum offset" do
    lines = (0...20).map { |i| "line %02d" % i }
    vp = Bubbles::Viewport.new(
      Bubbles::Viewport.with_width(20),
      Bubbles::Viewport.with_height(10)
    )
    vp.style = Lipgloss::Style.new.border(Lipgloss.normal_border)
    vp.set_content(lines.join("\n"))

    [{0, 0.0}, {6, 0.5}, {12, 1.0}].each do |offset, want|
      vp.set_y_offset(offset)
      vp.scroll_percent.should eq(want)
    end

    vp.set_content(lines[0...9].join("\n"))
    vp.goto_top
    vp.scroll_percent.should eq(0.0)
  end

  it "keeps highlight positions after multi-byte text" do
    content = "你好世界!\nThe artichoke here\n"
    start = content[0...content.index("artichoke")].bytesize
    highlights = Bubbles::Viewport.parse_matches(content, [[start, start + "artichoke".bytesize]])

    highlights.size.should eq(1)
    highlights[0].line_start.should eq(1)
    highlights[0].line_end.should eq(1)
    highlights[0].lines[1].should eq({4, 13})
  end

  it "keeps highlight positions after ANSI and multi-byte text" do
    content = "\e[31m你好\e[0m!\nThe artichoke here\n"
    start = content[0...content.index("artichoke")].bytesize
    highlights = Bubbles::Viewport.parse_matches(content, [[start, start + "artichoke".bytesize]])

    highlights.size.should eq(1)
    highlights[0].lines[1].should eq({4, 13})
  end
end
