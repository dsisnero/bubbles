require "../spec_helper"

describe Bubbles::Internal::Duration do
  # Expected strings are Go's `time.Duration.String()` for the same values.
  it "TestDurationString" do
    {
                       0_i64 => "0s",
                       1_i64 => "1ns",
                     999_i64 => "999ns",
                   1_000_i64 => "1µs",
                   1_500_i64 => "1.5µs",
                 999_999_i64 => "999.999µs",
               1_000_000_i64 => "1ms",
               1_500_000_i64 => "1.5ms",
               1_234_567_i64 => "1.234567ms",
             999_999_999_i64 => "999.999999ms",
           1_000_000_000_i64 => "1s",
           1_500_000_000_i64 => "1.5s",
          61_000_000_000_i64 => "1m1s",
          90_000_000_000_i64 => "1m30s",
       3_600_000_000_000_i64 => "1h0m0s",
       3_661_000_000_000_i64 => "1h1m1s",
      86_400_000_000_000_i64 => "24h0m0s",
           1_000_000_001_i64 => "1.000000001s",
          -1_500_000_000_i64 => "-1.5s",
                      -1_i64 => "-1ns",
            -999_999_999_i64 => "-999.999999ms",
    }.each do |ns, want|
      Bubbles::Internal::Duration.format(Time::Span.new(nanoseconds: ns)).should eq(want)
    end
  end
end
