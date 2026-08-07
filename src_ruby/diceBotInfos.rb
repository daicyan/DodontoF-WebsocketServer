# -*- coding: utf-8 -*-

require 'dodontof/logger'
require 'bcdice'

class DiceBotInfos
  NONE_DICE_BOT_INFO = {
    'name' => 'ダイスボット(指定無し)',
    'gameType' => 'DiceBot',
    'prefixs' => [],
    'info' => "ゲーム固有の判定がある場合はこの場所に記載されます。\n"
  }

  BASE_DICE_BOT_INFO = {
    'name' => 'BaseDiceBot',
    'gameType' => 'BaseDiceBot',
    'prefixs' => [
      '\d+D\d*',
      '\d+B\d+',
      '\d+R\d+',
      '\d+U\d+',
      'C(',
      '\([\d\+\-\*\/]+\)',
      '\d+U\d+',
      '(\d+|\[\d+\.\.\.\d+\])D(\d+|\[\d+\.\.\.\d+\])',
      '\d+[\+\-\*\/]',
      'D66',
      'make',
      'choice\['
    ],
    'info' => <<INFO_MESSAGE_TEXT
【ダイスボット】チャットにダイス用の文字を入力するとダイスロールが可能
入力例）２ｄ６＋１　攻撃！
出力例）2d6+1　攻撃！
　　　　  diceBot: (2d6) → 7
上記のようにダイス文字の後ろに空白を入れて発言する事も可能。
以下、使用例
　3D6+1>=9 ：3d6+1で目標値9以上かの判定
　1D100<=50 ：D100で50％目標の下方ロールの例
　3U6[5] ：3d6のダイス目が5以上の場合に振り足しして合計する(上方無限)
　3B6 ：3d6のダイス目をバラバラのまま出力する（合計しない）
　10B6>=4 ：10d6を振り4以上のダイス目の個数を数える
　(8/2)D(4+6)<=(5*3)：個数・ダイス・達成値には四則演算も使用可能
　C(10-4*3/2+2)：C(計算式）で計算だけの実行も可能
　choice[a,b,c]：列挙した要素から一つを選択表示。ランダム攻撃対象決定などに
　S3d6 ： 各コマンドの先頭に「S」を付けると他人結果の見えないシークレットロール
　3d6/2 ： ダイス出目を割り算（切り捨て）。切り上げは /2U、四捨五入は /2R。
　D66 ： D66ダイス。順序はゲームに依存。D66N：そのまま、D66S：昇順。
INFO_MESSAGE_TEXT
  }

  KEY_GAME_TYPE = 'gameType'.freeze
  KEY_COMMAND = 'command'.freeze
  KEY_PREFIXS = 'prefixs'.freeze

  def self.get(orderedGameNames, showAllDiceBots)
    allSystems = BCDice.all_game_systems.reject { |gs| gs::ID == 'DiceBot' }

    nameToSystem = Hash[
      allSystems.map { |gs| [gs::ID, gs] }
    ]
    toSystem = lambda { |id| nameToSystem[id] }

    orderedEnabledDiceBots = orderedGameNames.
      map(&toSystem).
      compact

    orderedDiceBots =
      if showAllDiceBots
        disabledGameTypes = nameToSystem.keys - orderedGameNames
        orderedDisabledDiceBots = disabledGameTypes.
          sort.
          map(&toSystem)

        orderedEnabledDiceBots + orderedDisabledDiceBots
      else
        orderedEnabledDiceBots
      end

    [NONE_DICE_BOT_INFO] + orderedDiceBots.map(&method(:to_info)) + [BASE_DICE_BOT_INFO]
  end

  def self.to_info(gs)
    {
      'name' => gs::NAME,
      'gameType' => gs::ID,
      'prefixs' => gs.prefixes || [],
      'info' => gs::HELP_MESSAGE
    }
  end

  def self.withTableCommands(orderedGameNames, showAllDiceBots, commandInfos)
    diceBotInfos = self.get(orderedGameNames, showAllDiceBots)

    diceBotInfoIndexFor = Hash[
      diceBotInfos.each_with_index.map { |info, i| [info[KEY_GAME_TYPE], i] }
    ]
    allGameTypes = diceBotInfoIndexFor.keys

    commandsToAdd = commandInfos.reduce({}) { |acc, commandInfo|
      gameType = commandInfo[KEY_GAME_TYPE]
      command = commandInfo[KEY_COMMAND]

      targetGameTypes = gameType.empty? ? allGameTypes : [gameType]

      targetGameTypes.each do |targetGameType|
        acc[targetGameType] ||= []
        acc[targetGameType] << command
      end

      acc
    }

    commandsToAdd.each do |gameType, commands|
      diceBotInfoIndex = diceBotInfoIndexFor[gameType]
      next unless diceBotInfoIndex

      originalInfo = diceBotInfos[diceBotInfoIndex]
      diceBotInfos[diceBotInfoIndex] = originalInfo.merge({
        KEY_PREFIXS => originalInfo[KEY_PREFIXS] + commands
      })
    end

    diceBotInfos
  end
end
