# frozen_string_literal: true

max_threads = ENV.fetch('RAILS_MAX_THREADS') { 8 }
min_threads = ENV.fetch('RAILS_MIN_THREADS') { 2 }
threads min_threads, max_threads

port        = ENV.fetch('PORT') { 8080 }
bind "tcp://0.0.0.0:#{port}"

environment ENV.fetch('RACK_ENV') { 'development' }

# 必要に応じてワーカー数を増やすとプロセス間でメモリが分離するため、
# SessionStore がプロセスローカルで動作する現在は 0（シングル）で OK。
# workers ENV.fetch('WEB_CONCURRENCY') { 2 }

# Preload app すると fork 前にコードがロードされる。SessionStore が
# プロセスごとに独立するので、シングルワーカーであれば問題なし。
# preload_app!
