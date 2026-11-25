require "./spec_helper"

describe Bubbles::Spinner do
  it "TestSpinnerNew" do
    s = Bubbles::Spinner.new
    s.spinner.fps.should eq(Bubbles::Spinner::Line.fps)
    s.spinner.frames.should eq(Bubbles::Spinner::Line.frames)
  end

  # Go: TestSpinnerNew/WithSpinner
  it "TestSpinnerNew with spinner" do
    custom = Bubbles::Spinner::Spinner.new(["a", "b", "c", "d"], 16.nanoseconds)
    s = Bubbles::Spinner.new(Bubbles::Spinner.with_spinner(custom))
    s.spinner.fps.should eq(custom.fps)
    s.spinner.frames.should eq(custom.frames)
  end

  # Go: TestSpinnerNew/<built-ins>. The expected frames and frame intervals are
  # upstream's table: intervals are `time.Second / N` truncated to whole
  # nanoseconds, so they are not round milliseconds.
  it "TestSpinnerNew built-ins" do
    expected = {
      Bubbles::Spinner::Line      => {["|", "/", "-", "\\"], 100_000_000_i64},
      Bubbles::Spinner::Dot       => {["⣾ ", "⣽ ", "⣻ ", "⢿ ", "⡿ ", "⣟ ", "⣯ ", "⣷ "], 100_000_000_i64},
      Bubbles::Spinner::MiniDot   => {["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"], 83_333_333_i64},
      Bubbles::Spinner::Jump      => {["⢄", "⢂", "⢁", "⡁", "⡈", "⡐", "⡠"], 100_000_000_i64},
      Bubbles::Spinner::Pulse     => {["█", "▓", "▒", "░"], 125_000_000_i64},
      Bubbles::Spinner::Points    => {["∙∙∙", "●∙∙", "∙●∙", "∙∙●"], 142_857_142_i64},
      Bubbles::Spinner::Globe     => {["🌍", "🌎", "🌏"], 250_000_000_i64},
      Bubbles::Spinner::Moon      => {["🌑", "🌒", "🌓", "🌔", "🌕", "🌖", "🌗", "🌘"], 125_000_000_i64},
      Bubbles::Spinner::Monkey    => {["🙈", "🙉", "🙊"], 333_333_333_i64},
      Bubbles::Spinner::Meter     => {["▱▱▱", "▰▱▱", "▰▰▱", "▰▰▰", "▰▰▱", "▰▱▱", "▱▱▱"], 142_857_142_i64},
      Bubbles::Spinner::Hamburger => {["☱", "☲", "☴", "☲"], 333_333_333_i64},
      Bubbles::Spinner::Ellipsis  => {["", ".", "..", "..."], 333_333_333_i64},
    }

    expected.each do |spinner, (frames, ns)|
      got = Bubbles::Spinner.new(Bubbles::Spinner.with_spinner(spinner)).spinner
      got.frames.should eq(frames)
      got.fps.total_nanoseconds.should eq(ns)
    end
  end
end
