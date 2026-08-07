# frozen_string_literal: true
# Minimal stub for CGI‑dependent methods that are no longer used in the Rack version.
# The original code expected a #getRawCGIValue helper – we provide a no‑op version
# that simply returns nil so the server can run without raising NoMethodError.

module DodontoF
  class DodontoFServer
    # Return nil for any key – the original CGI fallback has been removed.
    def getRawCGIValue(key)
      nil
    end
  end
end
