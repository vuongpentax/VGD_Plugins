# encoding: UTF-8
require 'json'
require 'socket'

# Archicad giả: nghe đúng kiểu lệnh JSON của Archicad ở một cổng trong máy, có hoặc không có Tapir. Trả lời theo dạng ghi trong tài liệu của Graphisoft và Tapir.
class ArchicadGia
  PNG = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='.unpack1('m').freeze

  attr_reader :log, :walls, :undo
  attr_accessor :path, :tapir, :team, :window, :busy, :older, :chunked

  def initialize(port, path, tapir: '3.2.0')
    @path, @tapir, @walls, @log, @undo, @window = path, tapir, {}, [], 0, 'FloorPlan'
    @server = TCPServer.new('127.0.0.1', port)
    @thread = Thread.new do
      loop do
        socket = @server.accept
        begin
          serve(socket)
        rescue StandardError => e
          warn "Archicad giả lỗi: #{e.class} #{e.message} #{e.backtrace.first}"
        ensure
          socket.close
        end
      end
    end
  end

  def close
    @thread.kill
    @server.close
  end

  private

  def serve(socket)
    size = 0
    while (line = socket.gets) && line != "\r\n"
      size = line[/\Acontent-length: (\d+)/i, 1].to_i if line =~ /\Acontent-length/i
    end
    return unless size.positive?

    body = JSON.generate(answer(JSON.parse(socket.read(size).force_encoding('UTF-8')))).b
    if @chunked
      socket.write("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n")
      body.scan(/.{1,37}/mn) { |piece| socket.write("#{piece.bytesize.to_s(16)}\r\n".b + piece + "\r\n".b) }
      socket.write("0\r\n\r\n")
    else
      socket.write("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: #{body.bytesize}\r\n\r\n".b + body)
    end
  end

  def answer(message)
    name, params = message.values_at('command', 'parameters')
    return failed(4001, 'Ongoing user input') if @busy && name != 'API.IsAlive'

    case name
    when 'API.IsAlive' then good('isAlive' => true)
    when 'API.GetProductInfo' then good('version' => 27, 'buildNumber' => 5003, 'languageCode' => 'INT')
    when 'API.IsAddOnCommandAvailable' then good('available' => !@tapir.nil?)
    when 'API.GetPublisherSetNames' then good('publisherSetNames' => ['Bản vẽ A3'])
    when 'API.ExecuteAddOnCommand'
      which = params['addOnCommandId']
      return failed(4009, 'The add-on command is not found') unless @tapir && which['commandNamespace'] == 'TapirCommand'

      @log << [which['commandName'], params['addOnCommandParameters']]
      @undo += 1 if which['commandName'] =~ /\A(?:Create|Delete|Execute)/
      good('addOnCommandResponse' => tapir_run(which['commandName'], params['addOnCommandParameters']))
    else failed(4002, "Unknown command #{name}")
    end
  end

  def good(result)
    { 'succeeded' => true, 'result' => result }
  end

  def failed(code, words)
    { 'succeeded' => false, 'error' => { 'code' => code, 'message' => words } }
  end

  def error(words)
    { 'error' => { 'code' => -2_130_313_112, 'message' => words } }
  end

  def tapir_run(name, given)
    case name
    when 'GetAddOnVersion' then { 'version' => @tapir }
    when 'GetProjectInfo'
      return { 'isUntitled' => true, 'isTeamwork' => false } unless @path

      { 'isUntitled' => false, 'isTeamwork' => @team == true, 'projectLocation' => @path, 'projectPath' => @path, 'projectName' => File.basename(@path, '.pln') }
    when 'GetStories' then { 'firstStory' => 0, 'lastStory' => 1, 'actStory' => 0, 'skipNullFloor' => false, 'stories' => [{ 'index' => 0, 'floorId' => 1, 'level' => 0, 'name' => 'Trệt' }, { 'index' => 1, 'floorId' => 2, 'level' => 3.6, 'name' => 'Lầu 1' }] }
    when 'GetModelSummary' then { 'elementCount' => @walls.size, 'byType' => [{ 'elementType' => 'Wall', 'count' => @walls.size }], 'byStory' => [], 'byLayer' => [], 'byRenovationStatus' => [] }
    when 'GetSelectedElements', 'GetAllElements' then { 'elements' => @walls.keys.map { |guid| { 'elementId' => { 'guid' => guid } } } }
    when 'GetCurrentWindowType' then { 'currentWindowType' => @window }
    when 'ZoomToElements' then { 'success' => true }
    when 'CreateWalls'
      made = given['wallsData'].map do |wall|
        guid = format('W-%03d', @walls.size + 1)
        @walls[guid] = wall
        { 'elementId' => { 'guid' => guid } }
      end
      { 'elements' => made }
    when 'CreateDoors'
      owner = given['doorsData'][0]['ownerWallId']['guid']
      return error("No wall #{owner}") unless @walls.key?(owner)

      @walls[owner]['door'] = given['doorsData'][0]
      { 'elements' => [{ 'elementId' => { 'guid' => 'D-001' } }] }
    when 'DeleteElements' then { 'executionResults' => given['elements'].map { |one| @walls.delete(one['elementId']['guid']) ? { 'success' => true } : { 'success' => false, 'error' => { 'code' => 1, 'message' => 'Not found' } } } }
    when 'ExecuteCommands' then batch(given['commands'])
    when 'SaveProject'
      @path = given['projectPath'].tr('\\', '/') if given['projectPath']
      File.write(@path, "pln #{@walls.size}")
      { 'success' => true }
    when 'SaveProjectAsArchive' then written(given['archiveFilePath'], 'pla')
    when 'IFCFileOperation' then written(given['ifcFilePath'], 'ifc')
    when 'SaveCurrentWindowAsImage' then written(given['imageFilePath'], PNG)
    when 'PublishPublisherSet'
      File.write(File.join(given['outputPath'].tr('\\', '/'), 'A-01.pdf'), 'pdf')
      {}
    else error("Unknown #{name}")
    end
  end

  def written(path, content)
    File.binwrite(path.tr('\\', '/'), content)
    { 'success' => true }
  end

  def batch(commands)
    before = Marshal.load(Marshal.dump(@walls))
    done = []
    commands.each_with_index do |one, i|
      given = JSON.parse(JSON.generate(one['parameters']).gsub(/\{"resultOf":\{"commandIndex":(\d+),"path":"elements\[(\d+)\]\.elementId"\}\}/) { JSON.generate(done[$1.to_i]['response']['elements'][$2.to_i]['elementId']) })
      said = tapir_run(one['command'], given)
      if said['error']
        @walls = before
        return { 'success' => false, 'results' => done, 'failure' => { 'commandIndex' => i, 'command' => one['command'], 'message' => said['error']['message'] }, 'rolledBack' => true }
      end
      done << { 'command' => one['command'], 'response' => said }
    end
    { 'success' => true, 'results' => done, 'rolledBack' => false }
  end
end
