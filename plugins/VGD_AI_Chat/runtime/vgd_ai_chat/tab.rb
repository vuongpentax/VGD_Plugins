# encoding: UTF-8

module VGD
  module AiChat
    # Một file đang mở và mọi thứ của khung chat gắn với file đó: đoạn chat, tin gõ dở, phần hoàn tác, cấp Plan.
    # Từ SketchUp 2027 một cửa sổ mở được nhiều file bằng tab, mỗi tab là một model riêng; bản cũ thì luôn chỉ có một Tab.
    class Tab
      # SketchUp mở nhiều file cùng lúc bằng tab từ bản này
      TABS_FROM = 27

      # Sketchup.mdi? có từ 2026.2, nhưng tài liệu không nói rõ trên Windows nó trả gì, nên từ 2027 thì luôn coi là có tab.
      # Bản cũ hơn trên Windows chỉ mở một file
      def self.multi?
        return true if Sketchup.respond_to?(:mdi?) && Sketchup.mdi? == true

        Sketchup.respond_to?(:version) && Sketchup.version.to_i >= TABS_FROM
      end

      def self.blank_draft
        { 'text' => '', 'images' => [], 'files' => [], 'spoken' => false }
      end

      # file: tệp giữ đoạn chat đang hiện, nil là model chưa lưu và chưa nhắn gì
      attr_reader :id, :undo, :path, :file
      # working: đang trả lời trong tab này
      # planned: kế hoạch vừa viết xong, chờ bấm làm. seen: model lúc bot làm xong lượt trước (changes.rb)
      attr_accessor :model, :data, :draft, :plan, :planned, :seen, :working

      # data: đoạn chat dùng chung khi file này đang có ở một tab khác. id, draft: giữ lại khi mở file khác trong cùng một khung
      def initialize(model, data: nil, id: nil, draft: nil)
        @model = model
        @path = model ? model.path.to_s : ''
        @file = own_file
        @data = data || Store.load_chat(@path)
        complete
        @id = id || SecureRandom.hex(4)
        @draft = draft || self.class.blank_draft
        @undo = TurnUndo.new
      end

      # File còn mở
      def open?
        @model.nil? || @model.valid?
      end

      # Đúng tab đang mở trong SketchUp
      def here?
        @model.equal?(Sketchup.active_model || nil)
      end

      # Model lưu sang tên khác thì đoạn chat đi theo. Đang nối đoạn của phần mềm khác thì vẫn ở đoạn đó
      def path=(path)
        return if path == @path

        stay = @file && !Store.loose?(@file) && !own?
        @path = path
        return if stay

        @left = @file if @file
        @file = own_file
      end

      def save
        return if @file.nil? && @data['log'].empty?

        @file ||= Store.loose_file(@data['id'])
        Store.save_file(@file, @data, own: @working == true)
        leave(@left) if @left
        @unsaved = nil
      rescue SystemCallError => e
        # Phần mềm khác, như diệt virus hay đồng bộ Drive, đang giữ tệp: việc bot đang làm không được đứt vì vậy. Lần lưu sau ghi lại đủ cả đoạn
        @unsaved = [@unsaved ? @unsaved[0] : Time.now, e.message]
      end

      # Lưu lại phần lần trước chưa ghi được. Trả lý do khi đã chừng này giây mà vẫn không ghi được, chỉ một lần
      def save_again(seconds)
        return unless @unsaved

        save
        return if @unsaved.nil? || @told || Time.now - @unsaved[0] < seconds

        @told = true
        @unsaved[1]
      end

      # Đoạn chat này là của chính file đang mở, không phải nối từ phần mềm khác
      def own?
        @file == own_file || (@path.empty? && !@joined)
      end

      # Nối tiếp đoạn chat ở tệp khác
      def join(file)
        @home = @file unless @joined
        @joined = true
        open_file(file)
      end

      # Về lại đoạn chat của file đang mở
      def go_home
        @joined = false
        open_file(own_file || @home)
      end

      # Phần mềm khác, hoặc cửa sổ khác, vừa ghi thêm vào đoạn chat này
      def behind?
        !@file.nil? && Store.changed?(@file)
      end

      # Đọc lại phần bên kia vừa ghi. Sửa ngay trong @data vì hai tab của một file dùng chung nó
      def catch_up
        @file = Store.follow(@file)
        fresh = Store.reload(@file)
        return false unless fresh

        @data.replace(fresh)
        complete
        true
      end

      def name
        @path.empty? ? 'Model chưa lưu' : File.basename(@path)
      end

      private

      def own_file
        Store.chat_file(@path) unless @path.empty?
      end

      def open_file(file)
        @file = file
        @data = file ? Store.load_file(file) : Store.new_chat
        complete
      end

      def complete
        @data['id'] ||= SecureRandom.hex(6)
        @data['sessions'] ||= {}
        @data['log'] ||= []
        @data['old'] ||= []
      end

      # Tệp rời thì để lại lời chỉ đường. Lưu bản .skp thứ hai thì file cũ vẫn giữ đoạn chat của nó như trước
      def leave(file)
        @left = nil
        return if file == @file

        Store.forward(file, @file) if Store.loose?(file)
        Shared.moved(file, @file)
      end
    end
  end
end
