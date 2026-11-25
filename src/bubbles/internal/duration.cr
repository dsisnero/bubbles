module Bubbles
  module Internal
    # Port of Go's `time.Duration.String()`.
    #
    # The components that show a duration (timer, stopwatch) call Go's
    # `time.Duration.String`, so their output is only byte-identical when the
    # same formatting rules are used. `Time::Span#to_s` is not that format
    # (`01:30:00.000`), so the rules are ported here once instead of being
    # repeated in each component.
    #
    # Ported exactly from Go: `src/time/format.go` (`Duration.String`,
    # `fmtFrac`, `fmtInt`).
    module Duration
      extend self

      MICROSECOND =         1_000_i64
      MILLISECOND =     1_000_000_i64
      SECOND      = 1_000_000_000_i64

      # format renders the span the way Go's `time.Duration.String` does:
      # `1.5ms`, `999.999µs`, `1m1s`, `1h0m0s`, `-1.5s`, `0s`.
      def format(span : Time::Span) : String
        u = span.total_nanoseconds.to_i64
        neg = u < 0
        u = -u if neg
        return "0s" if u == 0

        sign = neg ? "-" : ""

        # Sub-second durations print with a fixed precision per unit: ns, µs
        # (3 decimals) and ms (6 decimals), trailing zeros trimmed.
        if u < SECOND
          return "#{sign}#{format_frac(u, 0)}ns" if u < MICROSECOND
          return "#{sign}#{format_frac(u, 3)}µs" if u < MILLISECOND

          return "#{sign}#{format_frac(u, 6)}ms"
        end

        seconds = u // SECOND
        parts = ["#{(seconds % 60)}#{fraction(u % SECOND, 9)}s"]

        minutes = seconds // 60
        if minutes > 0
          parts << "#{(minutes % 60)}m"
          hours = minutes // 60
          parts << "#{hours}h" if hours > 0
        end

        sign + parts.reverse.join
      end

      # format_frac splits `v` into its integer part and the `prec`-digit
      # fraction, trimming trailing zeros and dropping the decimal point when
      # the fraction is empty (Go's `fmtFrac`).
      private def format_frac(v : Int64, prec : Int32) : String
        "#{v // pow10(prec)}#{fraction(v, prec)}"
      end

      private def fraction(v : Int64, prec : Int32) : String
        return "" if prec == 0

        digits = (v % pow10(prec)).to_s.rjust(prec, '0').rstrip('0')
        digits.empty? ? "" : ".#{digits}"
      end

      private def pow10(n : Int32) : Int64
        case n
        when 0 then 1_i64
        when 1 then 10_i64
        when 2 then 100_i64
        when 3 then 1_000_i64
        when 6 then 1_000_000_i64
        when 9 then 1_000_000_000_i64
        else
          value = 1_i64
          n.times { value *= 10 }
          value
        end
      end
    end
  end
end
