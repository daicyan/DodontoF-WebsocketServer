require_relative 'src_ruby/config'
$isModRuby = true
require_relative 'DodontoFServer'
server = DodontoFServer.new(SaveDirInfo.new, {})
puts server.getResponse
