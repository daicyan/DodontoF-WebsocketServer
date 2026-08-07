#!/usr/bin/env ruby
# WebSocket wrapper for DodontoFServer.rb
# Usage: ruby websocket_wrapper.rb [HOST] [PORT]
#   HOST defaults to localhost (IPv4 & IPv6 loop‑back). Use 0.0.0.0 or :: to bind all interfaces.
#   PORT defaults to 8080. Provide -h or --help for this message.
# The server operates on standard input/output; we bypass CGI header handling.

require 'eventmachine'
require 'em-websocket'
require 'json'
require 'base64'

# Ensure configuration is loaded; override ModRuby flag to suppress CGI headers if ever used.
require_relative './src_ruby/config'
$isModRuby = true

# Load the main server code (which defines DodontoFServer, SaveDirInfo, etc.)
require_relative './DodontoFServer'
require_relative './src_ruby/dodontof/session_store'

# ------------------------------------------------------------
# Command‑line argument handling (OptionParser)
# ------------------------------------------------------------
require 'optparse'
require 'time'  # for Time#iso8601

options = {
  bind: 'localhost',
  port: 8080,
  debug: false
}

parser = OptionParser.new do |opts|
  opts.banner = "Usage: ruby #{__FILE__} [options]"

  opts.on('--bind ADDRESS', String, 'Bind address (default: localhost)') do |addr|
    options[:bind] = addr
  end

  opts.on('--port PORT', Integer, 'Port number (default: 8080)') do |p|
    options[:port] = p
  end

  opts.on('--debug', 'Enable request/response logging with timestamps') do
    options[:debug] = true
  end

  opts.on('-h', '--help', 'Show this help') do
    puts opts
    exit
  end
end

begin
  parser.parse!
rescue OptionParser::InvalidOption, OptionParser::MissingArgument => e
  STDERR.puts e.message
  STDERR.puts parser
  exit 1
end

unless options[:port].between?(1, 65_535)
  warn "Error: PORT must be an integer between 1 and 65535."
  exit 1
end

host = options[:bind]
port = options[:port]

EM.run do
  begin
    EM::WebSocket.start(host: host, port: port) do |ws|
      ws.onopen do
        # Extract session cookie (e.g., session_id) and store it for the API side
        if ws.env && ws.env['HTTP_COOKIE']
          cookies = ws.env['HTTP_COOKIE'].split(';').map { |c| c.strip.split('=', 2) }.to_h
          session_id = cookies['session_id']
          DodontoF::SessionStore.set(session_id, true) if session_id && !session_id.empty?
        end
        ws.send({type: 'info', message: 'DodontoF WebSocket connected'}.to_json)
      end

       ws.onmessage do |msg|
         begin
           # Debug: log raw request if enabled
           if options[:debug]
             STDERR.puts "[#{Time.now.iso8601}] REQ: #{msg.inspect}"
           end

           # Parse incoming data (MessagePack or JSON) into a hash of parameters
           params = if msg.is_a?(String) && msg.encoding == Encoding::BINARY
                      # Assume MessagePack binary payload
                      DodontoFServer.getMessagePackFromData(msg)
                    else
                      # Fallback to JSON for easier testing
                      JSON.parse(msg)
                    end
 
           # Create a server instance for this request
           server = DodontoFServer.new(SaveDirInfo.new, params)
           response = server.getResponse # JSON string

           # Debug: log response if enabled
           if options[:debug]
             STDERR.puts "[#{Time.now.iso8601}] RES: #{response}"
           end

           ws.send(response)
         rescue => e
           ws.send({error: e.message}.to_json)
         end
       end

      ws.onclose { }
      ws.onerror { |e| puts "WebSocket error: #{e.message}" }
    end
  rescue => e
    STDERR.puts "Failed to bind to #{host}:#{port} – #{e.message}"
    exit 1
  end
end
