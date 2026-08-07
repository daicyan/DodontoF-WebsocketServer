# frozen_string_literal: true
require_relative './src_ruby/config'   # 既存設定を読み込む
require_relative './DodontoFServer'    # コアロジック
require_relative './src_ruby/dodontof/session_store'

run lambda { |env|
  req = Rack::Request.new(env)

  # ---- 2. cgiParams 風データの作成 ----
  cgi_params = if req.post? && req.media_type == 'application/x-msgpack'
                 # バイナリ本文 → MessagePack を解析
                 body = req.body.read
                 DodontoFServer.getMessagePackFromData(body)
               else
                 req.params
               end

  # ---- 3. 本体ロジック呼び出し ----
  server = DodontoFServer.new(SaveDirInfo.new, cgi_params)
  response_body = server.getResponse   # JSON 文字列を取得

  # ---- 4. Rack のレスポンスを組み立て ----
  headers = { 'Content-Type' => 'application/json' }
  [200, headers, [response_body]]
}
