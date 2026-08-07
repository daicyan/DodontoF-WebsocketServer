# -*- coding: utf-8 -*-
require 'bcdice'
require 'TableFileData'

module DodontoF
  class DiceAdapter
    include DodontoF::Utils

    LEGACY_GAME_TYPE_ALIASES = {
      'Chaos_Flare' => 'ChaosFlare',
      'DungeonsAndDoragons' => 'DungeonsAndDragons',
      'Elric!' => 'Elric',
      'MetallicGuadian' => 'MetallicGuardian',
      'MonotoneMusium' => 'MonotoneMuseum',
      'MonotoneMusium:Korean' => 'MonotoneMuseum:Korean',
      'NJSLYRBATTLE' => 'NjslyrBattle',
      'SMTKakuseihen' => 'ShinMegamiTenseiKakuseihen',
      'TORG' => 'Torg',
      'TORG1.5' => 'Torg1.5',
      'Tunnels_&_Trolls' => 'TunnelsAndTrolls',
    }

    def initialize(dir, prefix)
      @logger = DodontoF::Logger.instance
      @dir = dir
      @diceBotTablePrefix = prefix
    end

    def rollDice(params)
      message = params['message']
      gameType = params['gameType']
      isNeedResult = params['isNeedResult']

      @logger.debug(message, 'rollDice message')
      @logger.debug(gameType, 'rollDice gameType')

      gameType = resolveGameType(gameType)

      result, isSecret, randResults = executeRoll(message, gameType, isNeedResult)

      result.gsub!(/＞/, '→')
      result.sub!(/\r?\n?\Z/m, '')

      @logger.debug(result, 'rollDice result')
      @logger.debug(randResults, 'rollDice randResults')

      return result, isSecret, randResults
    end

    def resolveGameType(gameType)
      return 'DiceBot' if gameType.nil? || gameType.empty?
      LEGACY_GAME_TYPE_ALIASES.fetch(gameType, gameType)
    end

    def executeRoll(message, gameType, isNeedResult)
      tableData = loadTableData
      if tableData
        dice, title, table, secret = tableData.getTableData(message, gameType)
        if table && !table.empty?
          return executeTableRoll(dice, title, table, secret, isNeedResult)
        end
      end

      executeDiceRoll(message, gameType, isNeedResult)
    end

    def executeDiceRoll(message, gameType, isNeedResult)
      gameSystem = BCDice.dynamic_load(gameType) rescue BCDice::GameSystem::DiceBot

      message = preprocessRangeNotation(message)

      instance = gameSystem.new(message)
      result = instance.eval()

      text = result.text || ''
      return text, false, nil if text.empty?

      displayGameType = gameType.gsub(/:.+$/, '')
      formattedResult = "#{displayGameType} #{text}"

      randResults = isNeedResult ? result.rands : nil

      return formattedResult, result.secret?, randResults
    end

    def preprocessRangeNotation(message)
      message.gsub(/\[(\d+)\.\.\.(\d+)\]/) { |m| "[#{$1.to_i}+...#{$2.to_i}]" }
    end

    def executeTableRoll(dice, title, table, secret, isNeedResult)
      value, diceText = rollTableDice(dice)
      return '', false, nil if value.nil?

      key, message = table.find { |i| i.first === value }
      return '', false, nil if message.nil?

      message = rollTableMessageDiceText(message)

      output = "#{title}(#{value}[#{diceText}]) ＞ #{message}"

      randResults = isNeedResult ? [] : nil

      return output, secret, randResults
    end

    def rollTableDice(dice)
      if /(\d+)D(\d+)/i === dice
        diceCount = $1.to_i
        diceType = $2.to_i
        values = rollDiceValues(diceCount, diceType)
        return nil if values.empty?
        total = values.sum
        diceText = values.join(',')
        return total, diceText
      end

      string, secret, count, swapMarker = getD66Infos(dice)
      unless string.nil?
        value = getD66ValueByMarker(swapMarker)
        diceText = (value / 10).to_s + "," + (value % 10).to_s
        return value, diceText
      end

      nil
    end

    def rollDiceValues(count, sides)
      randomizer = BCDice::Randomizer.new
      (1..count).map { randomizer.roll(sides) }
    end

    def getD66Infos(dice)
      if /D66/i === dice
        swapMarker = 'N'
        if /D66N/i === dice
          swapMarker = 'N'
        elsif /D66S/i === dice
          swapMarker = 'S'
        end
        return dice, false, 2, swapMarker
      end
      nil
    end

    def getD66ValueByMarker(swapMarker)
      randomizer = BCDice::Randomizer.new
      d1 = randomizer.roll(6)
      d2 = randomizer.roll(6)
      case swapMarker
      when 'S'
        d1, d2 = [d1, d2].sort
        d1 * 10 + d2
      else
        d1 * 10 + d2
      end
    end

    def rollTableMessageDiceText(text)
      text.gsub(/(\d+)D(\d+)/) do
        diceCount = $1
        diceMax = $2
        randomizer = BCDice::Randomizer.new
        value = (1..diceCount.to_i).map { randomizer.roll(diceMax.to_i) }.sum
        "#{$1}D#{$2}(=>#{value})"
      end
    end

    def loadTableData
      isLoadCommonTable = false
      tableFileData = TableFileData.new(isLoadCommonTable)
      tableFileData.setDir(@dir, @diceBotTablePrefix)
      tableFileData
    end

    def getGameCommandInfos
      require 'TableFileData'

      tableFileData = TableFileData.new
      tableFileData.setDir(@dir, @diceBotTablePrefix)
      infos = tableFileData.getGameCommandInfos
      return infos
    end

    def getBotTableInfosFromDir
      @logger.debug(@dir, 'getBotTableInfosFromDir dir')

      require 'TableFileData'

      isLoadCommonTable = false
      tableFileData = TableFileData.new(isLoadCommonTable)
      tableFileData.setDir(@dir, @diceBotTablePrefix)
      tableInfos = tableFileData.getAllTableInfo

      @logger.debug(tableInfos, "getBotTableInfosFromDir tableInfos")
      tableInfos.sort! { |a, b| a["command"].to_i <=> b["command"].to_i }

      @logger.debug(tableInfos, 'getBotTableInfosFromDir result tableInfos')

      return tableInfos
    end

    def addBotTableMain(params)
      @logger.debug("addBotTableMain Begin")

      DodontoF::Utils.makeDir(@dir)

      require 'TableFileData'

      resultText = 'OK'
      begin
        creator = TableFileCreator.new(@dir, @diceBotTablePrefix, params)
        creator.execute
      rescue Exception => e
        @logger.exception(e)
        resultText = getLanguageKey(e.to_s)
      end

      @logger.debug(resultText, "addBotTableMain End resultText")

      return resultText
    end

    def changeBotTableMain(params)
      @logger.debug("changeBotTableMain Begin")

      require 'TableFileData'

      resultText = 'OK'
      begin
        creator = TableFileEditer.new(@dir, @diceBotTablePrefix, params)
        creator.execute
      rescue Exception => e
        @logger.exception(e)
        resultText = getLanguageKey(e.to_s)
      end

      @logger.debug(resultText, "changeBotTableMain End resultText")

      return resultText
    end

    def removeBotTableMain(params)
      @logger.debug("removeBotTableMain Begin")

      command = params["command"]

      require 'TableFileData'

      isLoadCommonTable = false
      tableFileData = TableFileData.new(isLoadCommonTable)
      tableFileData.setDir(@dir, @diceBotTablePrefix)
      tableInfos = tableFileData.getAllTableInfo

      tableInfo = tableInfos.find { |i| i["command"] == command }
      @logger.debug(tableInfo, "tableInfo")
      return if tableInfo.nil?

      fileName = tableInfo["fileName"]
      @logger.debug(fileName, "fileName")
      return if fileName.nil?

      @logger.debug("isFile exist?")
      return unless File.exist?(fileName)

      begin
        File.delete(fileName)
      rescue Exception => e
        @logger.exception(e)
      end

      @logger.debug("removeBotTableMain End")
    end

    private :loadTableData, :executeRoll, :executeDiceRoll, :executeTableRoll,
            :rollTableDice, :rollDiceValues, :getD66Infos, :getD66ValueByMarker,
            :rollTableMessageDiceText, :preprocessRangeNotation
  end
end
