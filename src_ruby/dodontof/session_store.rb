# frozen_string_literal: true

module DodontoF
  # Simple in‑process session store used by both the Rack API and the WebSocket wrapper.
  # It stores a flag (or any data you wish) keyed by the session cookie value.
  # This implementation is thread‑safe but not process‑safe; keep Puma to a single worker
  # or replace with a Redis store if you need multi‑process sharing.
  class SessionStore
    @store = {}
    @mutex = Mutex.new

    class << self
      def set(key, value)
        @mutex.synchronize { @store[key] = value }
      end

      def get(key)
        @mutex.synchronize { @store[key] }
      end

      def delete(key)
        @mutex.synchronize { @store.delete(key) }
      end
    end
  end
end
