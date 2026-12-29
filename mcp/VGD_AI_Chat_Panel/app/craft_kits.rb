# encoding: UTF-8

module VGD
  module AiChat
    module Craft
      # Tám app Craft còn lại (CADCraft, DeckCraft, FilmCraft, LightCraft, PhotoCraft, SoundCraft, VectorCraft, WordCraft) đi chung sáu công cụ craft_*,
      # chọn app bằng tham số app, nên bật thêm app thì danh sách công cụ gửi cho bot không dài ra.
      # Mỗi app có mấy trăm lệnh riêng. Ở đây ghi nhóm lệnh nào cho chạy (GROUPS trừ CLOSED), lệnh nào đọc file (LOADS), ghi file (MAKES);
      # lệnh khác mà nhắc tới file thì từ chối. Sáu app tự rào thêm trong thư mục đã chọn, FilmCraft và LightCraft thì không, nên chỗ này là rào duy nhất của hai app đó.
      class Kit < App
        STEPS = 200
        # Tham số trỏ tới file. Đường dẫn vẽ (path: [[x, y]...]) không phải chữ nên không dính
        FILE_KEY = /\A(?:paths?|files?|folders?|dirs?|director(?:y|ies)|destination|url|.*(?:_path|Path|_file|File|_dir|Dir|Folder|Url|URL))\z/.freeze
        # Chỗ người dùng viết chữ thì gạch chéo là bình thường
        WORDS = /text|title|caption|comment|note|description|paragraph|values|cells|categor|series|data|body|label|author|subject|keyword/i.freeze
        PATH = %r{\A\s*(?:[a-z]:[\\/]|[\\/]|~[\\/]|file:)|(?:\A|[\\/])\.\.(?:[\\/]|\z)}i.freeze
        PICTURES = %w[.png .jpg .jpeg .tif .tiff .bmp .gif .webp].freeze
        SOUNDS = %w[.wav .aif .aiff .mp3 .flac .m4a .aac .ogg].freeze
        MOVIES = %w[.mp4 .mov .mxf .mkv .avi .webm .m4v].freeze
        LOADS = {}.freeze
        MAKES = {}.freeze
        # Lệnh ghi nhiều file vào một thư mục mới
        FOLDERS = {}.freeze
        # Tham số để app chịu ghi đè. File đang có thì khung chat đã hỏi người dùng trước rồi
        OVER = {}.freeze
        # Việc có công cụ riêng bên app chứ không phải lệnh
        DIRECT = {}.freeze
        NEVER = {}.freeze
        # Cờ lúc mở app. {nha} là chỗ cài đặt riêng, để việc bot làm không đổi cài đặt và bản tự lưu của người dùng
        FLAGS = 'mcp --headless'.freeze
        # App có tự rào trong thư mục đã chọn
        ROOTS = true
        # Lưu ý riêng của app, gửi kèm kết quả tìm lệnh thay vì gửi mỗi tin nhắn
        NOTE = nil

        class << self
          # Công cụ chung, kể đúng những app đang bật
          def shared(apps)
            which = { 'type' => 'string', 'enum' => apps.map(&:id) }
            [
              Craft.tool('craft_open', 'Mở file trong thư mục đã chọn bằng một app Craft, hoặc tạo mới (bỏ trống duong_dan). Chạy ngầm, người dùng chỉ thấy khi đã lưu ra file.', ['app'],
                         app: which, duong_dan: Craft.text('Tên file hoặc đường dẫn'), tham_so: Craft.text('Khi tạo mới: object JSON, ví dụ PhotoCraft {"width":1920,"height":1080}')),
              Craft.tool('craft_look', 'Xem nội dung đang mở dạng chữ: đối tượng, lớp, trang, track, mã số để sửa.', ['app'],
                         app: which, chi_tiet: Craft.yes('Xem đầy đủ thay vì tóm tắt'), so: Craft.number('DeckCraft: slide, đếm từ 0')),
              Craft.tool('craft_view', 'Xem hình đang làm. Sửa xong thì xem lại trước khi báo xong. SoundCraft không có hình.', ['app'],
                         app: which, so: Craft.text('Slide hoặc artboard đếm từ 0, trang WordCraft đếm từ 1, số giây với FilmCraft, mã ảnh với LightCraft')),
              Craft.tool('craft_commands', 'Tìm lệnh của một app để chạy bằng craft_run, kèm tham số. Bỏ trống tim thì kể các nhóm lệnh.', ['app'],
                         app: which, tim: Craft.text('Từ tiếng Anh, ví dụ text, table, layer, trim, hoặc nhóm như slide.')),
              Craft.tool('craft_run', 'Chạy các lệnh tìm được bằng craft_commands, theo thứ tự, dừng ở lệnh lỗi đầu tiên. Sửa chỉ nằm trong bộ nhớ tới khi craft_save.', %w[app cac_lenh],
                         app: which, cac_lenh: Craft.list({ 'type' => 'object', 'properties' => { 'lenh' => Craft.text('Tên lệnh'), 'tham_so' => Craft.text('Object JSON theo params của lệnh') }, 'required' => ['lenh'] }, 'Gộp nhiều lệnh vào một lần cho nhanh')),
              Craft.tool('craft_save', 'Lưu hoặc xuất ra file trong thư mục đã chọn, loại file theo đuôi. File đang có thì khung chat hỏi người dùng, nên cứ đặt tên mới trừ khi họ bảo lưu đè.', ['app'],
                         app: which, duong_dan: Craft.text("Tên file mới. #{apps.map { |app| "#{app.label}: #{app.saves.join(' ')}" }.join('; ')}. Bỏ trống là lưu vào chính file đang mở."),
                         tham_so: Craft.text('Tuỳ chọn khi xuất, object JSON'))
            ]
          end
        end

        # Danh sách gửi cho bot do AppLinks ghép một lần cho mọi app
        def tools
          @tools ||= Kit.shared([self])
        end

        def offered
          []
        end

        def named(tool)
          tool['name']
        end

        def sample
          "craft_*, app #{id}"
        end

        def file_name
          id
        end

        # Cờ ghi thẳng chứ không dò: bản cũ không hiểu thì app thoát, không được chạy khi thiếu rào hoặc chạy vào cửa sổ người dùng đang mở
        def options
          roots = %( --automation-read-root "#{shown(Craft.folder)}" --automation-write-root "#{shown(Craft.folder)}") if self.class::ROOTS
          "#{self.class::FLAGS.sub('{nha}') { %("#{shown(File.join(Store.run_dir, id))}") }}#{roots}"
        end

        def extra
          []
        end

        def saves
          self.class::SAVES
        end

        def job(name, args)
          more = Craft.parsed(args['tham_so'])
          case name
          when 'craft_open' then args['duong_dan'].to_s.strip.empty? ? fresh(fenced(more, 'tạo mới')) : opening(Craft.reading(args['duong_dan'], self.class::OPENS))
          when 'craft_look' then looking(args['chi_tiet'] == true, args['so'])
          when 'craft_view' then viewing(args['so'].to_s.strip.empty? ? nil : args['so'].to_s.tr(',', '.').to_f)
          when 'craft_commands' then Job.new(name: self.class::LIST, args: {}, shape: ->(found) { search(found, args['tim'].to_s) })
          when 'craft_run' then run(args['cac_lenh'])
          when 'craft_save'
            return own_file if args['duong_dan'].to_s.strip.empty?

            file = Craft.writing(args['duong_dan'], saves)
            # format khác đuôi thì có app ghi ra tên file khác với tên đã xét
            raise No, 'format đi theo đuôi file, không khai riêng.' if more.key?('format') && !is_a?(Film)

            job = saving(file, File.extname(file).downcase, fenced(more, 'lưu'))
            job.edit = true
            job.writes = [file]
            job
          end
        end

        def can?(id)
          c = self.class
          return true if c::LOADS.key?(id) || c::MAKES.key?(id) || c::FOLDERS.key?(id) || c::DIRECT.key?(id)

          id.match?(/\A(?:#{c::GROUPS})\z/) && !id.match?(/\A(?:#{c::CLOSED})\z/)
        end

        private

        def fresh(_more)
          raise No, "#{label} cần mở một file có sẵn (duong_dan)."
        end

        def own_file
          tool, args, path = self.class::OWN
          raise No, 'Chưa làm gì. Cần đặt tên file (duong_dan).' unless tool

          Job.new(name: self.class::SAVE, args: {}, edit: true, own: [tool, args, path])
        end

        # Ghép nhiều lệnh vào một lần gọi của app
        def run(list)
          raise No, 'cac_lenh phải là danh sách, mỗi mục có lenh và tham_so.' unless list.is_a?(Array) && list.any? && list.all? { |one| one.is_a?(Hash) }
          raise No, "Mỗi lần tối đa #{STEPS} lệnh." if list.size > STEPS

          job = Job.new(edit: true, writes: [])
          steps = list.map { |one| step(one['lenh'].to_s.strip, Craft.parsed(one['tham_so']), job) }
          direct = self.class::DIRECT[steps.first[0]]
          raise No, "Lệnh #{steps.map(&:first).find { |name| self.class::DIRECT.key?(name) }} phải gọi riêng một lần." if steps.size > 1 && steps.any? { |name, _| self.class::DIRECT.key?(name) }

          job.name, job.args = direct ? [direct, steps.first[1]] : batch(steps)
          job
        end

        def step(id, params, job)
          c = self.class
          raise No, "Lệnh #{id} không dùng được ở đây. Tìm lệnh khác bằng craft_commands; mở, lưu file thì dùng craft_open, craft_save. Script, plugin, cài thêm, xoá file, đổi cài đặt thì người dùng tự làm trong #{label}." unless can?(id)

          params = params.dup
          taken = nil
          if (key, kinds = c::LOADS[id])
            taken = key
            params[key] = params[key].is_a?(Array) ? params[key].map { |file| Craft.reading(file, kinds) } : Craft.reading(params[key], kinds) if params[key]
          elsif (key, kinds = c::MAKES[id])
            taken = key
            job.writes |= [params[key] = Craft.writing(params[key], kinds)]
            params.merge!(c::OVER[id] || {})
          elsif (key = c::FOLDERS[id])
            taken = key
            raise No, 'Mỗi lần chỉ xuất vào một thư mục.' if job.folder

            job.folder = params[key] = Craft.new_folder(params[key])
          end
          c::NEVER[id].to_a.each { |word| raise No, "Lệnh #{id} không nhận #{word} ở đây." if params.key?(word) }
          fenced(params.reject { |name, _| name == taken }, "lệnh #{id}")
          [id, params]
        end

        # Không để đường dẫn lọt vào tham số nào khác
        def fenced(value, where, key = nil)
          case value
          when Hash then value.each { |name, inner| fenced(inner, where, name.to_s) }
          when Array then value.each { |inner| fenced(inner, where, key) }
          when String
            web = key =~ /\Aurl\z|Url\z/ && value =~ %r{\A(?:https?://|mailto:|#)}i
            named = file_key?(key) && !(loose?(key) && value !~ %r{[\\/.:]})
            raise No, "Chưa làm gì. #{where} không nhận #{key} ở đây: #{value[0, 80]}" if !value.empty? && !web && (named || (value =~ PATH && key !~ WORDS))
          end
          value
        end

        def file_key?(key)
          key =~ FILE_KEY
        end

        # dir còn là hướng (trái, phải) ở nhiều lệnh, nên chữ trơn thì cho qua
        def loose?(key)
          key == 'dir'
        end

        def batch(steps)
          [self.class::BATCH, { 'steps' => steps.map { |id, params| { 'id' => id, 'params' => params } }, 'stop_on_error' => true }]
        end

        def json(words)
          JSON.parse(words)
        end

        # Tên lệnh có chữ cần tìm xếp trước, rồi tới lệnh nhắc trong tham số
        def search(found, words)
          list = (found.is_a?(Hash) ? found['commands'] : found).to_a.select { |one| can?(one['id'].to_s) }
          direct = self.class::DIRECT.map { |id, _| { 'id' => id, 'params' => self.class::ABOUT[id] } }
          list = direct + list
          wanted = words.downcase.split
          note = { 'luu_y' => self.class::NOTE }.compact
          if wanted.empty?
            groups = list.group_by { |one| one['id'][/\A[^.]+/] }.map { |name, all| "#{name} (#{all.size})" }
            return note.merge('nhom' => groups.first(120).join(', '))
          end
          near = list.select { |one| wanted.all? { |word| "#{one['id']} #{one['label']}".downcase.include?(word) } }
          far = (list - near).select { |one| wanted.all? { |word| "#{one['id']} #{one['label']} #{one['params']}".downcase.include?(word) } }
          all = near + far
          return { 'lenh' => [], 'ghi_chu' => 'Không có lệnh nào. Thử từ khác, hoặc bỏ trống tim để xem các nhóm.' } if all.empty?

          note.merge('lenh' => all.first(15).map { |one| { 'id' => one['id'], 'params' => one['params'].to_s[0, 600] } }, 'con_nua' => all.drop(15).first(100).map { |one| one['id'] }).reject { |_, value| value.empty? }
        end
      end

      class CadKit < Kit
        LIST = 'list_commands'.freeze
        SAVE = 'save'.freeze
        OPENS = %w[.dxf .dwg].freeze
        SAVES = %w[.dwg .dxf .pdf .svg .png].freeze
        FLAGS = 'mcp --headless --config-dir {nha}'.freeze
        OWN = ['inspect_drawing', {}, ->(info) { info['path'] || info['file'] }].freeze
        # Lệnh của CADCraft không chia nhóm nên kể từng tên. Không cho: mở, lưu, đọc ghi file ngoài các lệnh kê dưới, Lisp, script, sửa xref, máy in, cài đặt của app
        KNOWN = %w[
          audit u undo redo mredo cutclip cutbase copyclip copybase pasteclip pasteblock pasteorig erase selectall ai_deselect select qselect selectsimilar isolateobjects hideobjects
          unisolateobjects zoom pan -pan regen regenall redraw view layout -vports vports ucs ucsicon line pline circle arc rectang polygon ellipse point xline ray spline donut solid text
          mtext divide measure revcloud wipeout 3dpoly helix centermark centerline mline mlstyle mledit breakline dimlinear dimaligned dimradius dimdiameter dimangular dimarc dimordinate
          dimcontinue dimbaseline qdim dim mleader leader qleader dimstyle dimoverride dimreassociate dimdisassociate dimtedit dimspace dimedit dimjogged dimjogline dimbreak diminspect
          -dimstyle mleaderedit mleaderalign mleadercollect scalelistedit objectscale aiobjectscaleadd aiobjectscaleremove annoreset annoupdate annovisible hatch -hatch gradient boundary
          region hatchedit hatchgenerateboundary hatchpick overkill block -block blockspalette attdef attedit -attedit base blocks purge battman attdisp attsync burst blockreplace
          dataextraction eattext xref xclip xclipframe bedit bsave bsaveas bclose extrim oops move copy rotate scale mirror stretch offset trim extend fillet chamfer explode break
          breakatpoint join draworder texttofront hatchtoback array arrayrect arraypolar -array arrayedit arrayclose pedit splinedit lengthen align blend reverse ncopy mocoro chspace flatten
          arraypath textedit group ungroup groupedit groups -group pickstyle grip compare compareclose layer laymcur laymch laycur layiso layuniso layfrz layoff laylck layulk layon laythw
          layerp layerstate laymrg laydel mview vpclip viewport vplayer pagesetup -pagesetup mspace pspace plotstyle plotwindow image properties chprop change matchprop color linetype
          -linetype lweight ltscale units -units thickness limits style tablestyle mleaderstyle ddptype rename dist id list area time status drawing entities shapes usage loops texts
          countlist counttable count union subtract intersect massprop ortho grid snap polar otrack dynmode lwdisplay isodraft isoplane transparencydisplay qpmode selectioncycling osnap
          dsettings getvar cal quickcalc find measuregeom radius angle volume table pastetable tabledit tolerance txt2mtxt justifytext scaletext geomconstraint gccoincident gcperpendicular
          gcparallel gctangent gchorizontal gcvertical gccollinear gcconcentric gcsmooth gcsymmetric gcequal gcfix autoconstrain constraintbar dimconstraint dcaligned dchorizontal dcvertical
          dcangular dcradius dcdiameter dclinear dcdisplay delconstraint parameters constraintsettings constraintinfer constraints
        ].freeze
        GROUPS = /(?:#{KNOWN.map { |name| Regexp.escape(name) }.join('|')})(?:\.[\w.]+)?/.freeze
        CLOSED = /zoom\.(?:realtime|dynamic)|blocks\.dynamic|layout\.saveas/.freeze
        LOADS = { 'import' => ['path', %w[.dxf .dwg .pdf]], 'pdfimport' => ['path', %w[.pdf]], 'imageattach' => ['path', PICTURES], 'insert' => ['file', %w[.dxf .dwg]], 'minsert' => ['file', %w[.dxf .dwg]],
                  'xattach' => ['path', %w[.dxf .dwg]], 'compare' => ['path', %w[.dxf .dwg]] }.freeze
        MAKES = { 'tableexport' => ['path', %w[.csv]], 'attout' => ['file', %w[.txt .csv]] }.freeze

        NOTE = 'Chữ có dấu thì tạo kiểu chữ trước bằng lệnh style {"name":"VGD","font":"Arial","current":true}, vì kiểu có sẵn vẽ chữ có dấu bị lệch nét.'.freeze

        def id; 'cadcraft'; end
        def label; 'CADCraft'; end
        def about; 'bản vẽ 2D'; end

        # App không có công cụ gộp lệnh: gửi từng lệnh một, lệnh trước xong mới gửi lệnh sau
        def start(job, method, params, session)
          steps = params['arguments']['steps'] if method == 'tools/call' && params['name'] == 'vgd'
          return super unless steps

          job.relay = { left: steps.dup, done: [] }
          super(job, method, once(job.relay[:left].shift), session)
        end

        def tick(job)
          return super unless job.relay.is_a?(Hash)

          finish = Time.now + 0.08
          loop do
            answer = super
            unless answer
              return if Time.now > finish

              sleep 0.002
              next
            end
            line = job.relay
            line[:done] << answer['content'].to_a.map { |part| part['text'] }.compact.join
            if answer['isError'] || line[:left].empty?
              said = line[:done].each_with_index.map { |words, index| "#{index + 1}. #{words[0, 1500]}" }.join("\n")
              said << "\nDừng ở lệnh #{line[:done].size}, các lệnh sau chưa chạy." if answer['isError']
              return { 'content' => [{ 'type' => 'text', 'text' => said }], 'isError' => answer['isError'] == true }
            end
            @last += 1
            job.id = @last
            say('id' => job.id, 'method' => 'tools/call', 'params' => once(line[:left].shift))
          end
        end

        private

        def once(step)
          { 'name' => 'execute', 'arguments' => { 'command' => step[0], 'params' => step[1] } }
        end

        def batch(steps)
          ['vgd', { 'steps' => steps }]
        end

        def fresh(_more)
          Job.new(name: 'new_drawing', args: { 'metric' => true }, edit: true)
        end

        def opening(file)
          Job.new(name: 'open', args: { 'path' => file })
        end

        def looking(all, _number)
          Job.new(name: 'inspect_drawing', args: all ? { 'entities' => true, 'limit' => 200 } : {})
        end

        def viewing(_number)
          Job.new(name: 'render', args: { 'background' => 'white', 'width' => 1600 })
        end

        def saving(file, kind, more)
          return batched('saveas', more.merge('path' => file, 'overwrite' => true)) if %w[.dwg .dxf].include?(kind)
          # Lệnh export ra hình thì nền đen như màn hình
          return Job.new(name: 'render', args: { 'background' => 'white', 'width' => 2000 }.merge(more).merge('path' => file)) if kind == '.png'

          batched(kind == '.pdf' ? 'exportpdf' : 'export', more.merge('path' => file))
        end

        def batched(id, params)
          name, args = batch([[id, params]])
          Job.new(name: name, args: args)
        end
      end

      class Deck < Kit
        LIST = 'list_commands'.freeze
        SAVE = 'save_presentation'.freeze
        OPENS = %w[.pptx .potx .ppsx .deckcraft].freeze
        SAVES = %w[.pptx .deckcraft .pdf .png .jpg .gif].freeze
        OWN = ['run_command', { 'command' => 'file.info', 'params' => {} }, ->(info) { info['path'] }].freeze
        GROUPS = /(?:slide|edit|section|shape|insert|chart|smartArt|picture|media|guide|arrange|selection|font|text|format|design|handout|notes|master|transition|animation|table|comment|review|document|view)\.[\w.]+|file\.(?:info|properties)/.freeze
        CLOSED = /(?:font\.(?:add|rescan)|review\.(?:addToDictionary|dictionary|compare|revisions|accept|reject|endCompare)|insert\.(?:photoAlbum|photoAlbumEdit)|shape\.setDefault|slide\.actions|media\.(?:play|pause|toggle|stop|seek)|.*[dD]ialog)/.freeze
        MEDIA = SOUNDS + MOVIES
        LOADS = { 'insert.picture' => ['path', PICTURES + %w[.svg]], 'insert.audio' => ['path', SOUNDS], 'insert.video' => ['path', MOVIES], 'picture.change' => ['path', PICTURES], 'smartArt.picture' => ['path', PICTURES],
                  'slide.reuse' => ['path', OPENS], 'slide.reuseList' => ['path', OPENS], 'design.browseTheme' => ['path', %w[.pptx .potx .thmx]], 'transition.sound' => ['path', SOUNDS] }.freeze

        NOTE = 'Slide đếm từ 0, đơn vị pt, trang 960 x 540.'.freeze

        def id; 'deckcraft'; end
        def label; 'DeckCraft'; end
        def about; 'trình chiếu'; end

        private

        def batch(steps)
          ['batch', { 'commands' => steps.map { |id, params| { 'command' => id, 'params' => params } } }]
        end

        def fresh(more)
          Job.new(name: 'new_presentation', args: more.slice('theme', 'blank'), edit: true)
        end

        def opening(file)
          Job.new(name: 'open_presentation', args: { 'path' => file })
        end

        def looking(_all, number)
          number ? Job.new(name: 'inspect_slide', args: { 'index' => number.to_i }) : Job.new(name: 'inspect_document', args: {})
        end

        def viewing(number)
          Job.new(name: 'render_slide', args: number ? { 'slide' => number.to_i } : {})
        end

        def saving(file, kind, more)
          return Job.new(name: 'save_presentation', args: { 'path' => file }) if %w[.pptx .deckcraft].include?(kind)
          # all: true thì app tự đặt tên cho từng trang rồi ghi đè không hỏi
          raise No, 'Xuất hình thì mỗi lần một slide: tham_so {"slide": số}.' if more['all']

          Job.new(name: 'export', args: more.merge('path' => file))
        end
      end

      class Film < Kit
        LIST = 'command_list'.freeze
        BATCH = 'command_batch'.freeze
        SAVE = 'command_run'.freeze
        OPENS = %w[.fcproj].freeze
        FLAGS = '--data-dir {nha} mcp'.freeze
        ROOTS = false
        SAVES = %w[.fcproj .mp4 .mov .mxf .gif .wav .mp3 .flac .m4a .png .jpg .srt .vtt].freeze
        OWN = nil
        GROUPS = /(?:file\.(?:newSequence|newSequenceFromClip|newBin|newBinFromSelection|newAdjustmentLayer|newBarsAndTone|newBlackVideo|newColorMatte|newCountingLeader|newTransparentVideo|mediaProperties|projectSettings\.general)|
                      (?:project|edit|clip|sequence|trim|mixer|markers|playhead|source|timeline|effects|captions|essentialSound|lumetri|graphics|masks|multicam|media|metadata|history|scopes|color|fonts)\.[\w.]+|
                      export\.(?:formats|queue\.list|queue\.cancel)|jobs\.(?:list|cancel))/x.freeze
        CLOSED = /(?:project\.(?:ingestSettings|viewPreset\..*|freeform\..*)|edit\.(?:editOriginal|pasteMedia)|clip\.(?:extractAudio|generateAudioWaveform)|sequence\.(?:render.*|deleteRender.*|transcribe)|mixer\.record.*|
                      essentialSound\.(?:savePreset|deletePreset)|lumetri\.(?:presets|presetThumbnails|exportCube)|graphics\.template\..*|media\.(?:linkMedia|relink|autoRelink|search|createProxies|attachProxies|reconnectFullRes|proxyPresets|makeOffline)|
                      multicam\.record.*|history\.clear|source\.closeAll)/x.freeze
        LOADS = { 'file.import' => ['paths', MOVIES + SOUNDS + PICTURES], 'file.importImageSequence' => ['path', PICTURES], 'graphics.newFromFile' => ['path', PICTURES + MOVIES], 'captions.import' => ['path', %w[.srt .vtt]],
                  'lumetri.setInputLut' => ['path', %w[.cube .3dl]], 'lumetri.setLook' => ['path', %w[.cube .3dl]], 'media.replaceFootage' => ['path', MOVIES + SOUNDS + PICTURES] }.freeze
        MAKES = { 'markers.exportCsv' => ['path', %w[.csv]], 'captions.export' => ['path', %w[.srt .vtt]], 'file.exportFcp7Xml' => ['path', %w[.xml]], 'file.exportEdl' => ['path', %w[.edl]] }.freeze
        # FilmCraft thêm đuôi khác vào tên file khi format không khớp đuôi, nên format luôn đi theo đuôi. Cái đầu là mặc định
        FORMATS = { '.mp4' => %w[h264 hevc], '.mov' => %w[prores dnxhr], '.mxf' => %w[mxf-op1a], '.gif' => %w[gif], '.wav' => %w[wav], '.mp3' => %w[mp3], '.flac' => %w[flac], '.m4a' => %w[aac] }.freeze
        # Xuất phim lâu hơn chừng này giây thì trả lời trước, phim vẫn xuất tiếp
        PATIENCE = 280

        NOTE = '1 giây là 254016000000 ticks, lệnh nào có seconds thì dùng seconds.'.freeze

        def id; 'filmcraft'; end
        def label; 'FilmCraft'; end
        def about; 'dựng phim'; end

        # Xuất phim là việc chạy nền của app: đợi xong mới trả lời, để bot khỏi báo xong khi chưa có file
        def tick(job)
          line = job.relay
          return ask_again(job, line) if line.is_a?(Hash) && job.id.nil?

          answer = super
          return unless answer

          found = JSON.parse(answer['content'].to_a.map { |part| part['text'] }.compact.join) rescue nil
          if line.nil?
            return answer unless !answer['isError'] && found.is_a?(Hash) && found['poll'] == 'jobs.list'

            job.relay = { number: found['job'], until: Time.now + PATIENCE, next: Time.now }
            job.id = nil
            return
          end
          work = found.to_a.find { |one| one.is_a?(Hash) && one['id'] == line[:number] }
          return { 'content' => [{ 'type' => 'text', 'text' => JSON.generate(work || {}) }], 'isError' => !(work && work['result']) } if work.nil? || work['finished']
          return { 'content' => [{ 'type' => 'text', 'text' => "Phim vẫn đang xuất, được #{(work['progress'].to_f * 100).round}%. Chưa có file. Nói cho người dùng biết, lát sau xem lại bằng craft_run lệnh jobs.list." }] } if Time.now > line[:until]

          job.id = nil
          nil
        end

        private

        def fresh(more)
          Job.new(name: 'command_run', args: { 'id' => 'file.newProject', 'params' => { 'name' => 'VGD' }.merge(more) }, edit: true)
        end

        def opening(file)
          Job.new(name: 'command_run', args: { 'id' => 'file.open', 'params' => { 'path' => file } })
        end

        def looking(all, _number)
          Job.new(name: all ? 'doc_inspect' : 'project_inspect', args: {})
        end

        def viewing(number)
          Job.new(name: 'render_frame', args: number ? { 'seconds' => number } : {})
        end

        def saving(file, kind, more)
          strange = more.keys & %w[captionSidecar preset settings wait]
          raise No, "Không nhận #{strange.join(', ')} khi xuất phim. Phụ đề thì lưu riêng với đuôi .srt." if strange.any?

          id = { '.fcproj' => 'file.saveAs', '.png' => 'file.exportFrame', '.jpg' => 'file.exportFrame', '.srt' => 'captions.export', '.vtt' => 'captions.export' }[kind] || 'file.exportMedia'
          if FORMATS[kind]
            raise No, "Đuôi #{kind} chỉ nhận format #{FORMATS[kind].join(', ')}." unless more['format'].nil? || FORMATS[kind].include?(more['format'])

            more = { 'format' => FORMATS[kind].first }.merge(more, 'wait' => false)
          elsif id == 'file.exportFrame'
            more = more.merge('format' => kind == '.jpg' ? 'jpeg' : 'png')
          end
          Job.new(name: 'command_run', args: { 'id' => id, 'params' => more.merge('path' => file) })
        end

        def ask_again(job, line)
          return if Time.now < line[:next]

          line[:next] = Time.now + 0.5
          @last += 1
          job.id = @last
          say('id' => job.id, 'method' => 'tools/call', 'params' => { 'name' => 'command_run', 'arguments' => { 'id' => 'jobs.list', 'params' => {} } })
          nil
        end
      end

      class Light < Kit
        LIST = 'command_list'.freeze
        BATCH = 'command_batch'.freeze
        SAVE = 'export'.freeze
        ROOTS = false
        RAWS = %w[.dng .cr2 .cr3 .nef .arw .raf .orf .rw2 .pef .srw].freeze
        OPENS = (PICTURES + RAWS + %w[.heic .avif .jxl .psd]).freeze
        SAVES = %w[.jpg .png .tif .webp .avif .psd].freeze
        OWN = nil
        # Thư viện của LightCraft ở đây là thư viện tạm, không phải của người dùng. Không cho đổi tên, dời, xoá ảnh gốc, ghi XMP, tải mô hình, lưu preset
        GROUPS = /(?:edit|develop|crop|geometry|curve|mask|spot|redeye|history|version|pointColor|beforeAfter|stack|lensBlur|label)\.[\w.]+|catalog\.(?:query|stats)|albums\.list|presets\.list|profiles\.[\w.]+|lens\.profiles|preset\.apply|
                  library\.(?:source|filter|clearFilter|sort|select|selectAll|selectBy|selectNone|next|previous|info|state|groups)|
                  photo\.(?:rate|flag|pick|reject|unflag|label|clearLabel|rotateLeft|rotateRight|flipHorizontal|flipVertical|setMeta|virtualCopy|allMetadata|vectorscope|labHistogram|waveform|inspect|copyMetadata|pasteMetadata|chooseLensProfile|analyze)|
                  print\.(?:get|set|reset|cell\.[\w.]+|layout\.[\w.]+)/x.freeze
        CLOSED = /(?:curve\.(?:savePreset|deletePreset|importPresets|exportPresets)|mask\.(?:\w*Effect\w*)|crop\.(?:customAspect|builtinAspect)\..*|label\.(?:saveSet|deleteSet|setNames)|stack\.auto)/.freeze
        MAKES = { 'export.contactSheet' => ['path', %w[.pdf .jpg .png]], 'print.exportPdf' => ['path', %w[.pdf]] }.freeze

        NOTE = 'Không ghi đè ảnh gốc, luôn xuất ra tên mới.'.freeze

        def id; 'lightcraft'; end
        def label; 'LightCraft'; end
        def about; 'chỉnh ảnh chụp'; end

        private

        # Logo in kèm và danh sách địa danh là file, nhưng tên tham số không nói ra
        def file_key?(key)
          super || %w[image dataset].include?(key)
        end

        def opening(file)
          Job.new(name: 'import', args: { 'paths' => [file], 'mode' => 'add' })
        end

        def looking(all, _number)
          Job.new(name: 'command_run', args: { 'id' => all ? 'develop.get' : 'photo.inspect', 'params' => {} })
        end

        def viewing(number)
          Job.new(name: 'render_preview', args: number ? { 'id' => number.to_i } : {})
        end

        def saving(file, _kind, more)
          strange = more.keys & %w[dir naming subfolder destinationMode addToPhotos photosAlbum preset ids]
          raise No, "Mỗi lần xuất một ảnh ra duong_dan, không nhận #{strange.join(', ')}." if strange.any?

          Job.new(name: 'export', args: more.merge('path' => file, 'conflict' => 'overwrite'))
        end
      end

      class Photo < Kit
        LIST = 'command_list'.freeze
        BATCH = 'command_batch'.freeze
        SAVE = 'doc_save'.freeze
        OPENS = (PICTURES + %w[.psd .psb .pcraft .exr .tga .heic .avif]).freeze
        SAVES = %w[.psd .png .jpg .tif .webp .pdf .pcraft].freeze
        OWN = ['doc_inspect', {}, ->(info) { info['path'] || info.dig('document', 'path') }].freeze
        GROUPS = /(?:layer|image|select|filter|type|paint|shape|path|channel|gradient|history|layerComp|count|curves|slice|view|tools|edit|brush|swatches|pattern|style|notes)\.[\w.]+|document\.(?:inspect|move|pixel|sampleColor|activate)|file\.(?:fileInfo|automate\.[\w.]+)/.freeze
        CLOSED = /(?:.*\.?presets?\..*(?:[iI]mport|[eE]xport|save|load|delete|reset|new|edit|rename|move|update|append|convert).*|edit\.(?:preferences|presets|keyboardShortcuts|menus|toolbar|customizeSaveFormats|define|purge).*|swatches\.(?:import|export|reset|add|delete|rename|move|newGroup|renameGroup|deleteGroup).*|
                      layer\.(?:quickExportAsPng|exportAs|smartObjects\.(?:exportSvg|updateSvg|editContents|saveContents)|layerStyle\.(?:contours\.(?:load|save|new|delete)|makeDefault)|generative.*|videoLayers.*)|
                      image\.(?:variables\..*|applyDataSet|detectFaces)|view\.proof.*|brush\.(?:defineFromSelection)|pattern\.(?:rename|delete))/x.freeze
        LOADS = { 'doc_place' => ['path', PICTURES + %w[.psd .pdf .svg]], 'image.adjustments.colorLookup' => ['file', %w[.cube .3dl .look]], 'layer.newAdjustmentLayer.colorLookup' => ['file', %w[.cube .3dl .look]] }.freeze
        DIRECT = { 'doc_place' => 'doc_place' }.freeze
        NEVER = { 'type.resolveMissingFonts' => %w[download] }.freeze
        ABOUT = { 'doc_place' => '{path: file ảnh trong thư mục, fit?: bool, center?: [x, y], scale?: phần trăm} chèn một file ảnh thành lớp. Gọi riêng một lần.' }.freeze

        def id; 'photocraft'; end
        def label; 'PhotoCraft'; end
        def about; 'ghép, sửa ảnh'; end

        # PhotoCraft báo lệnh hỏng trong nội dung chứ không báo lỗi
        def tick(job)
          answer = super
          answer && answer['content'].to_a.any? { |part| part['text'].to_s =~ /\A\{"completed":\d+,"failed":[1-9]/ } ? answer.merge('isError' => true) : answer
        end

        private

        # Nét vẽ cũng gọi bằng tên: path: "work"
        def loose?(key)
          key == 'path' || super
        end

        def fresh(more)
          Job.new(name: 'doc_new', args: more, edit: true)
        end

        def opening(file)
          Job.new(name: 'doc_open', args: { 'path' => file })
        end

        def looking(_all, _number)
          Job.new(name: 'doc_inspect', args: {})
        end

        def viewing(_number)
          Job.new(name: 'render_preview', args: {})
        end

        def saving(file, kind, more)
          Job.new(name: %w[.psd .pcraft].include?(kind) ? 'doc_save' : 'doc_export', args: more.merge('path' => file))
        end
      end

      class Sound < Kit
        LIST = 'list_commands'.freeze
        SAVE = 'save_session'.freeze
        OPENS = (%w[.scraft] + SOUNDS).freeze
        FLAGS = 'mcp'.freeze
        SAVES = %w[.scraft .wav .aiff .flac .mid].freeze
        OWN = ['inspect_session', { 'detail' => 'summary' }, ->(info) { info['path'] }].freeze
        # Không cho ghi âm từ micro, đổi thiết bị, nạp plugin của hãng khác
        GROUPS = /(?:edit|track|clip|event|markers|mix|automation|midi)\.\w+|session\.(?:inspect|format_time|audio_health)|audiosuite\.process|engine\.plugins|transport\.(?:locate|status|rtz|go_to_end)/.freeze
        CLOSED = /(?:track\.(?:save_preset|load_preset|set_record_to_input_only|write_midi_rtp)|event\.(?:retrospective_record|step_input|midi_rtp|input_quantize|\w*_ops_window)|mix\.(?:insert_state|record_arm|input_monitor)|edit\.play_timeline)/.freeze
        LOADS = { 'file.import_audio' => ['path', SOUNDS], 'file.import_midi' => ['path', %w[.mid .midi]], 'mix.sampler_load' => ['path', SOUNDS] }.freeze
        FOLDERS = { 'file.bounce_stems' => 'dir' }.freeze

        def id; 'soundcraft'; end
        def label; 'SoundCraft'; end
        def about; 'âm thanh'; end

        private

        def step(id, params, job)
          raise No, 'Chỉ dùng plugin có sẵn trong SoundCraft (engine.plugins).' if params['plugin'].to_s =~ /\A(?:clap|vst3|au):/i || params['instrument'].to_s =~ /\A(?:clap|vst3|au):/i

          super
        end

        def batch(steps)
          ['batch', { 'calls' => steps.map { |id, params| { 'command' => id, 'params' => params } } }]
        end

        def fresh(more)
          Job.new(name: 'new_session', args: more.slice('name', 'sample_rate'), edit: true)
        end

        def opening(file)
          File.extname(file).casecmp('.scraft').zero? ? Job.new(name: 'open_session', args: { 'path' => file }) : Job.new(name: 'import_audio', args: { 'path' => file }, edit: true)
        end

        def looking(all, _number)
          Job.new(name: 'inspect_session', args: { 'detail' => all ? 'full' : 'summary' })
        end

        def viewing(_number)
          raise No, 'SoundCraft không có hình. Xem bằng craft_look, đo độ to ở kết quả craft_save khi xuất .wav.'
        end

        def saving(file, kind, more)
          return Job.new(name: 'save_session', args: { 'path' => file, 'replace' => true }) if kind == '.scraft'
          return Job.new(name: 'execute', args: { 'command' => 'file.export_midi', 'params' => more.merge('path' => file) }) if kind == '.mid'

          Job.new(name: 'bounce_mix', args: more.merge('path' => file))
        end
      end

      class Vector < Kit
        LIST = 'command_list'.freeze
        BATCH = 'command_batch'.freeze
        SAVE = 'save_file'.freeze
        OPENS = (PICTURES + %w[.vectorcraft .svg .pdf .ai .eps .dxf .psd .emf .wmf]).freeze
        SAVES = %w[.vectorcraft .svg .pdf .ai .eps .dxf .png .jpg .webp .tif].freeze
        OWN = ['command_run', { 'id' => 'document.inspect', 'params' => { 'depth' => 0 } }, ->(info) { info['path'] }].freeze
        GROUPS = /(?:object|select|shape|path|text|type|paint|stroke|transparency|appearance|graphicStyle|swatch|gradient|layer|node|artboard|effect|threeD|charStyle|paraStyle|align|graph|guide|symbol|brush|pattern|perspective|livePaint|shapeBuilder|imageTrace|recolor|color|dimension|connector|edit|eyedropper|variable|dataset|magicWand|pathfinder|image)\.[\w.]+|
                      document\.(?:inspect|node|find|preflight|setUnits|setup|activate|fontCoverage)|links\.(?:list|info|embed|check)|command\.list|
                      addon\.(?:arrange|cleanup|color|contour|cutting|image|packaging|pathtools|pen|select|shapes|type|units)\.[\w.]+/x.freeze
        CLOSED = /(?:.*(?:[lL]ibrary|libraries).*|.*\.(?:import|export|load|loadAll|reload)|.*presets\.(?:save|delete|import|export)|object\.repeater\.geometry\.save|threeD\.bevels\.edit|stroke\.arrowheads\.(?:edit|reload)|stroke\.widthProfile\.(?:add|delete|rename|reset|move)|
                      color\.(?:loadProfile|removeProfile)|text\.(?:rescanFonts|findFontFiles|addFontFiles|spelling\..*)|edit\.(?:preferences|keyboardShortcuts|autoSpellCheck|colorSettings|clearHistory)|type\.(?:recentFont\d+|createFont)|object\.slice\..*|swatch\.resetDefaults)/x.freeze
        LOADS = { 'file.place' => ['path', PICTURES + %w[.svg .pdf .ai .eps .dxf .psd .vectorcraft]], 'variable.import' => ['path', %w[.csv .tsv .txt]], 'svgFilter.import' => ['path', %w[.svg]] }.freeze

        NOTE = 'Đơn vị pt.'.freeze

        def id; 'vectorcraft'; end
        def label; 'VectorCraft'; end
        def about; 'vẽ vector'; end

        private

        def fresh(more)
          Job.new(name: 'command_run', args: { 'id' => 'file.new', 'params' => more }, edit: true)
        end

        def opening(file)
          Job.new(name: 'open_file', args: { 'path' => file })
        end

        def looking(all, _number)
          Job.new(name: 'doc_inspect', args: all ? { 'limit' => 300 } : { 'depth' => 1 })
        end

        def viewing(number)
          Job.new(name: 'render_preview', args: number ? { 'artboard' => number.to_i } : {})
        end

        def saving(file, kind, more)
          return Job.new(name: 'save_file', args: { 'path' => file }) if kind == '.vectorcraft'
          # range với loại một trang thì app tự đặt tên rồi ghi nhiều file
          raise No, 'Loại file này mỗi lần xuất một artboard: tham_so {"artboard": số}.' if more.key?('range') && !%w[.pdf .ai].include?(kind)

          Job.new(name: 'export', args: more.merge('path' => file))
        end
      end

      class Word < Kit
        LIST = 'list_commands'.freeze
        SAVE = 'save_document'.freeze
        OPENS = %w[.docx .docm .dotx .odt .rtf .html .htm .md .txt].freeze
        SAVES = %w[.docx .pdf .odt .rtf .html .md .txt .png].freeze
        OWN = ['execute', { 'command' => 'file.info', 'params' => {} }, ->(info) { info['path'] }].freeze
        GROUPS = /(?:text|caret|select|format|para|styles|list|table|outline|insert|link|equation|layout|review|document|design|references|fields|picture|object|arrange|shape|smartArt|chart|canvas|wordArt|draw|hf|edit)\.[\w.]+|font\.(?:list|missing)|file\.(?:info|properties|setAuthor)/.freeze
        CLOSED = /(?:.*\.setDefault|styles\.(?:organizer|addToGallery)|insert\.(?:object|spreadsheet|signatureLine|quickParts|autoText)|object\.saveEmbedded|review\.(?:addToDictionary|restrict|readAloud|proofing|language\.preferred|editor)|references\.researcher|edit\.(?:clipboard.*|undoHistory)|.*Dialog|.*Pane)/.freeze
        LOADS = { 'insert.picture' => ['path', PICTURES + %w[.svg]], 'picture.change' => ['path', PICTURES + %w[.svg]], 'insert.textFromFile' => ['path', OPENS], 'styles.copyFrom' => ['path', %w[.docx .dotx]],
                  'review.compare' => ['path', OPENS], 'review.combine' => ['path', OPENS] }.freeze
        DIRECT = { 'insert_table' => 'insert_table' }.freeze
        ABOUT = { 'insert_table' => '{values: [[chữ từng ô]...], header?: bool, style?: tên kiểu} chèn bảng có sẵn nội dung. Gọi riêng một lần.' }.freeze

        def id; 'wordcraft'; end
        def label; 'WordCraft'; end
        def about; 'văn bản'; end

        private

        # Trường của Word tự kéo nội dung file khác hoặc chạy lệnh khi mở bằng Word
        def step(id, params, job)
          raise No, 'Không chèn trường lấy nội dung từ file khác.' if id =~ /\A(?:insert\.field|fields\.)/ && JSON.generate(params) =~ /\b(?:INCLUDE\w*|LINK|DDE\w*|DATABASE|MACROBUTTON)\b/i

          super
        end

        def batch(steps)
          ['batch', { 'commands' => steps.map { |id, params| { 'command' => id, 'params' => params } } }]
        end

        def fresh(_more)
          Job.new(name: 'new_document', args: { 'template' => 'blank' }, edit: true)
        end

        def opening(file)
          Job.new(name: 'open_document', args: { 'path' => file })
        end

        def looking(all, _number)
          Job.new(name: all ? 'inspect_document' : 'get_text', args: {})
        end

        def viewing(number)
          Job.new(name: 'render_page', args: { 'page' => (number || 1).to_i })
        end

        def saving(file, _kind, _more)
          Job.new(name: 'save_document', args: { 'path' => file })
        end
      end

      KITS = [CadKit, Deck, Film, Light, Photo, Sound, Vector, Word].freeze
    end
  end
end
